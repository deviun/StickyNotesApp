import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct NotesListPopover: View {
    @ObservedObject var store: NoteStore
    let onClose: () -> Void

    @State private var editingNoteID: UUID?
    @State private var draggedNoteID: UUID?
    @State private var noteToDelete: Note?
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        VStack(spacing: 0) {
            header
            divider
            notesScroll
            divider
            footer
        }
        .frame(width: 380, height: 470)
        .background(glassTint)
        .alert(
            "Удалить заметку?",
            isPresented: Binding(
                get: { noteToDelete != nil },
                set: { if !$0 { noteToDelete = nil } }
            ),
            presenting: noteToDelete
        ) { note in
            Button("Удалить", role: .destructive) {
                if editingNoteID == note.id {
                    editingNoteID = nil
                }
                store.delete(note.id)
                noteToDelete = nil
            }
            Button("Отмена", role: .cancel) {
                noteToDelete = nil
            }
        } message: { note in
            Text("«\(note.title)» будет удалена без возможности восстановления.")
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("Заметки")
                .font(.system(size: 13, weight: .semibold))

            Text("\(store.notes.count)")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.07)))

            Spacer(minLength: 8)

            PopoverIconButton(
                systemName: "plus",
                help: "Новая заметка",
                isAccent: true
            ) {
                createNote()
            }

            PopoverIconButton(
                systemName: "xmark",
                help: "Закрыть"
            ) {
                onClose()
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.07))
            .frame(height: 1)
    }

    private var notesScroll: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(store.notes) { note in
                        noteContent(note)
                            .id(note.id)
                            .onDrop(
                                of: [UTType.text],
                                delegate: NoteDropDelegate(
                                    targetID: note.id,
                                    draggedNoteID: $draggedNoteID,
                                    store: store
                                )
                            )
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onChange(of: editingNoteID) { _, newValue in
                guard let newValue else { return }

                DispatchQueue.main.async {
                    withAnimation(.easeInOut(duration: 0.20)) {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if isConfirmingDeleteAll {
            HStack(spacing: 8) {
                Text("Удалить все? Останется пустая заметка.")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Button("Отмена") {
                    withAnimation(.easeOut(duration: 0.12)) {
                        isConfirmingDeleteAll = false
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(.secondary)

                Button("Удалить") {
                    deleteAllNotes()
                }
                .buttonStyle(.plain)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.red.opacity(0.9))
            }
            .padding(.horizontal, 12)
            .frame(height: 32)
        } else {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text("Клик — показать · тяните за ручку")
                }
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
                .lineLimit(1)

                Spacer(minLength: 6)

                Button("Удалить все") {
                    withAnimation(.easeOut(duration: 0.12)) {
                        isConfirmingDeleteAll = true
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(.red.opacity(0.8))
                .help("Удалить все заметки")
            }
            .padding(.horizontal, 12)
            .frame(height: 32)
        }
    }

    // Приближение Liquid Glass: системный поповер даёт материал,
    // блик добавляет глубину. На macOS 26+ система усиливает этот вид.
    private var glassTint: some View {
        LinearGradient(
            colors: [
                Color.white.opacity(0.13),
                Color.white.opacity(0.02),
                Color.white.opacity(0.06)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    private func noteContent(_ note: Note) -> some View {
        if editingNoteID == note.id {
            editingRow(note)
        } else {
            readRow(note)
        }
    }

    private func readRow(_ note: Note) -> some View {
        NotePopoverRow(
            note: note,
            isCurrent: note.id == store.currentNoteID,
            subtitle: subtitle(for: note),
            onSelect: { select(note) },
            onEdit: { beginEditing(note) },
            onDelete: { noteToDelete = note },
            onBeginDrag: {
                draggedNoteID = note.id
                return NSItemProvider(object: note.id.uuidString as NSString)
            }
        )
    }

    private func editingRow(_ note: Note) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text("Правка")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Готово") {
                    finishEditing()
                }
                .font(.system(size: 11, weight: .semibold))
                .buttonStyle(.plain)
                .foregroundStyle(StickyTheme.accent)
                .help("Закончить редактирование")

                Button {
                    noteToDelete = note
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
                .help("Удалить заметку")
            }
            .padding(.horizontal, 2)

            InlineNoteEditor(
                text: Binding(
                    get: { store.notes.first(where: { $0.id == note.id })?.text ?? "" },
                    set: { store.updateText($0, for: note.id) }
                )
            )
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.6)
        )
    }

    private func subtitle(for note: Note) -> String {
        let date = Self.relativeFormatter.localizedString(for: note.updatedAt, relativeTo: Date())
        guard !note.snippet.isEmpty else { return date }
        return "\(date) · \(note.snippet)"
    }

    private func select(_ note: Note) {
        if editingNoteID != nil {
            editingNoteID = nil
        }
        store.select(note.id)
    }

    private func beginEditing(_ note: Note) {
        store.select(note.id)

        withAnimation(.easeInOut(duration: 0.16)) {
            editingNoteID = note.id
        }
    }

    private func finishEditing() {
        withAnimation(.easeInOut(duration: 0.16)) {
            editingNoteID = nil
        }
    }

    private func deleteAllNotes() {
        withAnimation(.easeOut(duration: 0.12)) {
            isConfirmingDeleteAll = false
            editingNoteID = nil
        }

        store.deleteAllNotes()
    }

    private func createNote() {
        store.createNote()

        withAnimation(.easeInOut(duration: 0.16)) {
            editingNoteID = store.currentNoteID
        }
    }

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()
}

private struct NotePopoverRow: View {
    let note: Note
    let isCurrent: Bool
    let subtitle: String
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onBeginDrag: () -> NSItemProvider

    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.tertiary)
                .frame(width: 14, height: 28)
                .contentShape(Rectangle())
                .onDrag(onBeginDrag)
                .help("Перетащите, чтобы изменить порядок")
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isCurrent ? StickyTheme.accent : Color.clear)
                        .frame(width: 5, height: 5)
                        .accessibilityHidden(true)

                    Text(note.title)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                }

                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            HStack(spacing: 2) {
                RowIconButton(
                    systemName: "pencil",
                    help: "Редактировать",
                    action: onEdit
                )

                RowIconButton(
                    systemName: "trash",
                    help: "Удалить",
                    action: onDelete
                )
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 0.6)
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onTapGesture(perform: onSelect)
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .animation(.easeOut(duration: 0.16), value: isCurrent)
    }

    private var backgroundColor: Color {
        if isCurrent {
            return StickyTheme.accent.opacity(0.14)
        }
        if isHovering {
            return Color.primary.opacity(0.055)
        }
        return Color.primary.opacity(0.028)
    }

    private var borderColor: Color {
        if isCurrent {
            return StickyTheme.accent.opacity(0.26)
        }
        return Color.white.opacity(isHovering ? 0.22 : 0.10)
    }
}

private struct RowIconButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(isHovering ? Color.primary : Color.secondary)
                .frame(width: 22, height: 22)
                .background(
                    Circle()
                        .fill(Color.primary.opacity(isHovering ? 0.09 : 0.035))
                )
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .onHover { isHovering = $0 }
    }
}

private struct PopoverIconButton: View {
    let systemName: String
    let help: String
    var isAccent: Bool = false
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isAccent ? StickyTheme.accent : Color.primary.opacity(0.78))
                .frame(width: 26, height: 26)
                .background(
                    Circle()
                        .fill(Color.primary.opacity(isHovering ? 0.12 : 0.055))
                )
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.30), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .onHover { isHovering = $0 }
        .scaleEffect(isHovering ? 1.04 : 1)
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

private struct InlineNoteEditor: View {
    @Binding var text: String

    @FocusState private var isFocused: Bool

    private let fontSize: CGFloat = 12.5

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(StickyTheme.paperGradient)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.system(size: fontSize, weight: .regular, design: .rounded))
                    .foregroundStyle(StickyTheme.ink)
                    .lineSpacing(2)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .tint(StickyTheme.caret)
                    .focused($isFocused)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 6)
                    .scrollIndicators(.hidden)
                    .background(ScrollerHider())

                if text.isEmpty {
                    Text("Текст заметки…")
                        .font(.system(size: fontSize, weight: .regular, design: .rounded))
                        .foregroundStyle(StickyTheme.ink.opacity(0.32))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(height: editorHeight)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(StickyTheme.border.opacity(0.70), lineWidth: 1)
        )
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                isFocused = true
            }
        }
    }

    private var editorHeight: CGFloat {
        let newlineCount = text.components(separatedBy: .newlines).count
        let wrappedCount = Int(ceil(Double(text.count) / 38.0))
        let lines = max(1, max(newlineCount, wrappedCount))
        return min(160, max(68, CGFloat(lines) * 17 + 24))
    }
}

private struct NoteDropDelegate: DropDelegate {
    let targetID: UUID
    @Binding var draggedNoteID: UUID?
    let store: NoteStore

    func dropEntered(info: DropInfo) {
        guard let draggedNoteID, draggedNoteID != targetID else { return }

        withAnimation(.easeInOut(duration: 0.12)) {
            store.move(draggedNoteID, before: targetID)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggedNoteID = nil
        return true
    }
}
