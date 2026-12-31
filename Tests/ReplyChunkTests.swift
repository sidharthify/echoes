// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct ReplyChunkTests {
    // reply.sse is what llama-server sent for a short question to a model that thinks first.
    @Test func recordedReply() throws {
        let file = try #require(
            Bundle.module.url(forResource: "Fixtures/reply", withExtension: "sse"))
        let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
        let chunks = try lines.compactMap { try ReplyChunk(line: String($0)) }

        var whole = ReplyChunk()
        for chunk in chunks {
            whole.append(chunk)
        }
        #expect(whole.promptProgress == 1)
        #expect(whole.text.hasSuffix("1 and itself."))
        #expect(whole.speed == chunks.last?.speed)
        #expect(whole.tokens == 134)

        #expect(chunks.first?.promptProgress == 0)
        #expect(chunks.compactMap(\.promptProgress).last == 1)
        #expect(chunks.map(\.thinking).joined().hasPrefix("We need to answer"))
        #expect(
            chunks.map(\.text).joined()
                == "Yes, 7 is a prime number because its only divisors are 1 and itself.")
        #expect(try #require(chunks.last?.speed) > 10)
        #expect(!chunks.contains { $0.ranOutOfContext })
    }

    @Test(arguments: ["", ": ping", "event: done", "data: [DONE]"])
    func linesWithoutContent(line: String) throws {
        #expect(try ReplyChunk(line: line) == nil)
    }

    @Test func fullContext() throws {
        let line = #"data: {"choices":[{"finish_reason":"length","delta":{}}]}"#
        #expect(try ReplyChunk(line: line)?.ranOutOfContext == true)
    }

    @Test func errorInTheMiddle() {
        let line = #"data: {"error":{"code":500,"message":"out of memory","type":"server_error"}}"#
        #expect(throws: ServerRefusal(message: "out of memory", type: "server_error")) {
            try ReplyChunk(line: line)
        }
    }
}
