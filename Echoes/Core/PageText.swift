// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension String {
    // the readable part of a web page. the markup would only fill up the model's context.
    init(page html: String) {
        let rules = [
            ("(?is)<!--.*?-->", ""),
            ("(?is)<(head|script|style|noscript|svg|nav|header|footer|form|aside)\\b.*?</\\1>", ""),
            ("(?i)<br\\b[^>]*>|</(p|div|li|h[1-6]|tr|pre|section|article|blockquote)>", "\n"),
            ("(?s)<[^>]+>", " "),
            ("&nbsp;|&#160;", " "),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;|&ldquo;|&rdquo;", "\""),
            ("&#0?39;|&#x27;|&apos;|&rsquo;|&lsquo;", "'"),
            ("&amp;", "&"),
            ("[ \\t\\r\\u00a0]+", " "),
            (" ?\\n ?", "\n"),
            ("\\n{3,}", "\n\n"),
        ]
        self = rules.reduce(html) { text, rule in
            text.replacingOccurrences(of: rule.0, with: rule.1, options: .regularExpression)
        }
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // every web address someone typed in a message.
    var links: [String] {
        matches(of: /https?:\/\/[^\s<>"')\]]+/).map { String($0.output) }
    }
}
