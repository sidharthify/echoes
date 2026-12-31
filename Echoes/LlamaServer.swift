// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct LlamaServer {
    let url: URL

    func models() async throws -> [Model] {
        var request = URLRequest(url: url.appending(path: "v1/models"))
        request.timeoutInterval = 8
        let (data, response) = try await reach { try await URLSession.shared.data(for: request) }
        try check(response, body: data)
        guard let list = try? JSONDecoder().decode(ModelList.self, from: data) else {
            throw ConnectionError.notLlama
        }
        return list.data
    }

    func unload(_ model: Model.ID) async throws {
        var request = URLRequest(url: url.appending(path: "models/unload"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["model": model])
        request.timeoutInterval = 20
        let (data, response) = try await reach { try await URLSession.shared.data(for: request) }
        try check(response, body: data)
    }

    // calls receive for every piece of the reply and returns once it's complete.
    func reply(to prompt: Prompt, receive: (ReplyChunk) -> Void) async throws {
        var request = URLRequest(url: url.appending(path: "v1/chat/completions"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(prompt)
        // nothing arrives while the server is busy with someone else's reply.
        request.timeoutInterval = 1800

        try await reach {
            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            if (response as? HTTPURLResponse)?.statusCode != 200 {
                try check(response, body: try await bytes.reduce(into: Data()) { $0.append($1) })
            }
            for try await line in bytes.lines {
                if let chunk = try ReplyChunk(line: line) {
                    receive(chunk)
                }
            }
        }
    }

    private func reach<Value>(_ work: () async throws -> Value) async throws -> Value {
        do {
            return try await work()
        } catch let error as URLError {
            throw ConnectionError(error)
        }
    }

    // tailscale serve answers with a 502 when there's nothing running behind it.
    private func check(_ response: URLResponse, body: Data) throws {
        let status = (response as? HTTPURLResponse)?.statusCode
        guard status != 200 else {
            return
        }
        if let refusal = try? JSONDecoder().decode(ServerRefusal.Body.self, from: body) {
            throw refusal.error
        }
        throw status == 502 ? ConnectionError.notRunning : ConnectionError.notLlama
    }
}
