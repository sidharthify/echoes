// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct WebTests {
    // search.sse is what llama-server sent when a model wanted to search.
    @Test func recordedCall() throws {
        let file = try #require(
            Bundle.module.url(forResource: "Fixtures/search", withExtension: "sse"))
        let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
        var calls: [ToolCall] = []
        for piece in try lines.compactMap({ try ReplyChunk(line: String($0)) }).flatMap(\.toolCalls)
        {
            calls.add(piece)
        }

        #expect(calls.count == 1)
        #expect(calls[0].id.count == 32)
        guard case .search(let query) = try #require(Step(calls[0])) else {
            Issue.record("expected a search")
            return
        }
        #expect(query.localizedStandardContains("nixos"))
    }

    @Test(arguments: [
        (
            "open_page", #"{"url": "https://nixos.org"}"#,
            Step.page(URL(string: "https://nixos.org")!)
        ),
        ("search", #"{"query": "nixos"}"#, .search("nixos")),
        ("search", #"{"q": "nixos"}"#, nil),
        ("search", "not json", nil),
        ("delete_everything", #"{"query": "nixos"}"#, nil),
    ])
    func steps(name: String, arguments: String, expected: Step?) {
        let function = ToolCall.Function(name: name, arguments: arguments)
        #expect(Step(ToolCall(id: "1", function: function)) == expected)
    }

    @Test func searchResults() throws {
        let json = """
            {"query": "nixos", "results": [
                {"title": "NixOS", "url": "https://nixos.org", "content": "Declarative.", "score": 1},
                {"title": "Wiki", "url": "https://wiki.nixos.org", "content": null}
            ]}
            """
        let results = try JSONDecoder().decode(SearchResults.self, from: Data(json.utf8))
        #expect(results.links == ["https://nixos.org", "https://wiki.nixos.org"])
        #expect(results.summary.hasPrefix("NixOS\nhttps://nixos.org\nDeclarative.\n\nWiki"))
        #expect(SearchResults(results: []).summary == "Nothing was found.")
    }

    @Test func pageText() {
        let html = """
            <html><head><title>x</title><style>p { color: red }</style></head>
            <body><nav><a href="/">Home</a></nav>
            <h1>Release&nbsp;notes</h1><!-- hidden -->
            <p>Tom &amp; Jerry   say &lt;hi&gt;.<br>It&#39;s   out.</p>
            <script>track("<p>no</p>")</script>
            <ul><li>One</li><li>Two</li></ul></body></html>
            """
        #expect(
            String(page: html) == "Release notes\n\nTom & Jerry say <hi>.\nIt's out.\n\nOne\nTwo")
    }

    @Test func linksInMessages() {
        let text = "Compare https://a.example/x?y=1 with (http://b.example/z) please"
        #expect(text.links == ["https://a.example/x?y=1", "http://b.example/z"])
    }
}
