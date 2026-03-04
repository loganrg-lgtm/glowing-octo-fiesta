import SwiftUI

struct InsightCardView: View {
    let insight: TherapistInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Insight type + date header
            HStack {
                Label(insight.type.displayName, systemImage: insight.type == .weekly ? "calendar.badge.clock" : "brain.head.profile")
                    .font(.custom(Constants.Typography.journalFont, size: 12))
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .textCase(.uppercase)
                    .kerning(0.5)

                Spacer()

                Text(insight.createdAt.shortMonthDay)
                    .font(.custom(Constants.Typography.journalFont, size: 12))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.7))
            }

            Divider()
                .background(Constants.Colors.inkSecondary.opacity(0.2))

            // Mood assessment
            MoodBadge(score: insight.moodScore, trend: insight.moodTrend)

            // Feedback text (truncated preview)
            Text(insight.feedback)
                .font(.custom(Constants.Typography.journalFont, size: 15))
                .foregroundColor(Constants.Colors.inkPrimary)
                .lineSpacing(4)
                .lineLimit(4)

            // Distortions detected
            if !insight.distortionsDetected.isEmpty {
                DistortionTagsRow(distortions: insight.distortionsDetected)
            }

            // Challenge question
            if !insight.challengeQuestion.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 14, weight: .light))
                        .foregroundColor(Constants.Colors.accentWarm)
                        .padding(.top, 2)

                    Text(insight.challengeQuestion)
                        .font(.custom(Constants.Typography.uiFont, size: 14))
                        .foregroundColor(Constants.Colors.inkSecondary)
                        .italic()
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Constants.Colors.accentWarm.opacity(0.08))
                )
            }
        }
        .padding(20)
        .paperCard()
    }
}

struct MoodBadge: View {
    let score: Float
    let trend: MoodTrend

    var body: some View {
        HStack(spacing: 10) {
            // Mood score indicator
            ZStack {
                Circle()
                    .fill(score.moodColor.opacity(0.15))
                    .frame(width: 36, height: 36)
                Text(String(format: "%.0f%%", score * 100))
                    .font(.custom(Constants.Typography.journalFont, size: 11))
                    .foregroundColor(score.moodColor)
                    .bold()
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(score.moodLabel)
                    .font(.custom(Constants.Typography.journalFont, size: 14))
                    .foregroundColor(Constants.Colors.inkPrimary)

                HStack(spacing: 4) {
                    Image(systemName: trend.symbol)
                        .font(.system(size: 11))
                        .foregroundColor(Constants.Colors.inkSecondary)
                    Text(trend.displayName)
                        .font(.custom(Constants.Typography.journalFont, size: 12))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }
            }

            Spacer()
        }
    }
}

struct DistortionTagsRow: View {
    let distortions: [DetectedDistortion]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(distortions) { distortion in
                    Text(distortion.type.displayName)
                        .font(.custom(Constants.Typography.journalFont, size: 11))
                        .foregroundColor(Color(hex: distortion.type.accentColor))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color(hex: distortion.type.accentColor).opacity(0.12))
                        )
                        .overlay(
                            Capsule()
                                .stroke(Color(hex: distortion.type.accentColor).opacity(0.3), lineWidth: 0.5)
                        )
                }
            }
        }
    }
}
