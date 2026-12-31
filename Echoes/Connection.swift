// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Observation

// the server and what it last said about its models.
@MainActor
@Observable
final class Connection {
    private(set) var server: LlamaServer?
    private(set) var models: [Model] = []
    private(set) var problem: String?
    private(set) var search: SearchEngine?
    var model: Model.ID {
        didSet { defaults.set(model, forKey: "model") }
    }

    private let defaults = UserDefaults.standard

    init() {
        server = defaults.string(forKey: "server")
            .flatMap(URL.init(serverAddress:)).map(LlamaServer.init)
        model = defaults.string(forKey: "model") ?? ""
        search = defaults.string(forKey: "search")
            .flatMap(URL.init(serverAddress:)).map(SearchEngine.init)
    }

    var current: Model? {
        models.first { $0.id == model }
    }

    // a Tailscale name starts with the name of the computer, anything else is shown as it is.
    var computer: String {
        let host = server?.url.host() ?? ""
        return host.hasSuffix(".ts.net") ? String(host.prefix { $0 != "." }) : host
    }

    var status: String {
        if problem != nil {
            return "Can't connect"
        }
        return switch current?.state {
        case .loaded: "Ready"
        case .loading: "Loading"
        case .unloaded: "Not loaded"
        case .failed: "Failed to load"
        case nil: "Connecting"
        }
    }

    func connect(to address: String) async throws {
        guard let url = URL(serverAddress: address) else {
            throw ConnectionError.notAnAddress
        }
        let server = LlamaServer(url: url)
        let models = try await server.models()
        guard !models.isEmpty else {
            throw ConnectionError.noModels
        }
        defaults.set(url.absoluteString, forKey: "server")
        self.server = server
        update(models)
    }

    // most people run it next to llama-server, on the port it comes with.
    var likelySearchAddress: String {
        server?.url.host().map { "\($0):8888" } ?? ""
    }

    func connectSearch(to address: String) async throws {
        guard let url = URL(serverAddress: address) else {
            throw ConnectionError.notAnAddress
        }
        let engine = SearchEngine(url: url)
        _ = try await engine.search("llama.cpp")
        defaults.set(url.absoluteString, forKey: "search")
        search = engine
    }

    func removeSearch() {
        defaults.removeObject(forKey: "search")
        search = nil
    }

    func refresh() async {
        guard let server else {
            return
        }
        do {
            update(try await server.models())
        } catch {
            problem = error.localizedDescription
        }
    }

    // gives the computer its memory back, for a game or anything else that needs it.
    func unload(_ model: Model) async {
        do {
            try await server?.unload(model.id)
        } catch {
            problem = error.localizedDescription
        }
        await refresh()
    }

    // a model that was renamed or removed on the server can't stay picked.
    private func update(_ models: [Model]) {
        self.models = models
        problem = nil
        if !models.contains(where: { $0.id == model }) {
            model = (models.first { $0.state == .loaded } ?? models.first)?.id ?? ""
        }
    }
}
