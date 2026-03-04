import Foundation
import SwiftUI

enum Constants {
    enum OCR {
        static let confidenceThreshold: Float = 0.7
        static let debounceInterval: TimeInterval = 2.0
    }

    enum API {
        static let claudeModel = "claude-sonnet-4-5-20250929"
        static let maxTokensPerCall = 8000
        static let recentEntriesForOnDemand = 5
        static let keychainAPIKeyAccount = "MindPenClaudeAPIKey"
        static let keychainService = "com.mindpen.app"
    }

    enum Analysis {
        // Weekly analysis fires on Sunday evening
        static let weeklyAnalysisDayOfWeek = 1  // Sunday in Calendar (1=Sun)
        static let weeklyAnalysisHour = 20       // 8 PM
        static let weeklyAnalysisMinute = 0
    }

    enum Colors {
        static let paperBackground = Color(red: 0.98, green: 0.96, blue: 0.92)
        static let paperDark = Color(red: 0.94, green: 0.91, blue: 0.86)
        static let inkPrimary = Color(red: 0.15, green: 0.12, blue: 0.08)
        static let inkSecondary = Color(red: 0.45, green: 0.40, blue: 0.35)
        static let accentWarm = Color(red: 0.70, green: 0.45, blue: 0.30)
        static let moodCalm = Color(red: 0.35, green: 0.60, blue: 0.85)
        static let moodNeutral = Color(red: 0.85, green: 0.75, blue: 0.30)
        static let moodDistressed = Color(red: 0.80, green: 0.35, blue: 0.35)
        static let shadowColor = Color.black.opacity(0.08)
    }

    enum Typography {
        static let journalFont = "Georgia"
        static let uiFont = "Georgia-Italic"
        static let monoFont = "Courier"
    }

    enum Layout {
        static let canvasPadding: CGFloat = 24
        static let toolbarCornerRadius: CGFloat = 16
        static let cardCornerRadius: CGFloat = 12
        static let thumbnailSize: CGSize = CGSize(width: 120, height: 160)
    }

    enum Storage {
        static let maxEntriesInMemory = 100
        static let maxInsightsStored = 52  // ~1 year of weekly insights
    }
}
