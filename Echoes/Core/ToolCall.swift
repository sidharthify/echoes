// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct ToolCall: Codable, Equatable {
    struct Function: Codable, Equatable {
        var name: String
        var arguments: String
    }

    // a call is written like text is, a few characters at a time.
    struct Piece: Decodable, Equatable {
        struct Function: Decodable, Equatable {
            let name: String?
            let arguments: String?
        }

        let index: Int
        let id: String?
        let function: Function?
    }

    var id: String
    var type = "function"
    var function: Function
}

extension [ToolCall] {
    mutating func add(_ piece: ToolCall.Piece) {
        while count <= piece.index {
            append(ToolCall(id: "", function: ToolCall.Function(name: "", arguments: "")))
        }
        self[piece.index].id += piece.id ?? ""
        self[piece.index].function.name += piece.function?.name ?? ""
        self[piece.index].function.arguments += piece.function?.arguments ?? ""
    }
}

// a tool as the model gets to know it. all of them take a single piece of text.
struct Tool: Encodable {
    struct Function: Encodable {
        let name: String
        let description: String
        let parameters: Parameters
    }

    struct Parameters: Encodable {
        let type = "object"
        let properties: [String: [String: String]]
        let required: [String]
    }

    let type = "function"
    let function: Function

    init(name: String, description: String, argument: String) {
        function = Function(
            name: name,
            description: description,
            parameters: Parameters(
                properties: [argument: ["type": "string"]], required: [argument])
        )
    }

    static let web = [
        Tool(
            name: "search",
            description: "Searches the web. Returns titles, links and short excerpts.",
            argument: "query"),
        Tool(
            name: "open_page",
            description: "Returns the text of a page that a search found or the user linked.",
            argument: "url"),
    ]
}

// something the model looked up on the way to its answer.
enum Step: Codable, Hashable {
    case search(String)
    case page(URL)

    init?(_ call: ToolCall) {
        let json = Data(call.function.arguments.utf8)
        let arguments = (try? JSONDecoder().decode([String: String].self, from: json)) ?? [:]
        if call.function.name == "search", let query = arguments["query"] {
            self = .search(query)
        } else if call.function.name == "open_page",
            let url = arguments["url"].flatMap(URL.init(string:))
        {
            self = .page(url)
        } else {
            return nil
        }
    }
}
