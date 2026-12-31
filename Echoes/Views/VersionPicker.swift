// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// steps through what was there before a message was edited or tried again.
struct VersionPicker: View {
    let versions: [Message.ID]
    let current: Message.ID
    let show: (Message.ID) -> Void

    var body: some View {
        let index = versions.firstIndex(of: current) ?? 0
        HStack(spacing: 0) {
            step("Previous version", "chevron.left", to: index - 1)
            Text("\(index + 1) of \(versions.count)")
                .monospacedDigit()
                .fixedSize()
            step("Next version", "chevron.right", to: index + 1)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    private func step(_ title: String, _ symbol: String, to index: Int) -> some View {
        Button(title, systemImage: symbol) {
            show(versions[index])
        }
        .labelStyle(.iconOnly)
        .frame(width: 44, height: 44)
        .contentShape(.rect)
        .disabled(!versions.indices.contains(index))
    }
}
