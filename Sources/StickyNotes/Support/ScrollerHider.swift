import AppKit
import SwiftUI

/// Убирает постоянный скроллбар у текстовых редакторов.
/// Проверяет редактор повторно: SwiftUI может пересоздать scroll view
/// после смены шрифта или текста.
struct ScrollerHider: NSViewRepresentable {
    func makeNSView(context: Context) -> ScrollerHiderView {
        ScrollerHiderView()
    }

    func updateNSView(_ nsView: ScrollerHiderView, context: Context) {
        nsView.hideScrollers()
    }
}

final class ScrollerHiderView: NSView {
    private var timer: Timer?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        if window == nil {
            timer?.invalidate()
            timer = nil
            return
        }

        hideScrollers()
        startTimerIfNeeded()
    }

    func hideScrollers() {
        guard let root = window?.contentView else { return }

        for scrollView in scrollViews(in: root) where containsTextView(scrollView) {
            scrollView.hasVerticalScroller = false
            scrollView.hasHorizontalScroller = false
            scrollView.autohidesScrollers = true
            scrollView.scrollerStyle = .overlay

            scrollView.verticalScroller?.isHidden = true
            scrollView.verticalScroller?.alphaValue = 0

            scrollView.horizontalScroller?.isHidden = true
            scrollView.horizontalScroller?.alphaValue = 0
        }
    }

    private func startTimerIfNeeded() {
        guard timer == nil else { return }

        let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in
            self?.hideScrollers()
        }

        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func scrollViews(in view: NSView) -> [NSScrollView] {
        var result: [NSScrollView] = []

        if let scrollView = view as? NSScrollView {
            result.append(scrollView)
        }

        for subview in view.subviews {
            result.append(contentsOf: scrollViews(in: subview))
        }

        return result
    }

    private func containsTextView(_ view: NSView) -> Bool {
        if view is NSTextView {
            return true
        }

        return view.subviews.contains(where: containsTextView)
    }

    deinit {
        timer?.invalidate()
    }
}
