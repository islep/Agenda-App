import SwiftUI

/// A horizontally swipeable pager that wraps around from the last page to the first.
///
/// Each page is rendered exactly once. The current page sits on screen and its
/// neighbors sit just off screen to the left and right. When the selection
/// changes, the page that wraps around is moved to the other side while it's
/// off screen, so the loop is seamless and every page keeps its own state
/// (such as scroll position).
struct LoopingPager<Page: Hashable, Content: View>: View {
    let pages: [Page]
    @Binding var selection: Page
    @ViewBuilder let content: (Page) -> Content

    /// The page used for layout. Kept separate from `selection` so external
    /// selection changes can be animated from the correct starting position.
    @State private var current: Page?
    /// Horizontal offset applied to all pages while dragging or animating.
    @State private var dragOffset: CGFloat = 0

    private var currentPage: Page { current ?? selection }
    private let settleAnimation = Animation.spring(duration: 0.35, bounce: 0)

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width

            ZStack {
                ForEach(pages, id: \.self) { page in
                    let position = relativePosition(of: page, from: currentPage)
                    content(page)
                        .frame(width: width, height: proxy.size.height)
                        .offset(x: CGFloat(position) * width + dragOffset)
                        // Only the visible page responds to touches and VoiceOver.
                        .allowsHitTesting(position == 0)
                        .accessibilityHidden(position != 0)
                }
            }
            .contentShape(Rectangle())
            .gesture(pageSwipeGesture(width: width))
            .onChange(of: selection) { _, newPage in
                animateExternalChange(to: newPage, width: width)
            }
        }
    }

    // MARK: - Gesture

    private func pageSwipeGesture(width: CGFloat) -> HorizontalPanGesture {
        HorizontalPanGesture { translation in
            dragOffset = translation
        } onEnded: { translation, velocity in
            // Project where a flick would carry the page so a quick swipe also turns it.
            let projected = translation + velocity * 0.25
            let threshold = width / 2
            if projected < -threshold {
                turnPage(by: 1, width: width)
            } else if projected > threshold {
                turnPage(by: -1, width: width)
            } else {
                withAnimation(settleAnimation) { dragOffset = 0 }
            }
        }
    }

    /// Finishes a swipe: switches to the neighboring page without moving anything
    /// on screen, then animates the remaining distance.
    private func turnPage(by step: Int, width: CGFloat) {
        let newPage = page(offsetBy: step, from: currentPage)
        withoutAnimation {
            current = newPage
            selection = newPage
            // Compensate so the pages stay exactly where the finger left them.
            dragOffset += CGFloat(step) * width
        }
        withAnimation(settleAnimation) { dragOffset = 0 }
    }

    /// Animates to a page selected from outside the pager (e.g. tapping a day in the month view).
    private func animateExternalChange(to newPage: Page, width: CGFloat) {
        guard newPage != currentPage else { return }
        let position = relativePosition(of: newPage, from: currentPage)
        withoutAnimation {
            current = newPage
            dragOffset = CGFloat(position) * width
        }
        withAnimation(settleAnimation) { dragOffset = 0 }
    }

    // MARK: - Positions

    /// Where `page` sits relative to `reference`, wrapping around:
    /// 0 is on screen, negative is to the left, positive is to the right.
    private func relativePosition(of page: Page, from reference: Page) -> Int {
        guard let index = pages.firstIndex(of: page),
              let referenceIndex = pages.firstIndex(of: reference) else { return 0 }
        let count = pages.count
        let distance = (index - referenceIndex + count) % count
        return distance > count / 2 ? distance - count : distance
    }

    private func page(offsetBy step: Int, from reference: Page) -> Page {
        guard let index = pages.firstIndex(of: reference) else { return reference }
        let count = pages.count
        return pages[((index + step) % count + count) % count]
    }

    private func withoutAnimation(_ body: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction, body)
    }
}

/// A UIKit pan gesture that only begins for mostly-horizontal swipes.
///
/// A SwiftUI `DragGesture` on a container doesn't reliably receive touches that
/// start inside a child scroll view (List, ScrollView), because the scroll view
/// claims them first. This recognizer asks scroll views' pans to wait for it:
/// horizontal swipes turn the page, and vertical swipes make it fail
/// immediately so scrolling works as usual.
struct HorizontalPanGesture: UIGestureRecognizerRepresentable {
    var onChanged: (_ translation: CGFloat) -> Void
    var onEnded: (_ translation: CGFloat, _ velocity: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.delegate = context.coordinator
        // Also respond to trackpad two-finger swipes and mouse scroll wheels
        // (e.g. in the Simulator on a Mac, or with a trackpad on iPad).
        recognizer.allowedScrollTypesMask = .all
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let translation = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began, .changed:
            onChanged(translation)
        case .ended:
            onEnded(translation, recognizer.velocity(in: recognizer.view).x)
        case .cancelled, .failed:
            // Settle back without turning the page.
            onEnded(0, 0)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// Only begin when the swipe is more horizontal than vertical.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }

        /// Make scroll views' pan gestures wait until this one decides it isn't a page swipe.
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            otherGestureRecognizer is UIPanGestureRecognizer && otherGestureRecognizer.view is UIScrollView
        }
    }
}
