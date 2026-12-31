// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import PDFKit

struct SearchEngine {
    let url: URL

    func search(_ query: String) async throws -> SearchResults {
        let address = url.appending(path: "search").appending(queryItems: [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "format", value: "json"),
        ])
        var request = URLRequest(url: address)
        request.timeoutInterval = 20
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            // SearXNG only gives out JSON once that's turned on in its settings.
            if (response as? HTTPURLResponse)?.statusCode == 403 {
                throw ConnectionError.noJSON
            }
            guard let results = try? JSONDecoder().decode(SearchResults.self, from: data) else {
                throw ConnectionError.notSearXNG
            }
            return results
        } catch let error as URLError {
            throw ConnectionError(error)
        }
    }
}

// runs what a model looks up while it's answering. it can only open pages that a search found or
// the user linked, so a page can't talk it into sending the chat somewhere.
@MainActor
final class WebTools {
    private let engine: SearchEngine
    private var links: Set<String>

    init(engine: SearchEngine, chat: Chat) {
        self.engine = engine
        links = Set(chat.messages.filter { $0.role == .user }.flatMap(\.text.links))
    }

    // a failed lookup goes to the model as an answer, it can often go on without it.
    func result(of step: Step) async -> String {
        do {
            switch step {
            case .search(let query):
                let results = try await engine.search(query)
                links.formUnion(results.links)
                return results.summary
            case .page(let url):
                guard links.contains(url.absoluteString) else {
                    return "Only pages from the search results can be opened."
                }
                return String(try await text(of: url).prefix(8000))
            }
        } catch {
            return "That didn't work. \(error.localizedDescription)"
        }
    }

    // cleaning up a big page takes long enough to notice, so it stays off the main thread.
    @concurrent
    private nonisolated func text(of url: URL) async throws -> String {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        let type = response.mimeType ?? ""
        if type == "application/pdf" {
            return PDFDocument(data: data)?.string ?? "There's no text in this PDF."
        }
        guard type.hasPrefix("text/") || type.hasSuffix("json") || type.hasSuffix("xml") else {
            return "This isn't a page with text on it."
        }
        let text = String(decoding: data, as: UTF8.self)
        return type.contains("html") ? String(page: text) : text
    }
}
