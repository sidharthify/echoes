// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// what a new chat looks like before its first message.
struct Greeting: View {
    @Environment(Connection.self) private var connection
    @State private var greeting = songs.randomElement() ?? ""

    // Pink Floyd songs that also work as a greeting.
    private static let songs = [
        "Speak to me", "Keep talking", "Hey you", "Is there anybody out there?",
    ]

    var body: some View {
        VStack(spacing: 8) {
            EchoMark()
                .padding(.bottom, 12)
            if let problem = connection.problem {
                Text("Wish you were here")
                    .font(.title2.bold())
                Text(problem)
                    .foregroundStyle(.secondary)
                Button("Try again") {
                    Task {
                        await connection.refresh()
                    }
                }
                .padding(.top, 8)
            } else {
                Text(greeting)
                    .font(.title2.bold())
                Text("\(connection.model) on \(connection.computer)")
                    .foregroundStyle(.secondary)
                Text("Models make things up sometimes, so check what matters.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
    }
}
