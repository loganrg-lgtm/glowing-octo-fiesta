import SwiftUI
import Charts

struct MoodChartView: View {
    let entries: [JournalEntry]
    let days: Int  // 30 or 90

    var moodData: [MoodDataPoint] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return entries
            .filter { $0.createdAt >= cutoff && $0.moodScore != nil }
            .map { MoodDataPoint(date: $0.createdAt, score: $0.moodScore!) }
            .sorted { $0.date < $1.date }
    }

    var averageMood: Float {
        guard !moodData.isEmpty else { return 0.5 }
        return moodData.map { $0.score }.reduce(0, +) / Float(moodData.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Summary stats
            HStack(spacing: 20) {
                moodStat(label: "Average", value: averageMood.moodLabel, color: averageMood.moodColor)

                if let highest = moodData.max(by: { $0.score < $1.score }) {
                    moodStat(label: "Best day", value: highest.date.shortMonthDay, color: Constants.Colors.moodCalm)
                }

                if let lowest = moodData.min(by: { $0.score < $1.score }) {
                    moodStat(label: "Hardest day", value: lowest.date.shortMonthDay, color: Constants.Colors.moodDistressed)
                }
            }

            if moodData.isEmpty {
                emptyChartView
            } else {
                // Chart
                Chart(moodData) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        yStart: .value("Base", 0),
                        yEnd: .value("Mood", point.score)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                averageMood.moodColor.opacity(0.3),
                                averageMood.moodColor.opacity(0.05)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Mood", point.score)
                    )
                    .foregroundStyle(averageMood.moodColor)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2))

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Mood", point.score)
                    )
                    .foregroundStyle(averageMood.moodColor)
                    .symbolSize(30)
                }
                .chartYScale(domain: 0...1)
                .chartYAxis {
                    AxisMarks(values: [0, 0.5, 1]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                            .foregroundStyle(Constants.Colors.inkSecondary.opacity(0.2))
                        AxisValueLabel {
                            if let floatVal = value.as(Double.self) {
                                Text(Float(floatVal).moodLabel)
                                    .font(.custom(Constants.Typography.journalFont, size: 10))
                                    .foregroundColor(Constants.Colors.inkSecondary)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: days / 5)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date.shortMonthDay)
                                    .font(.custom(Constants.Typography.journalFont, size: 10))
                                    .foregroundColor(Constants.Colors.inkSecondary)
                            }
                        }
                    }
                }
                .frame(height: 180)
            }
        }
    }

    private func moodStat(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.custom(Constants.Typography.journalFont, size: 11))
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.7))
                .textCase(.uppercase)
                .kerning(0.3)
            Text(value)
                .font(.custom(Constants.Typography.journalFont, size: 14))
                .foregroundColor(color)
        }
    }

    private var emptyChartView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Constants.Colors.paperDark)
                .frame(height: 140)

            VStack(spacing: 8) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 28, weight: .ultraLight))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.4))
                Text("Mood data will appear after your first AI session")
                    .font(.custom(Constants.Typography.journalFont, size: 13))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
}

struct MoodDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let score: Float
}
