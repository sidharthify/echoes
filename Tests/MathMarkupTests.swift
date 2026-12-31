// SPDX-License-Identifier: GPL-3.0-or-later

import Testing

@testable import EchoesCore

struct MathMarkupTests {
    @Test(arguments: [
        (#"So \(x^2\) grows."#, "So `\u{E000}x^2` grows."),
        ("So $x^2$ grows.", "So `\u{E000}x^2` grows."),
        ("$$\nE = mc^2\n$$", "\n\n```math\nE = mc^2\n```\n\n"),
        (#"Then \[a_1\] holds"#, "Then \n\n```math\na_1\n```\n\n holds"),
    ])
    func formulas(markdown: String, expected: String) {
        #expect(markdown.withMathAsCode == expected)
    }

    @Test(arguments: [
        "It costs $5 today and $10 tomorrow.",
        "Run `echo $HOME $PATH` first.",
        "```sh\necho $a $b\n```",
        "Not finished: $$ x = ",
        "Nothing here.",
    ])
    func everythingElseStays(markdown: String) {
        #expect(markdown.withMathAsCode == markdown)
    }
}
