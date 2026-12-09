import SwiftUI

struct RootView: View {
    @ObservedObject var store: NoteStore

    @AppStorage("sticky.alwaysOnTop") private var alwaysOnTop = true
    @AppStorage(AutoRevealSettings.enabledKey) private var autoRevealEnabled = false
    @AppStorage(AutoRevealSettings.minutesKey) private var autoRevealMinutes = AutoRevealSettings.defaultMinutes
    @StateObject private var compactController = CompactWindowController()
    @State private var isShowingList = false
    @State private var isShowingSettings = false
    @FocusState private var editorFocused: Bool

    private var note: Note {
        store.currentNote ?? Note()
    }

    var body: some View {
        ZStack {
            ZStack {
                StickerGlassBackground()
                StickyTheme.glassTint
                StickyTheme.glassSheen
            }
            .opacity(0.78)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar

                HStack(spacing: 0) {
                    GeometryReader { proxy in
                        let placeholder = "Заметка…"
                        let sample = note.text.isEmpty ? placeholder : note.text
                        let fontSize = NoteTypography.fittingPointSize(
                            for: sample,
                            in: proxy.size
                        )

                        StickyTextEditor(
                            text: editorBinding,
                            fontSize: fontSize,
                            placeholder: placeholder,
                            isFocused: $editorFocused
                        )
                        .id(note.id)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Rectangle()
                        .fill(StickyTheme.ink.opacity(0.08))
                        .frame(width: 1)

                    SideRail(
                        store: store,
                        isShowingList: $isShowingList,
                        isShowingSettings: $isShowingSettings,
                        isPinned: alwaysOnTop,
                        onAdd: createNote,
                        onMinimize: minimizeToDot,
                        onTogglePin: { alwaysOnTop.toggle() }
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(StickyTheme.glassBorder, lineWidth: 1)
        }
        .background(
            WindowConfigurator(isFloating: alwaysOnTop) { window in
                compactController.attach(mainWindow: window)
            }
        )
        .ignoresSafeArea()
        .onChange(of: isShowingList) { _, isShowing in
            if isShowing {
                editorFocused = false
                isShowingSettings = false
            }
        }
        .onChange(of: isShowingSettings) { _, isShowing in
            if isShowing {
                editorFocused = false
                isShowingList = false
            }
        }
        .onAppear {
            compactController.restartAutoRevealTimer()
        }
        .onChange(of: autoRevealEnabled) { _, _ in
            compactController.restartAutoRevealTimer()
        }
        .onChange(of: autoRevealMinutes) { _, _ in
            compactController.restartAutoRevealTimer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .newStickyNote)) { _ in
            createNote()
        }
        .onReceive(NotificationCenter.default.publisher(for: .showNotesList)) { _ in
            isShowingList.toggle()
        }
    }

    private var topBar: some View {
        ZStack {
            WindowDragArea()

            HStack(spacing: 0) {
                GripDots()
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .allowsHitTesting(false)
        }
        .frame(height: 27)
        .background(StickyTheme.ink.opacity(0.025))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(StickyTheme.ink.opacity(0.07))
                .frame(height: 1)
        }
    }

    private var editorBinding: Binding<String> {
        Binding(
            get: { store.currentNote?.text ?? "" },
            set: { store.updateText($0, for: store.currentNoteID) }
        )
    }

    private func createNote() {
        store.createNote()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            editorFocused = true
        }
    }

    private func minimizeToDot() {
        isShowingList = false
        isShowingSettings = false
        editorFocused = false
        compactController.minimize()
    }
}

private struct GripDots: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<2, id: \.self) { _ in
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .fill(StickyTheme.ink.opacity(0.28))
                            .frame(width: 2.5, height: 2.5)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
