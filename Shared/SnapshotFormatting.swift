import Foundation

enum SnapshotFormatting {
    static let newYork = TimeZone(identifier: "America/New_York") ?? .current

    static let maskedValue = "••••"

    static func currency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
    }

    static func currency(_ value: Double, hidden: Bool) -> String {
        hidden ? maskedValue : currency(value)
    }

    static func signedCurrency(_ value: Double) -> String {
        let formatted = currency(abs(value))
        if value > 0 { return "+\(formatted)" }
        if value < 0 { return "-\(formatted)" }
        return formatted
    }

    static func signedCurrency(_ value: Double, hidden: Bool) -> String {
        hidden ? maskedValue : signedCurrency(value)
    }

    /// Formats a live balance delta as `+$100.00 (1.00%)`.
    /// `percent` is percentage points (`1.25` → `1.25%`), not a decimal fraction.
    static func balanceChange(amount: Double, percent: Double) -> String {
        let amountText = signedCurrency(amount)
        let percentText: String
        if percent < 0 {
            percentText = String(format: "-%.2f%%", abs(percent))
        } else {
            percentText = String(format: "%.2f%%", percent)
        }
        return "\(amountText) (\(percentText))"
    }

    static func balanceChange(amount: Double, percent: Double, hidden: Bool) -> String {
        hidden ? maskedValue : balanceChange(amount: amount, percent: percent)
    }

    static func transactionDate(_ date: Date, now: Date = Date()) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = newYork
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday"
        }
        let formatter = DateFormatter()
        formatter.timeZone = newYork
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    static func updatedLine(_ date: Date, now: Date = Date(), prefix: String = "Updated") -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = newYork
        let time = timeET(date)
        if calendar.isDate(date, inSameDayAs: now) {
            return "\(prefix) today, \(time)"
        }
        let formatter = DateFormatter()
        formatter.timeZone = newYork
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMM d"
        return "\(prefix) \(formatter.string(from: date)), \(time)"
    }

    static func timeET(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = newYork
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: date)) ET"
    }

    static func shortUpdated(_ date: Date) -> String {
        "Updated \(timeET(date))"
    }
}
