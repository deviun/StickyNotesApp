import AppKit
import SwiftUI

/// Прячет основное окно и показывает маленькую точку, пока стикер свёрнут.
final class CompactWindowController: ObservableObject {
    static private(set) var isDotVisible = false

    private weak var mainWindow: NSWindow?
    private var dotPanel: NSPanel?
    private var dotStartOrigin: NSPoint?
    private var isCompact = false
    private var autoRevealTimer: Timer?

    private let dotSize: CGFloat = 46

    static private(set) weak var shared: CompactWindowController?

    init() {
        Self.shared = self
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        autoRevealTimer?.invalidate()
    }

    /// Возвращает `false`, если показывать главное окно не нужно: стикер свёрнут в точку.
    static func handleReopen() -> Bool {
        guard let shared, shared.isCompact else { return true }
        shared.keepDotOnly()
        return false
    }

    @objc private func appDidBecomeActive() {
        guard isCompact else { return }
        // SwiftUI может показать главное окно при активации; возвращаем только точку.
        DispatchQueue.main.async { [weak self] in
            self?.keepDotOnly()
        }
    }

    private func keepDotOnly() {
        guard isCompact, let mainWindow else { return }

        mainWindow.orderOut(nil)

        if let dotPanel {
            dotPanel.level = mainWindow.level
            dotPanel.collectionBehavior = mainWindow.collectionBehavior
            dotPanel.orderFront(nil)
        }
    }

    func attach(mainWindow: NSWindow) {
        self.mainWindow = mainWindow
    }

    func minimize() {
        guard !isCompact,
              let mainWindow,
              mainWindow.isVisible else { return }

        let panel = dotPanel ?? makeDotPanel()
        dotPanel = panel

        let dotFrame = dotFrameAtCursor()
        dotStartOrigin = dotFrame.origin

        panel.level = mainWindow.level
        panel.collectionBehavior = mainWindow.collectionBehavior
        panel.setFrame(dotFrame, display: false)
        panel.alphaValue = 1

        isCompact = true
        Self.isDotVisible = true
        panel.makeKeyAndOrderFront(nil)
        mainWindow.orderOut(nil)
    }

    func expand(activate: Bool = true) {
        guard isCompact, let mainWindow else { return }

        isCompact = false

        if let dotFrame = dotPanel?.frame {
            let wasMoved = dotStartOrigin.map {
                abs(dotFrame.origin.x - $0.x) > 1 || abs(dotFrame.origin.y - $0.y) > 1
            } ?? false

            if wasMoved {
                centerMainWindow(mainWindow, at: dotFrame)
            }
        }

        dotPanel?.orderOut(nil)
        dotStartOrigin = nil

        if activate {
            NSApp.activate(ignoringOtherApps: true)
            mainWindow.makeKeyAndOrderFront(nil)
        } else {
            mainWindow.orderFrontRegardless()
        }
        Self.isDotVisible = false
    }

    private func makeDotPanel() -> NSPanel {
        let panel = DotPanel(
            contentRect: NSRect(x: 0, y: 0, width: dotSize, height: dotSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.isFloatingPanel = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.acceptsMouseMovedEvents = true
        panel.level = .floating
        panel.appearance = NSAppearance(named: .aqua)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let container = NSView(
            frame: NSRect(x: 0, y: 0, width: dotSize, height: dotSize)
        )
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor

        let hostingView = NSHostingView(
            rootView: CompactDotView(onExpand: { [weak self] in
                self?.expand()
            })
        )
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        container.addSubview(hostingView)

        let mouseView = DotMouseView(frame: container.bounds)
        mouseView.autoresizingMask = [.width, .height]
        mouseView.onClick = { [weak self] in
            self?.expand()
        }
        container.addSubview(mouseView)

        panel.contentView = container
        return panel
    }

    /// Перезапускает таймер по текущим настройкам.
    func restartAutoRevealTimer() {
        autoRevealTimer?.invalidate()
        autoRevealTimer = nil

        guard AutoRevealSettings.isEnabled else { return }

        let timer = Timer(
            timeInterval: TimeInterval(AutoRevealSettings.minutes * 60),
            repeats: true
        ) { [weak self] _ in
            self?.revealByTimer()
        }
        RunLoop.main.add(timer, forMode: .common)
        autoRevealTimer = timer
    }

    private func revealByTimer() {
        guard AutoRevealSettings.isEnabled else {
            restartAutoRevealTimer()
            return
        }

        if isCompact {
            if NSApp.isHidden {
                NSApp.unhideWithoutActivation()
            }
            // Показываем стикер, но не забираем фокус у текущего приложения.
            expand(activate: false)
            return
        }

        guard let mainWindow,
              NSApp.isHidden || !NSApp.isActive else { return }

        if NSApp.isHidden {
            NSApp.unhideWithoutActivation()
        }
        mainWindow.orderFrontRegardless()
    }

    private func dotFrameAtCursor() -> NSRect {
        let cursor = NSEvent.mouseLocation
        let size = NSSize(width: dotSize, height: dotSize)
        var origin = NSPoint(
            x: cursor.x - dotSize / 2,
            y: cursor.y - dotSize / 2
        )

        let screen = NSScreen.screens.first(where: { $0.frame.contains(cursor) })
            ?? NSScreen.main

        if let visible = screen?.visibleFrame {
            let margin: CGFloat = 4
            origin.x = min(
                max(origin.x, visible.minX + margin),
                visible.maxX - dotSize - margin
            )
            origin.y = min(
                max(origin.y, visible.minY + margin),
                visible.maxY - dotSize - margin
            )
        }

        return NSRect(origin: origin, size: size)
    }

    private func centerMainWindow(_ window: NSWindow, at dotFrame: NSRect) {
        let size = window.frame.size
        var frame = NSRect(
            x: dotFrame.midX - size.width / 2,
            y: dotFrame.midY - size.height / 2,
            width: size.width,
            height: size.height
        )

        let screen = NSScreen.screens.first(where: { $0.frame.intersects(dotFrame) })
            ?? window.screen
            ?? NSScreen.main

        if let visible = screen?.visibleFrame {
            let margin: CGFloat = 8
            let minX = visible.minX + margin
            let maxX = max(minX, visible.maxX - size.width - margin)
            let minY = visible.minY + margin
            let maxY = max(minY, visible.maxY - size.height - margin)

            frame.origin.x = min(max(frame.origin.x, minX), maxX)
            frame.origin.y = min(max(frame.origin.y, minY), maxY)
        }

        window.setFrame(frame, display: false)
    }
}

private final class DotPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Слой над стеклом: тянет панель и разворачивает стикер по короткому клику.
private final class DotMouseView: NSView {
    var onClick: (() -> Void)?

    private var dragStartMouse: NSPoint?
    private var dragStartWindowOrigin: NSPoint?
    private var didDrag = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }

        dragStartMouse = NSEvent.mouseLocation
        dragStartWindowOrigin = window.frame.origin
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window,
              let startMouse = dragStartMouse,
              let startOrigin = dragStartWindowOrigin else { return }

        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - startMouse.x
        let dy = mouse.y - startMouse.y

        if !didDrag, hypot(dx, dy) > 3 {
            didDrag = true
        }

        guard didDrag else { return }

        var origin = NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy)

        let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) })
            ?? window.screen
            ?? NSScreen.main

        if let visible = screen?.visibleFrame {
            let size = window.frame.size
            let margin: CGFloat = 4

            origin.x = min(
                max(origin.x, visible.minX + margin),
                visible.maxX - size.width - margin
            )
            origin.y = min(
                max(origin.y, visible.minY + margin),
                visible.maxY - size.height - margin
            )
        }

        window.setFrameOrigin(origin)
    }

    override func mouseUp(with event: NSEvent) {
        let shouldExpand = !didDrag

        dragStartMouse = nil
        dragStartWindowOrigin = nil
        didDrag = false

        if shouldExpand {
            onClick?()
        }
    }
}
