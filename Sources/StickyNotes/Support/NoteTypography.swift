import AppKit
import Foundation

enum NoteTypography {
    /// Наибольший шрифт, при котором текст ещё помещается в доступную область.
    static func fittingPointSize(
        for text: String,
        in area: CGSize,
        horizontalPadding: CGFloat = 12,
        verticalPadding: CGFloat = 8,
        min minimum: CGFloat = 9,
        max maximum: CGFloat = 44
    ) -> CGFloat {
        guard area.width > 1, area.height > 1 else { return minimum }

        // Небольшой запас, чтобы текст не упирался в границу и не вызывал скролл.
        let width = max(24, area.width - 2 * horizontalPadding - 12)
        let height = max(18, area.height - 2 * verticalPadding - 16)

        guard !text.isEmpty else { return maximum }

        if measuredHeight(text, pointSize: maximum, width: width) <= height {
            return maximum
        }

        if measuredHeight(text, pointSize: minimum, width: width) > height {
            return minimum
        }

        var low = minimum
        var high = maximum

        for _ in 0..<8 {
            let middle = (low + high) / 2

            if measuredHeight(text, pointSize: middle, width: width) <= height {
                low = middle
            } else {
                high = middle
            }
        }

        return max(minimum, (low * 2).rounded(.down) / 2)
    }

    private static func measuredHeight(
        _ text: String,
        pointSize: CGFloat,
        width: CGFloat
    ) -> CGFloat {
        let font = noteFont(pointSize: pointSize)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraph
        ]

        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )

        return ceil(rect.height)
    }

    private static func noteFont(pointSize: CGFloat) -> NSFont {
        let base = NSFont.systemFont(ofSize: pointSize, weight: .medium)

        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else {
            return base
        }

        return NSFont(descriptor: descriptor, size: pointSize) ?? base
    }
}
