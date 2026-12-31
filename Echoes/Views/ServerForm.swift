// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ServerForm: View {
    @Environment(Connection.self) private var connection

    var body: some View {
        AddressForm(
            title: connection.server == nil ? "Echoes" : "Your computer",
            placeholder: "my-pc.example.ts.net",
            explanation:
                "The computer that runs llama-server. A Tailscale name works anywhere, an address like 192.168.1.20:8081 only works on the same network.",
            address: connection.server?.url.absoluteString ?? "",
            connect: connection.connect
        ) {
            if connection.server == nil {
                Section {
                    VStack(spacing: 8) {
                        EchoMark()
                        Text("Chat with the models on your own computer.")
                        Text("They make things up sometimes, so check what matters.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
            }
        }
    }
}

struct SearchForm: View {
    @Environment(Connection.self) private var connection

    var body: some View {
        AddressForm(
            title: "Web search",
            placeholder: "my-pc.example.ts.net:8888",
            explanation:
                "Models search through SearXNG, which you run yourself like llama-server. What they look up goes from there to search engines. Turn it on or off under the name of the model.",
            address: connection.search?.url.absoluteString ?? connection.likelySearchAddress,
            connect: connection.connectSearch
        ) {
            if connection.search != nil {
                Button("Remove web search", role: .destructive, action: connection.removeSearch)
            }
        }
    }
}
