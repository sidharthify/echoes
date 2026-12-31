// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct CopyButton: View {
    let text: String

    @State private var copies = 0
    @State private var hasCopied = false

    var body: some View {
        Button(
            hasCopied ? "Copied" : "Copy",
            systemImage: hasCopied ? "checkmark" : "doc.on.doc"
        ) {
            UIPasteboard.general.string = text
            copies += 1
        }
        .contentTransition(.symbolEffect(.replace))
        .sensoryFeedback(.success, trigger: copies)
        .task(id: copies) {
            guard copies > 0 else {
                return
            }
            hasCopied = true
            try? await Task.sleep(for: .seconds(1.5))
            hasCopied = false
        }
    }
}
