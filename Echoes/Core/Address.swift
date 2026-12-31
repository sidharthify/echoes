// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension URL {
    // takes what people paste, with or without a scheme or an API path,
    // and keeps only the part that points at the server.
    init?(serverAddress text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let full = trimmed.contains("://") ? trimmed : "http://\(trimmed)"
        guard var parts = URLComponents(string: full), let host = parts.host, !host.isEmpty else {
            return nil
        }
        parts.path = ""
        parts.query = nil
        parts.fragment = nil
        guard let url = parts.url else {
            return nil
        }
        self = url
    }
}
