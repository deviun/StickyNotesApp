import Foundation

/// Настройки автоматического раскрытия свёрнутого стикера.
enum AutoRevealSettings {
    static let enabledKey = "sticky.autoRevealEnabled"
    static let minutesKey = "sticky.autoRevealMinutes"
    static let defaultMinutes = 30
    static let range = 1...720

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static var minutes: Int {
        let value = UserDefaults.standard.integer(forKey: minutesKey)
        guard value > 0 else { return defaultMinutes }
        return min(max(value, range.lowerBound), range.upperBound)
    }
}
