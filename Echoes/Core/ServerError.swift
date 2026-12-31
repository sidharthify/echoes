// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

// an error llama-server explained itself, over HTTP or in the middle of a reply.
struct ServerRefusal: LocalizedError, Decodable, Equatable {
    struct Body: Decodable {
        let error: ServerRefusal
    }

    let message: String
    let type: String?

    var errorDescription: String? {
        type == "exceed_context_size_error"
            ? "This chat is too long for the model. Start a new one, or raise ctx-size on the server."
            : "llama-server said: \(message)"
    }
}

struct ConnectionError: LocalizedError, Equatable {
    let errorDescription: String?

    static let notAnAddress = ConnectionError(
        errorDescription: "That doesn't look like an address.")
    static let notRunning = ConnectionError(
        errorDescription: "Your computer is on, but llama-server isn't running on it.")
    static let noModels = ConnectionError(
        errorDescription: "The server answered, but it has no models.")
    static let notLlama = ConnectionError(
        errorDescription: "Something answered at that address, but it isn't llama-server.")

    static let noJSON = ConnectionError(
        errorDescription:
            "SearXNG answered, but it doesn't give out JSON. Add json to search.formats in its settings."
    )
    static let notSearXNG = ConnectionError(
        errorDescription: "Something answered at that address, but it isn't SearXNG.")

    private static let reasons: [URLError.Code: String] = [
        .notConnectedToInternet: "This iPhone is offline.",
        .cannotFindHost:
            "Can't find that address. If it's a Tailscale name, check that Tailscale is on.",
        .dnsLookupFailed:
            "Can't find that address. If it's a Tailscale name, check that Tailscale is on.",
        .cannotConnectToHost:
            "Can't connect. Check that it's running and the port is right.",
        .timedOut: "Your computer didn't answer. It may be off or asleep.",
        .networkConnectionLost: "The connection dropped.",
        .appTransportSecurityRequiresSecureConnection:
            "iOS only allows plain http for Tailscale names and local addresses. Use https here.",
    ]

    init(errorDescription: String?) {
        self.errorDescription = errorDescription
    }

    init(_ error: URLError) {
        errorDescription = Self.reasons[error.code] ?? error.localizedDescription
    }
}
