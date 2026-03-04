import Foundation
import BackgroundTasks
import SwiftData

class AnalysisScheduler {
    static let shared = AnalysisScheduler()
    static let backgroundTaskIdentifier = "com.mindpen.weekly-analysis"

    private init() {}

    // MARK: - Registration
    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.backgroundTaskIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGProcessingTask else { return }
            self.handleWeeklyAnalysis(task: refreshTask)
        }
    }

    // MARK: - Scheduling
    func scheduleWeeklyAnalysis() {
        let request = BGProcessingTaskRequest(identifier: Self.backgroundTaskIdentifier)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false

        // Schedule for Sunday evening
        request.earliestBeginDate = nextSundayEvening()

        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("AnalysisScheduler: Failed to schedule background task: \(error)")
        }
    }

    func cancelScheduledAnalysis() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.backgroundTaskIdentifier)
    }

    // MARK: - Task Handler
    private func handleWeeklyAnalysis(task: BGProcessingTask) {
        // Reschedule for next week immediately
        scheduleWeeklyAnalysis()

        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        Task {
            do {
                try await performWeeklyAnalysis()
                task.setTaskCompleted(success: true)
            } catch {
                print("AnalysisScheduler: Weekly analysis failed: \(error)")
                task.setTaskCompleted(success: false)
            }
        }
    }

    private func performWeeklyAnalysis() async throws {
        let container = try ModelContainer(
            for: JournalEntry.self, TherapistInsight.self, ActionItem.self
        )
        let context = ModelContext(container)

        // Fetch this week's entries
        let weekStart = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let descriptor = FetchDescriptor<JournalEntry>(
            predicate: #Predicate { $0.createdAt >= weekStart },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let weekEntries = try context.fetch(descriptor)

        guard !weekEntries.isEmpty else { return }

        // Fetch incomplete action items
        let itemDescriptor = FetchDescriptor<ActionItem>(
            predicate: #Predicate { !$0.isCompleted }
        )
        let incompleteItems = try context.fetch(itemDescriptor)

        // Build monthly summary from past insights
        let insightDescriptor = FetchDescriptor<TherapistInsight>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let recentInsights = try context.fetch(insightDescriptor)
        let monthlySummary = buildMonthlySummary(from: Array(recentInsights.prefix(4)))

        let apiService = ClaudeAPIService()
        _ = try await apiService.requestWeeklyAnalysis(
            weekEntries: weekEntries,
            monthlySummary: monthlySummary,
            incompleteItems: incompleteItems,
            context: context
        )
    }

    private func buildMonthlySummary(from insights: [TherapistInsight]) -> String {
        guard !insights.isEmpty else { return "" }

        var summary = "Recent themes and patterns:\n"
        for insight in insights {
            let dateStr = insight.createdAt.iso8601DayString
            let distortionNames = insight.distortionsDetected.map { $0.type.displayName }.joined(separator: ", ")
            summary += "- \(dateStr): Mood \(String(format: "%.0f%%", insight.moodScore * 100)), trend \(insight.moodTrend.displayName)"
            if !distortionNames.isEmpty {
                summary += ", patterns: \(distortionNames)"
            }
            summary += "\n"
        }
        return summary
    }

    // MARK: - Date Helpers
    private func nextSundayEvening() -> Date {
        let calendar = Calendar.current
        let now = Date()

        var components = DateComponents()
        components.weekday = Constants.Analysis.weeklyAnalysisDayOfWeek
        components.hour = Constants.Analysis.weeklyAnalysisHour
        components.minute = Constants.Analysis.weeklyAnalysisMinute

        guard let nextSunday = calendar.nextDate(
            after: now,
            matching: components,
            matchingPolicy: .nextTime
        ) else {
            // Fallback: 7 days from now
            return calendar.date(byAdding: .day, value: 7, to: now) ?? now
        }

        return nextSunday
    }

    // MARK: - Manual Trigger (for testing)
    func triggerAnalysisNow(context: ModelContext) async throws {
        let weekStart = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let descriptor = FetchDescriptor<JournalEntry>(
            predicate: #Predicate { $0.createdAt >= weekStart },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let weekEntries = try context.fetch(descriptor)

        let itemDescriptor = FetchDescriptor<ActionItem>(
            predicate: #Predicate { !$0.isCompleted }
        )
        let incompleteItems = try context.fetch(itemDescriptor)

        let apiService = ClaudeAPIService()
        _ = try await apiService.requestWeeklyAnalysis(
            weekEntries: weekEntries,
            monthlySummary: "",
            incompleteItems: incompleteItems,
            context: context
        )
    }
}

// Date extension needed here
private extension Date {
    var iso8601DayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
}
