import Foundation
import SwiftUI
import CryptoKit

// MARK: - Date Extensions
extension Date {
    var journalHeaderFormat: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: self)
    }

    var shortMonthDay: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: self)
    }

    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }

    var iso8601DayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }

    func startOfDay() -> Date {
        Calendar.current.startOfDay(for: self)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }
}

// MARK: - Float Extensions
extension Float {
    var moodColor: Color {
        switch self {
        case 0.0..<0.35: return Constants.Colors.moodDistressed
        case 0.35..<0.65: return Constants.Colors.moodNeutral
        case 0.65...1.0: return Constants.Colors.moodCalm
        default: return Constants.Colors.moodNeutral
        }
    }

    var moodLabel: String {
        switch self {
        case 0.0..<0.20: return "Distressed"
        case 0.20..<0.40: return "Low"
        case 0.40..<0.60: return "Neutral"
        case 0.60..<0.80: return "Good"
        case 0.80...1.0: return "Thriving"
        default: return "Neutral"
        }
    }
}

// MARK: - View Extensions
extension View {
    func paperCard(cornerRadius: CGFloat = Constants.Layout.cardCornerRadius) -> some View {
        self
            .background(Constants.Colors.paperBackground)
            .cornerRadius(cornerRadius)
            .shadow(color: Constants.Colors.shadowColor, radius: 4, x: 0, y: 2)
    }

    func journalFont(size: CGFloat = 16, weight: Font.Weight = .regular) -> some View {
        self.font(.custom(Constants.Typography.journalFont, size: size).weight(weight))
    }
}

// MARK: - String Extensions
extension String {
    var wordCount: Int {
        components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .count
    }

    func truncated(to length: Int, trailing: String = "...") -> String {
        count > length ? String(prefix(length)) + trailing : self
    }
}

// MARK: - Data Extensions
extension Data {
    var sha256Hash: String {
        let hash = SHA256.hash(data: self)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Color Extensions
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
