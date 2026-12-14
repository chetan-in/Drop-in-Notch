import SwiftUI

/// Settings popup view for customizing theme, edge glow animation, and shelf behavior.
struct SettingsView: View {
    @ObservedObject var store: ShelfStore
    @ObservedObject var settings: ShelfSettings
    var onClose: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Appearance") {
                    Picker("Color Theme", selection: $settings.theme) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Glow Animation") {
                    ColorPicker(
                        "Glow Color",
                        selection: Binding(
                            get: { settings.glowColor },
                            set: { settings.glowColor = $0 }
                        ),
                        supportsOpacity: false
                    )

                    sliderRow(
                        title: "Size",
                        value: $settings.glowSize,
                        range: 2...24,
                        step: 1,
                        formatted: "\(Int(settings.glowSize)) pt"
                    )

                    sliderRow(
                        title: "Opacity",
                        value: $settings.glowOpacity,
                        range: 0.1...1.0,
                        step: 0.05,
                        formatted: "\(Int(settings.glowOpacity * 100))%"
                    )

                    sliderRow(
                        title: "Speed",
                        value: $settings.glowSpeed,
                        range: 0.25...3.0,
                        step: 0.25,
                        formatted: String(format: "%.2gx", settings.glowSpeed)
                    )

                    sliderRow(
                        title: "Duration",
                        value: $settings.glowDuration,
                        range: 0.5...5.0,
                        step: 0.25,
                        formatted: String(format: "%.2fs", settings.glowDuration)
                    )

                    sliderRow(
                        title: "Delay",
                        value: $settings.glowDelay,
                        range: 0.0...3.0,
                        step: 0.25,
                        formatted: String(format: "%.2fs", settings.glowDelay)
                    )

                    sliderRow(
                        title: "Offset",
                        value: $settings.glowOffset,
                        range: 0.0...8.0,
                        step: 0.5,
                        formatted: String(format: "%.1f pt", settings.glowOffset)
                    )
                }

                Section("Behavior") {
                    Toggle("Show Clear All icon in notch", isOn: $settings.showClearAllButton)
                    Toggle("Start on login", isOn: $settings.launchAtLogin)
                    Toggle("Auto-expand when dragging files", isOn: $settings.autoExpandOnDrag)
                    Toggle("Auto-hide when all items are removed", isOn: $settings.autoHideWhenEmpty)
                    Toggle("Auto-remove item after dragging out", isOn: $store.autoRemoveOnDragOut)
                    Toggle("Group files by type on notch", isOn: $settings.groupFilesByType)
                    Toggle("Enable Shake & Drop floating window", isOn: $settings.shakeToDropEnabled)
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Button("Reset to Defaults") {
                    settings.resetToDefaults()
                }
                Spacer()
                if let onClose {
                    Button("Done", action: onClose)
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: 420, height: 540)
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        formatted: String
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .frame(width: 72, alignment: .leading)
            Slider(value: value, in: range, step: step)
            Text(formatted)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)
        }
    }
}
