// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// lets the newest letters of a text fade in while the rest is drawn as always.
private struct FadeIn: TextRenderer {
    // how many letters the fade stretches over.
    static let edge = 20.0

    var shown: Double

    var animatableData: Double {
        get { shown }
        set { shown = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var index = 0.0
        for line in layout {
            let end = index + line.reduce(0) { $0 + Double($1.count) }
            if end < shown - Self.edge {
                context.draw(line)
                index = end
                continue
            }
            for slice in line.flatMap(\.self) {
                var faded = context
                faded.opacity = min(1, max(0, (shown - index) / Self.edge))
                faded.draw(slice)
                index += 1
            }
        }
    }
}

private struct Arriving: ViewModifier {
    let count: Int

    @State private var shown = 0.0

    func body(content: Content) -> some View {
        content
            // only the fade. a text that animates its height too is cut off with dots until it's done.
            .animation(.linear(duration: 0.3)) {
                $0.textRenderer(FadeIn(shown: shown))
            }
            .onChange(of: count, initial: true) {
                shown = Double(count) + FadeIn.edge
            }
    }
}

extension View {
    // for a text that's still growing.
    @ViewBuilder func arriving(_ isArriving: Bool, count: Int) -> some View {
        if isArriving {
            modifier(Arriving(count: count))
        } else {
            self
        }
    }
}
