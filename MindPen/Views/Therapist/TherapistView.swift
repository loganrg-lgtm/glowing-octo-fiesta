import SwiftUI
import SwiftData

struct TherapistView: View {
    let entry: JournalEntry?
    let recentEntries: [JournalEntry]
    let onInsightGenerated: (TherapistInsight) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var apiService = ClaudeAPIService()
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var generatedInsight: TherapistInsight?

    @Query(sort: \TherapistInsight.createdAt, order: .reverse)
    private var allInsights: [TherapistInsight]

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Colors.paperBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        therapistHeader

                        if let error = errorMessage {
                            errorView(error)
                        }

                        // Current session response
                        if let insight = generatedInsight {
                            currentInsightView(insight)
                        } else if !isLoading {
                            promptView
                        }

                        if isLoading {
                            loadingView
                        }

                        // Past insights
                        if !allInsights.isEmpty {
                            pastInsightsSection
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                        .font(.custom(Constants.Typography.journalFont, size: 16))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if generatedInsight == nil && !isLoading {
                        Button {
                            Task { await requestAnalysis() }
                        } label: {
                            Label("Ask", systemImage: "brain.head.profile")
                                .font(.custom(Constants.Typography.journalFont, size: 16))
                                .foregroundColor(Constants.Colors.accentWarm)
                        }
                    }
                }
            }
        }
    }

    private var therapistHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Your Therapist")
                .font(.custom(Constants.Typography.journalFont, size: 26))
                .foregroundColor(Constants.Colors.inkPrimary)

            Text("Honest reflection, genuine care.")
                .font(.custom(Constants.Typography.uiFont, size: 14))
                .foregroundColor(Constants.Colors.inkSecondary)
                .italic()

            Divider()
                .padding(.top, 4)
        }
    }

    private var promptView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if entry?.transcribedText.isEmpty ?? true {
                VStack(spacing: 12) {
                    Image(systemName: "pencil.and.ellipsis.rectangle")
                        .font(.system(size: 40, weight: .ultraLight))
                        .foregroundColor(Constants.Colors.inkSecondary.opacity(0.5))

                    Text("Write in your journal first")
                        .font(.custom(Constants.Typography.journalFont, size: 16))
                        .foregroundColor(Constants.Colors.inkSecondary)

                    Text("Your therapist reads your handwritten entries to provide personalized feedback.")
                        .font(.custom(Constants.Typography.journalFont, size: 13))
                        .foregroundColor(Constants.Colors.inkSecondary.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Ready to reflect?")
                        .font(.custom(Constants.Typography.journalFont, size: 18))
                        .foregroundColor(Constants.Colors.inkPrimary)

                    Text("Your therapist will analyze today's entry and the past \(min(recentEntries.count, Constants.API.recentEntriesForOnDemand)) entries to provide personalized CBT feedback.")
                        .font(.custom(Constants.Typography.journalFont, size: 14))
                        .foregroundColor(Constants.Colors.inkSecondary)
                        .lineSpacing(3)

                    Button {
                        Task { await requestAnalysis() }
                    } label: {
                        HStack {
                            Image(systemName: "brain.head.profile")
                            Text("Ask My Therapist")
                        }
                        .font(.custom(Constants.Typography.journalFont, size: 16))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Constants.Colors.accentWarm)
                        )
                    }
                    .padding(.top, 8)
                }
            }
        }
    }

    private func currentInsightView(_ insight: TherapistInsight) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            // Letter-style response header
            HStack {
                Text("From your therapist")
                    .font(.custom(Constants.Typography.uiFont, size: 13))
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .italic()

                Spacer()

                Text(Date().timeString)
                    .font(.custom(Constants.Typography.journalFont, size: 12))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
            }

            // Mood summary
            MoodBadge(score: insight.moodScore, trend: insight.moodTrend)

            Divider()

            // Main feedback — letter style
            Text(insight.feedback)
                .font(.custom(Constants.Typography.journalFont, size: 16))
                .foregroundColor(Constants.Colors.inkPrimary)
                .lineSpacing(6)

            // Detected distortions
            if !insight.distortionsDetected.isEmpty {
                distortionsSection(insight.distortionsDetected)
            }

            // Challenge question
            if !insight.challengeQuestion.isEmpty {
                challengeQuestionView(insight.challengeQuestion)
            }

            // Action items
            if !insight.actionItems.isEmpty {
                Divider()
                ActionItemList(actionItems: insight.actionItems) { item in
                    if item.isCompleted { item.markIncomplete() } else { item.markCompleted() }
                    try? modelContext.save()
                }
            }

            // Connections to past entries
            if !insight.connections.isEmpty {
                connectionsSection(insight.connections)
            }
        }
        .padding(20)
        .paperCard()
    }

    private func distortionsSection(_ distortions: [DetectedDistortion]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Patterns I noticed")
                .font(.custom(Constants.Typography.journalFont, size: 13))
                .foregroundColor(Constants.Colors.inkSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            ForEach(distortions) { distortion in
                DistortionDetailRow(distortion: distortion)
            }
        }
    }

    private func challengeQuestionView(_ question: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(Constants.Colors.accentWarm)
                .frame(width: 2)
                .cornerRadius(1)

            VStack(alignment: .leading, spacing: 4) {
                Text("To sit with")
                    .font(.custom(Constants.Typography.journalFont, size: 11))
                    .foregroundColor(Constants.Colors.accentWarm)
                    .textCase(.uppercase)
                    .kerning(0.5)

                Text(question)
                    .font(.custom(Constants.Typography.uiFont, size: 15))
                    .foregroundColor(Constants.Colors.inkPrimary)
                    .italic()
                    .lineSpacing(4)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Constants.Colors.accentWarm.opacity(0.06))
        )
    }

    private func connectionsSection(_ connections: [EntryConnection]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Connected to")
                .font(.custom(Constants.Typography.journalFont, size: 13))
                .foregroundColor(Constants.Colors.inkSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            ForEach(connections) { connection in
                HStack(spacing: 10) {
                    Image(systemName: "link")
                        .font(.system(size: 12, weight: .light))
                        .foregroundColor(Constants.Colors.accentWarm)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(connection.toEntryDate)
                            .font(.custom(Constants.Typography.journalFont, size: 13))
                            .foregroundColor(Constants.Colors.accentWarm)

                        Text(connection.theme)
                            .font(.custom(Constants.Typography.journalFont, size: 13))
                            .foregroundColor(Constants.Colors.inkSecondary)
                    }
                }
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(Constants.Colors.accentWarm)

            VStack(spacing: 4) {
                Text("Your therapist is reading...")
                    .font(.custom(Constants.Typography.journalFont, size: 15))
                    .foregroundColor(Constants.Colors.inkPrimary)

                Text("Analyzing patterns and preparing feedback")
                    .font(.custom(Constants.Typography.journalFont, size: 12))
                    .foregroundColor(Constants.Colors.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func errorView(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundColor(.orange)

            Text(message)
                .font(.custom(Constants.Typography.journalFont, size: 14))
                .foregroundColor(Constants.Colors.inkPrimary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.orange.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
    }

    private var pastInsightsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Past Sessions")
                .font(.custom(Constants.Typography.journalFont, size: 18))
                .foregroundColor(Constants.Colors.inkPrimary)

            ForEach(allInsights.prefix(5)) { insight in
                InsightCardView(insight: insight)
            }
        }
    }

    private func requestAnalysis() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil

        do {
            let entriesToAnalyze = Array(recentEntries.prefix(Constants.API.recentEntriesForOnDemand))
            let insight = try await apiService.requestOnDemandAnalysis(
                currentEntry: entry,
                recentEntries: entriesToAnalyze,
                context: modelContext
            )
            await MainActor.run {
                generatedInsight = insight
                isLoading = false
                onInsightGenerated(insight)
            }
        } catch {
            await MainActor.run {
                errorMessage = "Couldn't reach your therapist: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
}

// MARK: - Distortion Detail Row
struct DistortionDetailRow: View {
    let distortion: DetectedDistortion
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(distortion.type.displayName)
                        .font(.custom(Constants.Typography.journalFont, size: 14))
                        .foregroundColor(Color(hex: distortion.type.accentColor))

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .light))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    // Evidence quote
                    HStack(alignment: .top, spacing: 8) {
                        Text(""")
                            .font(.system(size: 24, weight: .light))
                            .foregroundColor(Color(hex: distortion.type.accentColor).opacity(0.5))
                            .offset(y: -4)

                        Text(distortion.evidence)
                            .font(.custom(Constants.Typography.uiFont, size: 13))
                            .foregroundColor(Constants.Colors.inkSecondary)
                            .italic()
                    }

                    // Reframe
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .light))
                            .foregroundColor(.green.opacity(0.8))
                            .padding(.top, 2)

                        Text(distortion.reframe)
                            .font(.custom(Constants.Typography.journalFont, size: 13))
                            .foregroundColor(Constants.Colors.inkPrimary)
                            .lineSpacing(3)
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(hex: distortion.type.accentColor).opacity(0.06))
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
