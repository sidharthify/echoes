// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

@main
struct EchoesApp: App {
    @State private var store: ChatStore
    @State private var connection: Connection
    @State private var replies: Replies

    init() {
        UserDefaults.standard.register(defaults: ["thinking": true])
        let store = ChatStore()
        let connection = Connection()
        _store = State(initialValue: store)
        _connection = State(initialValue: connection)
        _replies = State(initialValue: Replies(store: store, connection: connection))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(connection)
                .environment(replies)
        }
    }
}

private struct RootView: View {
    @Environment(Connection.self) private var connection
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if connection.server == nil {
                NavigationStack {
                    ServerForm()
                }
            } else {
                MainView()
            }
        }
        .task(id: phase) {
            while phase == .active, !Task.isCancelled {
                await connection.refresh()
                try? await Task.sleep(for: .seconds(10))
            }
        }
    }
}
