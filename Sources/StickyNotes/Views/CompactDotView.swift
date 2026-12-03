import SwiftUI

struct CompactDotView: View {
    let onExpand: () -> Void

    @State private var isHovering = false

    var body: some View {
        ZStack {
            StickerGlassBackground(cornerRadius: 23)
                .allowsHitTesting(false)
            StickyTheme.glassTint
                .allowsHitTesting(false)
            StickyTheme.glassSheen
                .allowsHitTesting(false)

            Circle()
                .fill(Color.white.opacity(isHovering ? 0.12 : 0))
                .allowsHitTesting(false)

            Button(action: onExpand) {
                Image(systemName: "note.text")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(
                        StickyTheme.ink.opacity(isHovering ? 0.85 : 0.58)
                    )
                    .frame(width: 46, height: 46)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .onHover { isHovering = $0 }
            .help("Развернуть стикер")
            .accessibilityLabel("Развернуть стикер")
        }
        .frame(width: 46, height: 46)
        .clipShape(Circle())
        .overlay {
            Circle()
                .strokeBorder(StickyTheme.glassBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}
