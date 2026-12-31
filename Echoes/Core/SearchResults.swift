// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// what SearXNG sends back when it's asked for JSON.
struct SearchResults: Decodable {
    struct Result: Decodable {
        let title: String
        let url: String
        let content: String?
    }

    let results: [Result]

    // short enough to leave room in a small context for the pages themselves.
    var summary: String {
        guard !results.isEmpty else {
            return "Nothing was found."
        }
        return results.prefix(6)
            .map { "\($0.title)\n\($0.url)\n\(($0.content ?? "").prefix(300))" }
            .joined(separator: "\n\n")
    }

    var links: [String] {
        results.prefix(6).map(\.url)
    }
}
