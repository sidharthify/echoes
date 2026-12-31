// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// what a new chat looks like before its first message.
struct Greeting: View {
    let attach: (AttachmentSource) -> Void
    let write: () -> Void

    @Environment(Connection.self) private var connection
    @AppStorage("searches") private var searches = false
    @State private var greeting = songs.randomElement() ?? ""

    // Pink Floyd songs that also work as a greeting.
    private static let songs = [
        "Speak to me", "Keep talking", "Hey you", "Is there anybody out there?",
    ]

    var body: some View {
        // the keyboard leaves half a screen, and not all of this fits there.
        ViewThatFits(in: .vertical) {
            content(showsMark: true)
            content(showsMark: false)
            Text(greeting)
                .font(.title2.bold())
        }
    }

    private func content(showsMark: Bool) -> some View {
        VStack(spacing: 8) {
            if showsMark {
                EchoMark()
                    .padding(.bottom, 12)
            }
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
                starts
                    .padding(.vertical, 16)
                Text("Models make things up sometimes, so check what matters.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 32)
    }

    // only offers what works with this model and this setup.
    private var starts: some View {
        VStack(alignment: .leading, spacing: 0) {
            start("Ask about a file", "doc.text") {
                attach(.files)
            }
            if connection.current?.seesPictures == true {
                start("Ask about a picture", "photo") {
                    attach(Camera.isAvailable ? .camera : .photos)
                }
            }
            if connection.search != nil {
                start("Look something up", "magnifyingglass") {
                    searches = true
                    write()
                }
            }
        }
    }

    private func start(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View
    {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelReservedIconWidth(28)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
    }
}
