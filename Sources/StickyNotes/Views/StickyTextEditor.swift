import SwiftUI

struct StickyTextEditor: View {
    @Binding var text: String
    let fontSize: CGFloat
    let placeholder: String
    var horizontalPadding: CGFloat = 12
    var verticalPadding: CGFloat = 8
    @FocusState.Binding var isFocused: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $text)
                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(StickyTheme.ink)
                .lineSpacing(2)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .tint(StickyTheme.caret)
                .padding(.horizontal, max(0, horizontalPadding - 5))
                .padding(.vertical, verticalPadding)
                .scrollIndicators(.hidden)
                .background(ScrollerHider())
                .focused($isFocused)

            if text.isEmpty {
                Text(placeholder)
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundStyle(StickyTheme.ink.opacity(0.28))
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, verticalPadding)
                    .allowsHitTesting(false)
            }
        }
    }
}
