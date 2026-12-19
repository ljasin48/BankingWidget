import SwiftUI

enum BankingTheme {
    static let background = Color(red: 0.07, green: 0.07, blue: 0.07)
    static let card = Color(red: 0.14, green: 0.14, blue: 0.14)
    static let cardElevated = Color(red: 0.18, green: 0.18, blue: 0.18)
    static let divider = Color.white.opacity(0.08)
    static let text = Color.white
    static let secondary = Color.white.opacity(0.55)
    static let tertiary = Color.white.opacity(0.38)
    static let green = Color(red: 0.19, green: 0.82, blue: 0.35)
    static let greenDeep = Color(red: 0.12, green: 0.55, blue: 0.28)
    static let income = Color(red: 0.20, green: 0.84, blue: 0.36)
    static let pending = Color(red: 0.93, green: 0.74, blue: 0.22)
    static let danger = Color(red: 0.96, green: 0.38, blue: 0.36)
    static let stale = Color(red: 0.93, green: 0.74, blue: 0.22)
    static let cached = Color(red: 0.45, green: 0.68, blue: 0.96)
    static let savingsTint = Color(red: 0.18, green: 0.62, blue: 0.48)
    static let checkingTint = Color(red: 0.20, green: 0.70, blue: 0.38)
    static let platinumTint = Color(red: 0.55, green: 0.55, blue: 0.58)

    static func badgeColor(for presentation: SnapshotPresentation) -> Color {
        switch presentation {
        case .updated, .refreshing, .setup: green
        case .stale: stale
        case .error, .missingSource: danger
        case .offline: cached
        }
    }
}
