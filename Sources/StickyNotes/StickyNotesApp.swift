import AppKit
import SwiftUI

@main
struct StickyNotesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = NoteStore()

    var body: some Scene {
        Window("Стикеры", id: "sticky") {
            RootView(store: store)
        }
        .defaultSize(width: 400, height: 340)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Новая заметка") {
                    NotificationCenter.default.post(name: .newStickyNote, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Все заметки…") {
                    NotificationCenter.default.post(name: .showNotesList, object: nil)
                }
                .keyboardShortcut("l", modifiers: .command)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !CompactWindowController.isDotVisible
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        CompactWindowController.handleReopen()
    }
}

extension Notification.Name {
    static let newStickyNote = Notification.Name("newStickyNote")
    static let showNotesList = Notification.Name("showNotesList")
}
