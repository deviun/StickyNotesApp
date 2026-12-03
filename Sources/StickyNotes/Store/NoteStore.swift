import Combine
import Foundation

final class NoteStore: ObservableObject {
    @Published private(set) var notes: [Note]
    @Published private(set) var currentNoteID: UUID

    private let fileURL: URL

    var currentNote: Note? {
        notes.first { $0.id == currentNoteID }
    }

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.makeDefaultFileURL()

        let initial = Note()
        self.notes = [initial]
        self.currentNoteID = initial.id

        load()
    }

    // MARK: - Изменения

    func createNote() {
        // Пустая заметка уже есть — не плодим вторую.
        if let current = currentNote, current.isEmpty {
            return
        }

        if let empty = notes.first(where: { $0.isEmpty }) {
            currentNoteID = empty.id
            save()
            return
        }

        let note = Note()
        notes.insert(note, at: 0)
        currentNoteID = note.id
        save()
    }

    func select(_ id: UUID) {
        guard currentNoteID != id, notes.contains(where: { $0.id == id }) else { return }
        currentNoteID = id
        save()
    }

    func updateText(_ text: String, for id: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == id }),
              notes[index].text != text else { return }

        notes[index].text = text
        notes[index].updatedAt = Date()
        save()
    }

    func deleteAllNotes() {
        // Не создаём новый пустой объект, если пустая заметка уже есть.
        let emptyNote = notes.first(where: { $0.isEmpty })
        let replacement = emptyNote ?? Note()

        notes = [replacement]
        currentNoteID = replacement.id
        save()
    }

    func delete(_ id: UUID) {
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return }

        notes.remove(at: index)

        if notes.isEmpty {
            let replacement = Note()
            notes = [replacement]
            currentNoteID = replacement.id
        } else if currentNoteID == id {
            currentNoteID = notes[min(index, notes.count - 1)].id
        }

        save()
    }

    func move(_ id: UUID, before targetID: UUID) {
        guard id != targetID,
              let source = notes.firstIndex(where: { $0.id == id }),
              notes.contains(where: { $0.id == targetID }) else { return }

        var updated = notes
        let note = updated.remove(at: source)

        guard let target = updated.firstIndex(where: { $0.id == targetID }) else { return }
        updated.insert(note, at: target)

        guard updated != notes else { return }
        notes = updated
        save()
    }

    // MARK: - Файл

    private struct StoredNotes: Codable {
        var version: Int
        var notes: [Note]
        var currentNoteID: UUID?
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }

        do {
            let data = try Data(contentsOf: fileURL)
            let stored = try JSONDecoder().decode(StoredNotes.self, from: data)

            guard !stored.notes.isEmpty else { return }

            notes = stored.notes

            if let currentNoteID = stored.currentNoteID,
               stored.notes.contains(where: { $0.id == currentNoteID }) {
                self.currentNoteID = currentNoteID
            } else {
                currentNoteID = stored.notes[0].id
            }
        } catch {
            NSLog("StickyNotes: не удалось прочитать заметки: %@", String(describing: error))
            backUpUnreadableFile()
        }
    }

    private func save() {
        let stored = StoredNotes(version: 1, notes: notes, currentNoteID: currentNoteID)

        do {
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(stored)

            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("StickyNotes: не удалось сохранить заметки: %@", String(describing: error))
        }
    }

    private func backUpUnreadableFile() {
        let backupURL = fileURL
            .deletingPathExtension()
            .appendingPathExtension("broken.json")

        try? FileManager.default.removeItem(at: backupURL)
        try? FileManager.default.moveItem(at: fileURL, to: backupURL)
    }

    private static func makeDefaultFileURL() -> URL {
        let supportDirectory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            ?? FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)

        return supportDirectory
            .appendingPathComponent("StickyNotes", isDirectory: true)
            .appendingPathComponent("notes.json", isDirectory: false)
    }
}
