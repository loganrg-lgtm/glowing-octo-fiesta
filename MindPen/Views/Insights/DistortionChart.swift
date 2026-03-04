import SwiftUI
import Charts

struct DistortionChart: View {
    let entries: [JournalEntry]

    var distortionFrequency: [(CognitiveDistortion, Int)] {
        var counts: [CognitiveDistortion: Int] = [:]
        for entry in entries {
            for distortion in entry.cognitiveDistortions {
                counts[distortion, default: 0] += 1
            }
        }
        return counts
            .sorted { $0.value > $1.value }
            .map { ($0.key, $0.value) }
    }

    var body: some View {
        if distortionFrequency.isEmpty {
            emptyState
        } else {
            VStack(alignment: .leading, spacing: 16) {
                // Top 5 distortions
                ForEach(Array(distortionFrequency.prefix(5).enumerated()), id: \.offset) { index, item in
                    DistortionFrequencyRow(
                        distortion: item.0,
                        count: item.1,
                        maxCount: distortionFrequency.first?.1 ?? 1
                    )
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal")
                .font(.system(size: 32, weight: .ultraLight))
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.4))
            Text("No patterns detected yet")
                .font(.custom(Constants.Typography.journalFont, size: 14))
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
            Text("Cognitive patterns appear after your therapist reviews your entries")
                .font(.custom(Constants.Typography.journalFont, size: 12))
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

struct DistortionFrequencyRow: View {
    let distortion: CognitiveDistortion
    let count: Int
    let maxCount: Int

    var proportion: Double {
        maxCount > 0 ? Double(count) / Double(maxCount) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(distortion.displayName)
                    .font(.custom(Constants.Typography.journalFont, size: 13))
                    .foregroundColor(Constants.Colors.inkPrimary)

                Spacer()

                Text("\(count)×")
                    .font(.custom(Constants.Typography.journalFont, size: 13))
                    .foregroundColor(Color(hex: distortion.accentColor))
                    .monospacedDigit()
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Constants.Colors.paperDark)
                        .frame(height: 6)

                    // Filled bar
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(hex: distortion.accentColor).opacity(0.7))
                        .frame(width: geometry.size.width * proportion, height: 6)
                        .animation(.easeOut(duration: 0.6), value: proportion)
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - Connections Web View (simplified)
struct ConnectionsWebView: View {
    let insights: [TherapistInsight]

    var allConnections: [EntryConnection] {
        insights.flatMap { $0.connections }
    }

    var body: some View {
        if allConnections.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 36, weight: .ultraLight))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.4))
                Text("Connections appear as your therapist discovers patterns across entries")
                    .font(.custom(Constants.Typography.journalFont, size: 13))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(allConnections.prefix(8)) { connection in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Constants.Colors.accentWarm.opacity(0.4))
                            .frame(width: 6, height: 6)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(connection.theme)
                                .font(.custom(Constants.Typography.journalFont, size: 13))
                                .foregroundColor(Constants.Colors.inkPrimary)

                            Text("→ \(connection.toEntryDate)")
                                .font(.custom(Constants.Typography.journalFont, size: 11))
                                .foregroundColor(Constants.Colors.accentWarm)
                        }
                    }
                }
            }
        }
    }
}
