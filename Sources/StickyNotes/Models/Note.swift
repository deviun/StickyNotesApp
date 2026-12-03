import Foundation

struct Note: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String
    let createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), text: String = "", createdAt: Date = Date(), updatedAt: Date? = nil) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
    }

    private var nonEmptyLines: [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var title: String {
        nonEmptyLines.first ?? "Пустая заметка"
    }

    var snippet: String {
        let rest = nonEmptyLines.dropFirst().joined(separator: "  ")
        guard !rest.isEmpty else { return "" }
        return rest.count > 120 ? String(rest.prefix(120)) + "…" : rest
    }
}
