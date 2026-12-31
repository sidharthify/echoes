// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// the app icon without its background. the echoes slide out from behind the bubble.
struct EchoMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasEchoed = false

    var body: some View {
        ZStack {
            echo(distance: 2, opacity: 0.25)
            echo(distance: 1, opacity: 0.45)
            Bubble()
                .stroke(.background, style: StrokeStyle(lineWidth: 6, lineJoin: .round))
            Bubble()
        }
        .foregroundStyle(.tint)
        .frame(width: 72, height: 70)
        .padding([.top, .trailing], 18)
        .onAppear {
            hasEchoed = true
        }
        .accessibilityHidden(true)
    }

    private func echo(distance: CGFloat, opacity: Double) -> some View {
        let isOut = hasEchoed || reduceMotion
        return Bubble()
            .opacity(isOut ? opacity : 0)
            .offset(x: isOut ? distance * 10 : 0, y: isOut ? distance * -8 : 0)
            .animation(
                .spring(duration: 0.7, bounce: 0.25).delay(distance * 0.12), value: hasEchoed)
    }
}

// the same mark at the size of a letter, sending out echoes for as long as something is going on.
struct EchoPulse: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PhaseAnimator(reduceMotion ? [2] : [0, 1, 2]) { echoes in
            ZStack {
                ForEach([2, 1], id: \.self) { distance in
                    Bubble()
                        .opacity(echoes >= distance ? 0.6 / Double(distance) : 0)
                        .offset(x: CGFloat(distance) * 3, y: CGFloat(distance) * -2.5)
                }
                Bubble()
            }
        } animation: { echoes in
            .easeInOut(duration: echoes == 0 ? 0.5 : 0.35)
        }
        .foregroundStyle(.tint)
        .frame(width: 15, height: 14)
        .padding([.top, .trailing], 6)
        .accessibilityHidden(true)
    }
}

// drawn in the same 80 by 78 box as the icon.
private struct Bubble: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(
            roundedRect: CGRect(x: 0, y: 0, width: 80, height: 62), cornerRadius: 12)
        path.addLines([
            CGPoint(x: 38, y: 61), CGPoint(x: 20, y: 78), CGPoint(x: 20, y: 61),
        ])
        path.closeSubpath()
        return path.applying(CGAffineTransform(scaleX: rect.width / 80, y: rect.height / 78))
    }
}
