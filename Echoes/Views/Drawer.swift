// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

// slides the content aside to show the sidebar under it, with a button or a swipe from anywhere.
struct Drawer<Sidebar: View, Content: View>: View {
    @Binding var isOpen: Bool
    @ViewBuilder let sidebar: Sidebar
    @ViewBuilder let content: Content

    @State private var drag: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.85, 360)
            let offset = min(max((isOpen ? width : 0) + drag, 0), width)
            let progress = offset / width

            ZStack(alignment: .leading) {
                sidebar
                    .frame(width: width)
                    .offset(x: (progress - 1) * 48)
                    .accessibilityHidden(!isOpen)
                    // its bars would still be there for VoiceOver under the chat.
                    .opacity(progress > 0 ? 1 : 0)
                content
                    .accessibilityHidden(isOpen)
                    .overlay {
                        Color.black
                            .opacity(0.12 * progress)
                            .ignoresSafeArea()
                            .onTapGesture {
                                isOpen = false
                            }
                            .allowsHitTesting(isOpen)
                    }
                    .mask {
                        RoundedRectangle(cornerRadius: 40 * progress)
                            .ignoresSafeArea()
                    }
                    .offset(x: offset)
            }
            .gesture(
                SidewaysPan(isOpen: isOpen) { distance in
                    drag = distance
                } ended: { velocity in
                    withAnimation(.snappy(duration: 0.3)) {
                        isOpen = offset + velocity * 0.2 > width / 2
                        drag = 0
                    }
                }
            )
            .onChange(of: progress > 0) { _, isShowing in
                if isShowing {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
        .background(Color(.secondarySystemBackground))
        .animation(.snappy(duration: 0.3), value: isOpen)
    }
}

// a drag gesture in SwiftUI can't take turns with the scroll views under it, this can.
private struct SidewaysPan: UIGestureRecognizerRepresentable {
    let isOpen: Bool
    let moved: (CGFloat) -> Void
    let ended: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.isOpen = isOpen
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .changed:
            moved(recognizer.translation(in: recognizer.view).x)
        case .ended, .cancelled:
            ended(recognizer.velocity(in: recognizer.view).x)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var isOpen = false

        // only swipes that open a closed drawer or close an open one.
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else {
                return false
            }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y) && (velocity.x > 0) != isOpen
        }

        // a wide code block goes first for as long as it can still scroll back.
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer,
            shouldRequireFailureOf other: UIGestureRecognizer
        ) -> Bool {
            guard let scrollView = other.view as? UIScrollView else {
                return false
            }
            return scrollView.contentOffset.x > -scrollView.adjustedContentInset.left
        }

        // everything else that scrolls waits until this turns out not to be a sideways swipe.
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            other.view is UIScrollView
                && !gestureRecognizer(recognizer, shouldRequireFailureOf: other)
        }
    }
}
