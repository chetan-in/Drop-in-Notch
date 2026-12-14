import AppKit
import os
import ServiceManagement
import SwiftUI

/// Color theme presets for the notch shelf surface and chrome.
enum AppTheme: String, CaseIterable, Identifiable {
    case obsidian = "Obsidian"
    case midnight = "Midnight"
    case graphite = "Graphite"
    case emerald = "Emerald"

    var id: String { rawValue }

    var backgroundColor: Color {
        switch self {
        case .obsidian:
            return Color.black.opacity(0.92)
        case .midnight:
            return Color(red: 0.06, green: 0.10, blue: 0.20).opacity(0.94)
        case .graphite:
            return Color(red: 0.16, green: 0.17, blue: 0.19).opacity(0.94)
        case .emerald:
            return Color(red: 0.05, green: 0.16, blue: 0.13).opacity(0.94)
        }
    }

    var cardFillOpacity: Double {
        switch self {
        case .obsidian, .midnight, .emerald:
            return 0.10
        case .graphite:
            return 0.14
        }
    }
}

/// Persisted user preferences for theme, edge glow animation, and shelf behavior.
@MainActor
final class ShelfSettings: ObservableObject {
    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    @Published var glowColorHex: String {
        didSet { defaults.set(glowColorHex, forKey: Keys.glowColorHex) }
    }

    @Published var glowSize: Double {
        didSet { defaults.set(glowSize, forKey: Keys.glowSize) }
    }

    @Published var glowOpacity: Double {
        didSet { defaults.set(glowOpacity, forKey: Keys.glowOpacity) }
    }

    @Published var glowSpeed: Double {
        didSet { defaults.set(glowSpeed, forKey: Keys.glowSpeed) }
    }

    @Published var glowDuration: Double {
        didSet { defaults.set(glowDuration, forKey: Keys.glowDuration) }
    }

    @Published var glowDelay: Double {
        didSet { defaults.set(glowDelay, forKey: Keys.glowDelay) }
    }

    @Published var glowOffset: Double {
        didSet { defaults.set(glowOffset, forKey: Keys.glowOffset) }
    }

    @Published var showClearAllButton: Bool {
        didSet { defaults.set(showClearAllButton, forKey: Keys.showClearAllButton) }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: Keys.launchAtLogin)
            applyLaunchAtLogin(launchAtLogin)
        }
    }

    @Published var autoExpandOnDrag: Bool {
        didSet { defaults.set(autoExpandOnDrag, forKey: Keys.autoExpandOnDrag) }
    }

    @Published var autoHideWhenEmpty: Bool {
        didSet { defaults.set(autoHideWhenEmpty, forKey: Keys.autoHideWhenEmpty) }
    }

    @Published var groupFilesByType: Bool {
        didSet { defaults.set(groupFilesByType, forKey: Keys.groupFilesByType) }
    }

    @Published var shakeToDropEnabled: Bool {
        didSet { defaults.set(shakeToDropEnabled, forKey: Keys.shakeToDropEnabled) }
    }

    private let defaults = UserDefaults.standard
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ShelfSettings")

    private enum Keys {
        static let theme = "NotchShelf.settings.theme"
        static let glowColorHex = "NotchShelf.settings.glowColorHex"
        static let glowSize = "NotchShelf.settings.glowSize"
        static let glowOpacity = "NotchShelf.settings.glowOpacity"
        static let glowSpeed = "NotchShelf.settings.glowSpeed"
        static let glowDuration = "NotchShelf.settings.glowDuration"
        static let glowDelay = "NotchShelf.settings.glowDelay"
        static let glowOffset = "NotchShelf.settings.glowOffset"
        static let showClearAllButton = "NotchShelf.settings.showClearAllButton"
        static let launchAtLogin = "NotchShelf.settings.launchAtLogin"
        static let autoExpandOnDrag = "NotchShelf.settings.autoExpandOnDrag"
        static let autoHideWhenEmpty = "NotchShelf.settings.autoHideWhenEmpty"
        static let groupFilesByType = "NotchShelf.settings.groupFilesByType"
        static let shakeToDropEnabled = "NotchShelf.settings.shakeToDropEnabled"
    }

    init() {
        let defaults = UserDefaults.standard
        let storedTheme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init(rawValue:)) ?? .obsidian
        self.theme = storedTheme
        self.glowColorHex = defaults.string(forKey: Keys.glowColorHex) ?? "#0A84FF"
        self.glowSize = defaults.object(forKey: Keys.glowSize) != nil ? defaults.double(forKey: Keys.glowSize) : 8.0
        self.glowOpacity = defaults.object(forKey: Keys.glowOpacity) != nil ? defaults.double(forKey: Keys.glowOpacity) : 0.85
        self.glowSpeed = defaults.object(forKey: Keys.glowSpeed) != nil ? defaults.double(forKey: Keys.glowSpeed) : 1.0
        self.glowDuration = defaults.object(forKey: Keys.glowDuration) != nil ? defaults.double(forKey: Keys.glowDuration) : 2.0
        self.glowDelay = defaults.object(forKey: Keys.glowDelay) != nil ? defaults.double(forKey: Keys.glowDelay) : 0.25
        self.glowOffset = defaults.object(forKey: Keys.glowOffset) != nil ? defaults.double(forKey: Keys.glowOffset) : 2.0
        self.showClearAllButton = defaults.object(forKey: Keys.showClearAllButton) != nil ? defaults.bool(forKey: Keys.showClearAllButton) : true
        self.launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        self.autoExpandOnDrag = defaults.object(forKey: Keys.autoExpandOnDrag) != nil ? defaults.bool(forKey: Keys.autoExpandOnDrag) : true
        self.autoHideWhenEmpty = defaults.bool(forKey: Keys.autoHideWhenEmpty)
        self.groupFilesByType = defaults.object(forKey: Keys.groupFilesByType) != nil ? defaults.bool(forKey: Keys.groupFilesByType) : true
        self.shakeToDropEnabled = defaults.object(forKey: Keys.shakeToDropEnabled) != nil ? defaults.bool(forKey: Keys.shakeToDropEnabled) : true
    }

    var glowColor: Color {
        get { Color(hex: glowColorHex) ?? .accentColor }
        set { glowColorHex = newValue.toHex() ?? "#0A84FF" }
    }

    func resetToDefaults() {
        theme = .obsidian
        glowColorHex = "#0A84FF"
        glowSize = 8.0
        glowOpacity = 0.85
        glowSpeed = 1.0
        glowDuration = 2.0
        glowDelay = 0.25
        glowOffset = 2.0
        showClearAllButton = true
        launchAtLogin = false
        autoExpandOnDrag = true
        autoHideWhenEmpty = false
        groupFilesByType = true
        shakeToDropEnabled = true
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            logger.info("Launch at login set to \(enabled)")
        } catch {
            logger.debug("SMAppService update skipped/failed (expected when unbundled): \(error.localizedDescription, privacy: .public)")
        }
    }
}

private extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let int = UInt64(cleaned, radix: 16) else {
            return nil
        }
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }

    func toHex() -> String? {
        guard let nsColor = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(nsColor.redComponent * 255))
        let g = Int(round(nsColor.greenComponent * 255))
        let b = Int(round(nsColor.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
