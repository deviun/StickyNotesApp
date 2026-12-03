import AppKit
import SwiftUI

/// Настраивает обычное окно SwiftUI как плавающий стикер.
struct WindowConfigurator: NSViewRepresentable {
    let isFloating: Bool
    var onWindowReady: ((NSWindow) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)

        DispatchQueue.main.async {
            if let window = view.window {
                context.coordinator.configure(window, isFloating: isFloating)
                onWindowReady?(window)
            }
        }

        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = nsView.window else { return }
            context.coordinator.configure(window, isFloating: isFloating)
            onWindowReady?(window)
        }
    }

    final class Coordinator {
        private weak var configuredWindow: NSWindow?

        func configure(_ window: NSWindow, isFloating: Bool) {
            if configuredWindow !== window {
                configuredWindow = window

                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                window.isMovableByWindowBackground = true

                window.titleVisibility = .hidden
                window.titlebarAppearsTransparent = true
                window.titlebarSeparatorStyle = .none
                window.styleMask.insert(.fullSizeContentView)

                window.standardWindowButton(.closeButton)?.isHidden = true
                window.standardWindowButton(.miniaturizeButton)?.isHidden = true
                window.standardWindowButton(.zoomButton)?.isHidden = true

                window.appearance = NSAppearance(named: .aqua)
                window.backgroundColor = .clear
                window.isOpaque = false
                window.hasShadow = true
                window.minSize = NSSize(width: 240, height: 190)
                window.tabbingMode = .disallowed
                window.setFrameAutosaveName("StickyNotes.MainWindow")
            }

            makeContentTransparent(window)
            setFloating(window, isFloating)
        }

        private func makeContentTransparent(_ window: NSWindow) {
            window.backgroundColor = .clear
            window.isOpaque = false

            window.contentView?.wantsLayer = true
            window.contentView?.layer?.backgroundColor = NSColor.clear.cgColor
            window.contentView?.layer?.isOpaque = false

            window.contentView?.superview?.wantsLayer = true
            window.contentView?.superview?.layer?.backgroundColor = NSColor.clear.cgColor
        }

        private func setFloating(_ window: NSWindow, _ isFloating: Bool) {
            let level: NSWindow.Level = isFloating ? .floating : .normal
            guard window.level.rawValue != level.rawValue else { return }
            window.level = level
        }
    }
}

/// Прозрачная зона, за которую можно тянуть стикер.
struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        DragView(frame: .zero)
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }

        override func mouseDown(with event: NSEvent) {
            window?.performDrag(with: event)
        }
    }
}
