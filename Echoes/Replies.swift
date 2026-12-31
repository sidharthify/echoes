// SPDX-License-Identifier: GPL-3.0-or-later

import Observation
import UIKit

// keeps replies going while the user is in another chat or another app.
@MainActor
@Observable
final class Replies {
    private struct Running {
        let reply: Reply
        let task: Task<Void, Never>
    }

    private var running: [Chat.ID: Running] = [:] {
        didSet { UIApplication.shared.isIdleTimerDisabled = !running.isEmpty }
    }

    @ObservationIgnored private let store: ChatStore
    @ObservationIgnored private let connection: Connection

    init(store: ChatStore, connection: Connection) {
        self.store = store
        self.connection = connection
    }

    subscript(id: Chat.ID) -> Reply? {
        running[id]?.reply
    }

    // replacing a message makes a new version of the chat from that point.
    func send(_ draft: Draft, in id: Chat.ID, replacing old: Message.ID? = nil) {
        var chat = store[id] ?? Chat(id: id)
        if let old {
            chat.branch(at: old)
        }
        chat.messages.append(
            Message(
                role: .user,
                text: draft.text.trimmingCharacters(in: .whitespacesAndNewlines),
                attachments: draft.attachments.isEmpty ? nil : draft.attachments
            ))
        store.save(chat)
        answer(chat)
    }

    func retry(_ message: Message, in id: Chat.ID) {
        guard var chat = store[id] else {
            return
        }
        if message.role == .assistant {
            chat.branch(at: message.id)
            store.save(chat)
        }
        answer(chat)
    }

    func stop(_ id: Chat.ID) {
        running[id]?.task.cancel()
    }

    private func answer(_ chat: Chat) {
        guard let server = connection.server else {
            return
        }
        let defaults = UserDefaults.standard
        let engine = defaults.bool(forKey: "searches") ? connection.search : nil
        let prompt = Prompt(
            chat: chat,
            model: connection.model,
            seesPictures: connection.current?.seesPictures ?? false,
            searches: engine != nil,
            instructions: defaults.string(forKey: "instructions") ?? "",
            thinking: defaults.bool(forKey: "thinking")
        )
        let web = engine.map { WebTools(engine: $0, chat: chat) }
        let reply = Reply(model: connection.model, web: web)
        // iOS gives the app about 30 seconds once it's off the screen, then calls the handler.
        let background = UIApplication.shared.beginBackgroundTask { [weak self] in
            reply.interrupt(because: "iOS paused Echoes before the reply was done.")
            self?.stop(chat.id)
        }
        let task = Task {
            await reply.run(prompt, on: server)
            finish(reply.message, in: chat.id)
            UIApplication.shared.endBackgroundTask(background)
        }
        running[chat.id] = Running(reply: reply, task: task)
    }

    private func finish(_ message: Message, in id: Chat.ID) {
        running[id] = nil
        // the chat may have been deleted in the meantime.
        guard var chat = store[id] else {
            return
        }
        if message.isEmpty {
            chat.undoBranch()
        } else {
            chat.messages.append(message)
        }
        store.save(chat)
    }
}
