// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct ModelMenu: View {
    @Environment(Connection.self) private var connection
    @AppStorage("thinking") private var thinking = true
    @AppStorage("searches") private var searches = false

    var body: some View {
        Section(connection.problem ?? "Models") {
            ForEach(connection.models) { model in
                Toggle(isOn: isPicked(model)) {
                    Text(model.id)
                    Text(summary(of: model))
                }
            }
        }
        Toggle("Think before answering", isOn: $thinking)
        if connection.search != nil {
            Toggle("Search the web", isOn: $searches)
        }
        // a server with a single model has no status, and nothing it could unload.
        ForEach(connection.models.filter { $0.state == .loaded && $0.status != nil }) { model in
            Section {
                Button("Unload \(model.id)", systemImage: "eject") {
                    Task {
                        await connection.unload(model)
                    }
                }
            }
        }
    }

    private func isPicked(_ model: Model) -> Binding<Bool> {
        Binding {
            connection.model == model.id
        } set: { _ in
            connection.model = model.id
        }
    }

    // the tags are whatever the server's preset file says about the model.
    private func summary(of model: Model) -> String {
        let state = [Model.State.loaded: "loaded", .loading: "loading", .failed: "failed to load"]
        let sight = model.seesPictures ? "sees pictures" : nil
        return ((model.tags ?? []) + [sight, state[model.state]].compactMap(\.self))
            .joined(separator: ", ")
    }
}
