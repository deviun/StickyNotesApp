import SwiftUI

struct AutoRevealSettingsView: View {
    @AppStorage(AutoRevealSettings.enabledKey) private var isEnabled = false
    @AppStorage(AutoRevealSettings.minutesKey) private var minutes = AutoRevealSettings.defaultMinutes

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(StickyTheme.accent)

                Text("Напоминание")
                    .font(.system(size: 13, weight: .semibold))
            }

            Toggle("Показывать по таймеру", isOn: $isEnabled)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .font(.system(size: 11, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Text("Каждые")

                TextField("", value: $minutes, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.center)
                    .frame(width: 54)

                Text("мин")

                Stepper("", value: $minutes, in: AutoRevealSettings.range)
                    .labelsHidden()
                    .controlSize(.small)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.55)

            Text("Свёрнутый стикер раскроется поверх других окон. Фокус останется в текущем приложении.")
                .font(.system(size: 9.5))
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(width: 258, alignment: .leading)
        .background(StickyTheme.glassTint)
        .onChange(of: isEnabled) { _, newValue in
            guard newValue, minutes < AutoRevealSettings.range.lowerBound else { return }
            minutes = AutoRevealSettings.defaultMinutes
        }
        .onDisappear {
            minutes = min(
                max(minutes, AutoRevealSettings.range.lowerBound),
                AutoRevealSettings.range.upperBound
            )
        }
    }
}
