// SPDX-License-Identifier: GPL-3.0-or-later

import AppIntents
import Observation

// a message that comes from outside the app, like a question for Siri or a file from Files.
@MainActor
@Observable
final class Inbox {
    struct Delivery: Equatable {
        let draft: Draft
        // a question is sent right away, a file still needs one.
        let sends: Bool
    }

    static let shared = Inbox()

    var delivery: Delivery?
}

struct AskIntent: AppIntent {
    static let title: LocalizedStringResource = "Ask a model"
    static let description = IntentDescription(
        "Opens a new chat in Echoes and sends your question.")
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: "Question", requestValueDialog: "What do you want to ask?")
    var question: String

    @MainActor
    func perform() async throws -> some IntentResult {
        Inbox.shared.delivery = Inbox.Delivery(draft: Draft(text: question), sends: true)
        return .result()
    }
}

struct EchoesShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskIntent(),
            phrases: ["Ask \(.applicationName)", "New chat in \(.applicationName)"],
            shortTitle: "Ask a model",
            systemImageName: "bubble.left.and.text.bubble.right"
        )
    }
}
