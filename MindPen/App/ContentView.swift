import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]

    @State private var selectedDate: Date = Date()
    @State private var showTimeline = false
    @State private var showTherapist = false
    @State private var showInsights = false
    @State private var pendingInsight: TherapistInsight?

    var currentEntry: JournalEntry? {
        JournalEntry.entryFor(date: selectedDate, entries: entries)
    }

    var streakCount: Int {
        var streak = 0
        var checkDate = Calendar.current.startOfDay(for: Date())
        let calendar = Calendar.current

        while true {
            let hasEntry = entries.contains { calendar.isDate($0.createdAt, inSameDayAs: checkDate) }
            if hasEntry {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate) ?? checkDate
            } else {
                break
            }
        }
        return streak
    }

    var body: some View {
        ZStack {
            Constants.Colors.paperBackground.ignoresSafeArea()

            if showTimeline {
                TimelineView(
                    entries: entries,
                    streakCount: streakCount,
                    onSelectDate: { date in
                        selectedDate = date
                        showTimeline = false
                    },
                    onShowInsights: {
                        showInsights = true
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                journalCanvasView
                    .transition(.opacity)
            }
        }
        .sheet(isPresented: $showTherapist) {
            TherapistView(
                entry: currentEntry,
                recentEntries: Array(entries.prefix(5)),
                onInsightGenerated: { insight in
                    pendingInsight = insight
                }
            )
        }
        .sheet(isPresented: $showInsights) {
            InsightsDashboard(entries: entries)
        }
        .animation(.easeInOut(duration: 0.3), value: showTimeline)
    }

    private var journalCanvasView: some View {
        ZStack(alignment: .top) {
            // Canvas area
            JournalCanvasContainer(
                selectedDate: $selectedDate,
                entry: currentEntry,
                entries: entries,
                onSwipeUp: { withAnimation { showTimeline = true } }
            )

            // Date header
            dateHeader
        }
    }

    private var dateHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(selectedDate.journalHeaderFormat)
                    .font(.custom(Constants.Typography.journalFont, size: 18))
                    .foregroundColor(Constants.Colors.inkPrimary)

                if streakCount > 1 {
                    Text("\(streakCount) day streak")
                        .font(.custom(Constants.Typography.journalFont, size: 12))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }
            }

            Spacer()

            // Timeline / Archive button
            Button {
                withAnimation { showTimeline.toggle() }
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: 20, weight: .light))
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, Constants.Layout.canvasPadding)
        .padding(.top, 8)
        .background(
            LinearGradient(
                colors: [Constants.Colors.paperBackground, Constants.Colors.paperBackground.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

// MARK: - Canvas Container with Swipe Navigation
struct JournalCanvasContainer: View {
    @Binding var selectedDate: Date
    let entry: JournalEntry?
    let entries: [JournalEntry]
    let onSwipeUp: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                PaperTextureView()

                CanvasView(
                    entry: entry,
                    date: selectedDate,
                    onAskTherapist: {}  // Injected from parent in real flow
                )
                .padding(.top, 60)
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = value.translation.height
                    }
                    .onEnded { value in
                        dragOffset = 0
                        let threshold: CGFloat = -80
                        if value.translation.height < threshold {
                            onSwipeUp()
                        } else if value.translation.width > 100 {
                            // Swipe right → previous day
                            selectedDate = Calendar.current.date(
                                byAdding: .day, value: -1, to: selectedDate
                            ) ?? selectedDate
                        } else if value.translation.width < -100 {
                            // Swipe left → next day (only if not future)
                            let nextDay = Calendar.current.date(
                                byAdding: .day, value: 1, to: selectedDate
                            ) ?? selectedDate
                            if nextDay <= Date() {
                                selectedDate = nextDay
                            }
                        }
                    }
            )
        }
    }
}
