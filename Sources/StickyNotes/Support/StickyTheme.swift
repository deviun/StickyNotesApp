import SwiftUI

enum StickyTheme {
    static let ink = Color(red: 0.23, green: 0.19, blue: 0.10)
    static let accent = Color(red: 0.70, green: 0.49, blue: 0.08)
    static let caret = Color(red: 0.62, green: 0.42, blue: 0.05)
    static let border = Color(red: 0.81, green: 0.71, blue: 0.40)

    static let paperGradient = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.975, blue: 0.80),
            Color(red: 0.99, green: 0.91, blue: 0.60)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Жёлтый тонированный слой поверх размытия фона.
    static let glassTint = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.97, blue: 0.72).opacity(0.42),
            Color(red: 0.99, green: 0.88, blue: 0.48).opacity(0.30)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Мягкий блик стекла.
    static let glassSheen = LinearGradient(
        colors: [
            Color.white.opacity(0.12),
            Color.white.opacity(0.01),
            Color.white.opacity(0.03)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Светлый кант по краю стекла.
    static let glassBorder = LinearGradient(
        colors: [
            Color.white.opacity(0.80),
            border.opacity(0.55),
            Color.white.opacity(0.25)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
