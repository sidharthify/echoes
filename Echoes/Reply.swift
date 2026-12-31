// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Observation

// a reply that's still coming in. it stays out of the chat until it's done,
// so a new token redraws one message and never touches the disk.
@MainActor
@Observable
final class Reply {
    enum Phase: Equatable {
        case sending
        case queued
        case loading
        // without a number if it's too short for one to mean anything.
        case reading(Double?)
        case lookingUp(Step)
        case thinking
        case writing
    }

    // what the chat lays out, the view of this reply fills in the rest as it changes.
    let placeholder: Message
    private(set) var message: Message
    private(set) var phase = Phase.sending
    private var thinkingSince: Date?
    private var hasStarted = false
    private var calls: [ToolCall] = []

    // a fast model writes far more often than anyone could see, so its words are shown in batches.
    @ObservationIgnored private var unseen = ReplyChunk()
    @ObservationIgnored private var lastShown = ContinuousClock.now
    private static let pause = Duration.milliseconds(80)

    // small models can go on searching forever.
    private static let mostRounds = 6

    private let web: WebTools?
    private let background: BackgroundTime

    init(model: String, web: WebTools?, background: BackgroundTime) {
        placeholder = Message(role: .assistant, model: model)
        message = placeholder
        self.web = web
        self.background = background
    }

    func interrupt() {
        message.problem = "The reply was stopped while Echoes was in the background."
    }

    func run(_ prompt: Prompt, on server: LlamaServer) async {
        var prompt = prompt
        var rounds = 0
        do {
            // the reply itself may wait for minutes, so a computer that's off has to show up here.
            _ = try await server.models()
            async let _ = watch(server)
            try await write(prompt, on: server)
            while !calls.isEmpty {
                prompt.messages += await answerCalls()
                rounds += 1
                // without tools the only thing left to do is answer.
                if rounds == Self.mostRounds {
                    prompt.tools = nil
                }
                try Task.checkCancellation()
                try await write(prompt, on: server)
            }
        } catch {
            if !Task.isCancelled {
                message.problem = error.localizedDescription
            }
        }
        message.date = .now
    }

    private func write(_ prompt: Prompt, on server: LlamaServer) async throws {
        defer { showUnseen() }
        try await server.reply(to: prompt) { chunk in
            hasStarted = true
            unseen.append(chunk)
            if lastShown.duration(to: .now) > Self.pause {
                showUnseen()
            }
        }
    }

    // looks up what the model asked for and returns the turns its prompt goes on with.
    private func answerCalls() async -> [Turn] {
        var turns = [Turn(role: "assistant", text: "", toolCalls: calls)]
        for call in calls {
            var result = "There's no such tool, or it got the wrong arguments."
            if let web, let step = Step(call) {
                message.steps = (message.steps ?? []) + [step]
                phase = .lookingUp(step)
                result = await web.result(of: step)
            }
            turns.append(Turn(role: "tool", text: result, toolCallID: call.id))
        }
        calls = []
        // keeps what it thought before and after the search apart.
        message.thinking += message.thinking.isEmpty ? "" : "\n\n"
        return turns
    }

    // until the server starts on this reply, its model list is the only hint about the wait.
    private func watch(_ server: LlamaServer) async {
        while !hasStarted, (try? await Task.sleep(for: .seconds(1))) != nil {
            let model = try? await server.models().first { $0.id == message.model }
            if !hasStarted, let model {
                phase = model.state == .loading ? .loading : .queued
            }
        }
    }

    private func showUnseen() {
        let chunk = unseen
        unseen = ReplyChunk()
        lastShown = .now

        message.thinking += chunk.thinking
        message.text += chunk.text
        for piece in chunk.toolCalls {
            calls.add(piece)
        }
        message.speed = chunk.speed ?? message.speed
        message.tokens = chunk.tokens ?? message.tokens
        if chunk.ranOutOfContext {
            message.problem = "The chat filled up the model's context, so the reply was cut off."
        }

        if !message.text.isEmpty {
            finishThinking()
            phase = .writing
        } else if !message.thinking.isEmpty {
            thinkingSince = thinkingSince ?? .now
            phase = .thinking
        } else if let progress = chunk.promptProgress {
            phase = .reading(chunk.promptSize ?? 0 > 1000 ? progress : nil)
        }
        background.update(
            words: (message.thinking.utf8.count + message.text.utf8.count) / 6,
            status: phase == .writing ? "Writing" : "Thinking")
    }

    private func finishThinking() {
        guard let since = thinkingSince else {
            return
        }
        message.thinkingTime = Date.now.timeIntervalSince(since)
        thinkingSince = nil
    }
}
