import Foundation

struct TimeFormatter {
    static func formatDuration(seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h\(String(format: "%02d", minutes))m"
        }
        return "\(minutes)m"
    }

    static func formatCurrency(_ amount: Double) -> String {
        return String(format: "¥%.2f", amount)
    }

    static func formatCurrencyCompact(_ amount: Double) -> String {
        if amount >= 10000 {
            return String(format: "¥%.1f万", amount / 10000)
        }
        return String(format: "¥%.2f", amount)
    }
}
