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
        // the keyboard leaves half a screen, and with large text not all of this fits there.
        ViewThatFits(in: .vertical) {
            VStack(spacing: 20) {
                EchoMark()
                words
            }
            words
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
    }

    private var words: some View {
        VStack(spacing: 8) {
            Text(connection.problem == nil ? greeting : "Wish you were here")
                .font(.title2.bold())
            if let problem = connection.problem {
                Text(problem)
                    .foregroundStyle(.secondary)
                Button("Try again") {
                    Task {
                        await connection.refresh()
                    }
                }
                .buttonStyle(.glass)
                .padding(.top, 8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// ways to start a chat, right above the message field. only what works with this model and this
// setup is there.
struct Starts: View {
    let attach: (AttachmentSource) -> Void
    let write: () -> Void

    @Environment(Connection.self) private var connection
    @AppStorage("searches") private var searches = false

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                Button("Read a file", systemImage: "doc.text") {
                    attach(.files)
                }
                if connection.current?.seesPictures == true {
                    Button("Look at a picture", systemImage: "photo") {
                        attach(Camera.isAvailable ? .camera : .photos)
                    }
                }
                if connection.search != nil {
                    Button("Search the web", systemImage: "magnifyingglass") {
                        searches = true
                        write()
                    }
                }
            }
            .buttonStyle(.glass)
            .font(.subheadline)
        }
        .contentMargins(.horizontal, 16)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}
