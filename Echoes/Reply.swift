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
        case reading(Double)
        case thinking
        case writing
    }

    private(set) var message: Message
    private(set) var phase = Phase.sending
    private var thinkingSince: Date?
    private var hasStarted = false

    init(model: String) {
        message = Message(role: .assistant, model: model)
    }

    func run(_ prompt: Prompt, on server: LlamaServer) async {
        do {
            // the reply itself may wait for minutes, so a computer that's off has to show up here.
            _ = try await server.models()
            async let _ = watch(server)
            try await server.reply(to: prompt, receive: receive)
        } catch {
            if !Task.isCancelled {
                message.problem = error.localizedDescription
            }
        }
        message.date = .now
    }

    func interrupt(because reason: String) {
        message.problem = reason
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

    private func receive(_ chunk: ReplyChunk) {
        hasStarted = true
        message.thinking += chunk.thinking
        message.text += chunk.text
        message.speed = chunk.speed ?? message.speed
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
            phase = .reading(progress)
        }
    }

    private func finishThinking() {
        guard let since = thinkingSince else {
            return
        }
        message.thinkingTime = Date.now.timeIntervalSince(since)
        thinkingSince = nil
    }
}
