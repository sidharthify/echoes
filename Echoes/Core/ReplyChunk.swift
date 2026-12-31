// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// what one line of a streamed reply adds to it.
struct ReplyChunk: Equatable {
    var text = ""
    var thinking = ""
    var toolCalls: [ToolCall.Piece] = []
    var promptProgress: Double?
    var promptSize: Int?
    var speed: Double?
    var tokens: Int?
    var ranOutOfContext = false

    mutating func append(_ next: ReplyChunk) {
        text += next.text
        thinking += next.thinking
        toolCalls += next.toolCalls
        promptProgress = next.promptProgress ?? promptProgress
        promptSize = next.promptSize ?? promptSize
        speed = next.speed ?? speed
        tokens = next.tokens ?? tokens
        ranOutOfContext = ranOutOfContext || next.ranOutOfContext
    }
}

extension ReplyChunk {
    private struct Payload: Decodable {
        struct Choice: Decodable {
            struct Delta: Decodable {
                let content: String?
                let reasoningContent: String?
                let toolCalls: [ToolCall.Piece]?
            }

            let delta: Delta
            let finishReason: String?
        }

        struct Progress: Decodable {
            let total: Double
            let processed: Double
        }

        struct Timings: Decodable {
            let predictedPerSecond: Double
            let cacheN: Int?
            let promptN: Int?
            let predictedN: Int?
        }

        let choices: [Choice]?
        let promptProgress: Progress?
        let timings: Timings?
        let error: ServerRefusal?
    }

    init?(line: String) throws {
        let prefix = "data: "
        guard line.hasPrefix(prefix), !line.hasSuffix("[DONE]") else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let payload = try decoder.decode(
            Payload.self, from: Data(line.dropFirst(prefix.count).utf8))
        if let error = payload.error {
            throw error
        }

        let choice = payload.choices?.first
        text = choice?.delta.content ?? ""
        thinking = choice?.delta.reasoningContent ?? ""
        toolCalls = choice?.delta.toolCalls ?? []
        promptProgress = payload.promptProgress.map { $0.processed / $0.total }
        promptSize = payload.promptProgress.map { Int($0.total) }
        speed = payload.timings?.predictedPerSecond
        tokens = payload.timings.map { timings in
            [timings.cacheN, timings.promptN, timings.predictedN].compactMap(\.self).reduce(0, +)
        }
        ranOutOfContext = choice?.finishReason == "length"
    }
}
