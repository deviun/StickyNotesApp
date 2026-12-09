import SwiftUI

struct SideRail: View {
    @ObservedObject var store: NoteStore
    @Binding var isShowingList: Bool
    @Binding var isShowingSettings: Bool
    let isPinned: Bool
    let onAdd: () -> Void
    let onMinimize: () -> Void
    let onTogglePin: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            RailButton(
                systemName: "plus",
                label: "Новая заметка",
                action: onAdd
            )

            ZStack(alignment: .topTrailing) {
                RailButton(
                    systemName: "list.bullet",
                    label: "Все заметки",
                    action: { isShowingList.toggle() }
                )

                if store.notes.count > 1 {
                    Text("\(store.notes.count)")
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 3.5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(StickyTheme.accent))
                        .offset(x: 3, y: -3)
                        .allowsHitTesting(false)
                }
            }
            .popover(isPresented: $isShowingList, arrowEdge: .trailing) {
                NotesListPopover(store: store, onClose: { isShowingList = false })
            }

            RailButton(
                systemName: "minus",
                label: "Свернуть в точку",
                action: onMinimize
            )

            Spacer(minLength: 0)

            RailButton(
                systemName: "gearshape",
                label: "Напоминание",
                action: { isShowingSettings.toggle() }
            )
            .popover(isPresented: $isShowingSettings, arrowEdge: .trailing) {
                AutoRevealSettingsView()
            }

            RailButton(
                systemName: isPinned ? "pin.fill" : "pin.slash",
                label: isPinned
                    ? "Не держать поверх других окон"
                    : "Держать поверх других окон",
                isActive: isPinned,
                action: onTogglePin
            )
        }
        .padding(.vertical, 10)
        .frame(width: 46)
        .frame(maxHeight: .infinity)
        .background(StickyTheme.ink.opacity(0.035))
    }
}

private struct RailButton: View {
    let systemName: String
    let label: String
    var isActive: Bool = false
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(foregroundColor)
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(backgroundColor)
                )
                .overlay(
                    Circle()
                        .strokeBorder(borderColor, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .help(label)
        .accessibilityLabel(label)
        .onHover { isHovering = $0 }
        .scaleEffect(isHovering ? 1.05 : 1)
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }

    private var foregroundColor: Color {
        if isActive {
            return Color(red: 1.00, green: 0.97, blue: 0.83)
        }
        return StickyTheme.ink.opacity(isHovering ? 0.95 : 0.65)
    }

    private var backgroundColor: Color {
        if isActive {
            return StickyTheme.ink.opacity(isHovering ? 0.92 : 0.82)
        }
        return Color.white.opacity(isHovering ? 0.60 : 0.35)
    }

    private var borderColor: Color {
        isActive ? Color.white.opacity(0.28) : Color.white.opacity(0.50)
    }
}
