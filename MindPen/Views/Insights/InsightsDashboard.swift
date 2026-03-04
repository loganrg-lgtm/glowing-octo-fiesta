import SwiftUI
import SwiftData

struct InsightsDashboard: View {
    let entries: [JournalEntry]

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TherapistInsight.createdAt, order: .reverse) private var insights: [TherapistInsight]

    @State private var selectedTimeframe = 30

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Colors.paperBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        // Timeframe selector
                        timeframeSelector

                        // Mood chart section
                        dashboardSection("Mood Over Time", icon: "chart.line.uptrend.xyaxis") {
                            MoodChartView(entries: entries, days: selectedTimeframe)
                        }

                        // Top cognitive distortions
                        dashboardSection("Thinking Patterns", icon: "brain") {
                            DistortionChart(entries: entries)
                        }

                        // Active action items
                        dashboardSection("Open Action Items", icon: "checklist") {
                            ActiveActionItemsView()
                        }

                        // Connections web
                        dashboardSection("Thematic Connections", icon: "point.3.connected.trianglepath.dotted") {
                            ConnectionsWebView(insights: insights)
                        }

                        // Writing streak & stats
                        dashboardSection("Writing Stats", icon: "pencil.and.list.clipboard") {
                            WritingStatsView(entries: entries)
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                        .font(.custom(Constants.Typography.journalFont, size: 16))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }
            }
        }
    }

    private var timeframeSelector: some View {
        HStack(spacing: 0) {
            ForEach([30, 90], id: \.self) { days in
                Button {
                    withAnimation { selectedTimeframe = days }
                } label: {
                    Text("\(days) days")
                        .font(.custom(Constants.Typography.journalFont, size: 14))
                        .foregroundColor(selectedTimeframe == days ? .white : Constants.Colors.inkSecondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(selectedTimeframe == days ? Constants.Colors.accentWarm : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Constants.Colors.paperDark)
        )
    }

    private func dashboardSection<Content: View>(
        _ title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: icon)
                .font(.custom(Constants.Typography.journalFont, size: 16))
                .foregroundColor(Constants.Colors.inkPrimary)

            Divider()

            content()
        }
        .padding(20)
        .paperCard()
    }
}

// MARK: - Writing Stats View
struct WritingStatsView: View {
    let entries: [JournalEntry]

    var totalEntries: Int { entries.count }

    var totalWords: Int {
        entries.reduce(0) { $0 + $1.transcribedText.wordCount }
    }

    var longestStreak: Int {
        guard !entries.isEmpty else { return 0 }
        let sortedDates = entries.map { Calendar.current.startOfDay(for: $0.createdAt) }
            .sorted()
            .removingDuplicates()

        var longest = 1
        var current = 1

        for i in 1..<sortedDates.count {
            let diff = Calendar.current.dateComponents([.day], from: sortedDates[i-1], to: sortedDates[i]).day ?? 0
            if diff == 1 {
                current += 1
                longest = max(longest, current)
            } else {
                current = 1
            }
        }
        return longest
    }

    var firstEntryDate: Date? {
        entries.min(by: { $0.createdAt < $1.createdAt })?.createdAt
    }

    var body: some View {
        HStack(spacing: 0) {
            statItem(value: "\(totalEntries)", label: "Entries")
            statDivider
            statItem(value: "\(totalWords)", label: "Words")
            statDivider
            statItem(value: "\(longestStreak)", label: "Best streak")

            if let first = firstEntryDate {
                statDivider
                statItem(value: first.shortMonthDay, label: "Since")
            }
        }
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.custom(Constants.Typography.journalFont, size: 22))
                .foregroundColor(Constants.Colors.inkPrimary)
                .monospacedDigit()

            Text(label)
                .font(.custom(Constants.Typography.journalFont, size: 11))
                .foregroundColor(Constants.Colors.inkSecondary)
                .textCase(.uppercase)
                .kerning(0.3)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Constants.Colors.inkSecondary.opacity(0.15))
            .frame(width: 1, height: 36)
    }
}

// MARK: - Array unique helper
extension Array where Element: Hashable {
    func removingDuplicates() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
