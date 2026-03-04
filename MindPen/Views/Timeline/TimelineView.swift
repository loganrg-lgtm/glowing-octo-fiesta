import SwiftUI
import SwiftData

struct TimelineView: View {
    let entries: [JournalEntry]
    let streakCount: Int
    let onSelectDate: (Date) -> Void
    let onShowInsights: () -> Void

    @State private var searchText = ""
    @State private var isSearching = false

    var filteredEntries: [JournalEntry] {
        if searchText.isEmpty {
            return entries
        }
        return entries.filter { entry in
            entry.transcribedText.localizedCaseInsensitiveContains(searchText) ||
            entry.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    // Group entries by month
    var entriesByMonth: [(String, [JournalEntry])] {
        let grouped = Dictionary(grouping: filteredEntries) { entry -> String in
            let formatter = DateFormatter()
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: entry.createdAt)
        }
        return grouped
            .sorted { $0.key > $1.key }
            .map { ($0.key, $0.value.sorted { $0.createdAt > $1.createdAt }) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Colors.paperBackground.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    headerView

                    // Search
                    SearchBarView(searchText: $searchText, onCancel: { isSearching = false })
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)

                    // Mood trend strip
                    if searchText.isEmpty {
                        MoodTrendStrip(entries: Array(entries.prefix(30)))
                            .padding(.horizontal, 20)
                            .padding(.bottom, 16)
                    }

                    // Entries grid
                    if filteredEntries.isEmpty {
                        emptyStateView
                    } else {
                        entriesScrollView
                    }
                }
            }
        }
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Journal")
                    .font(.custom(Constants.Typography.journalFont, size: 26))
                    .foregroundColor(Constants.Colors.inkPrimary)

                if streakCount > 0 {
                    Text("\(streakCount) day\(streakCount == 1 ? "" : "s") in a row")
                        .font(.custom(Constants.Typography.journalFont, size: 13))
                        .foregroundColor(Constants.Colors.inkSecondary)
                }
            }

            Spacer()

            // Insights button
            Button {
                onShowInsights()
            } label: {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 20, weight: .light))
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .frame(width: 44, height: 44)
            }

            // New entry button (today)
            Button {
                onSelectDate(Date())
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 20, weight: .light))
                    .foregroundColor(Constants.Colors.accentWarm)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    private var entriesScrollView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24, pinnedViews: .sectionHeaders) {
                ForEach(entriesByMonth, id: \.0) { month, monthEntries in
                    Section {
                        LazyVGrid(
                            columns: [
                                GridItem(.adaptive(minimum: Constants.Layout.thumbnailSize.width + 16), spacing: 16)
                            ],
                            spacing: 16
                        ) {
                            ForEach(monthEntries) { entry in
                                EntryThumbnail(entry: entry) {
                                    onSelectDate(entry.createdAt)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    } header: {
                        Text(month)
                            .font(.custom(Constants.Typography.journalFont, size: 14))
                            .foregroundColor(Constants.Colors.inkSecondary)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Constants.Colors.paperBackground)
                    }
                }
            }
            .padding(.bottom, 40)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "book.pages")
                .font(.system(size: 48, weight: .ultraLight))
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.5))

            if searchText.isEmpty {
                Text("No entries yet")
                    .font(.custom(Constants.Typography.journalFont, size: 18))
                    .foregroundColor(Constants.Colors.inkSecondary)
                Text("Start writing to see your journal here")
                    .font(.custom(Constants.Typography.journalFont, size: 14))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.7))
            } else {
                Text("No results for \"\(searchText)\"")
                    .font(.custom(Constants.Typography.journalFont, size: 18))
                    .foregroundColor(Constants.Colors.inkSecondary)
            }
            Spacer()
        }
    }
}

// MARK: - Mood Trend Strip
struct MoodTrendStrip: View {
    let entries: [JournalEntry]

    var moodData: [(Date, Float)] {
        entries
            .compactMap { entry -> (Date, Float)? in
                guard let mood = entry.moodScore else { return nil }
                return (entry.createdAt, mood)
            }
            .sorted { $0.0 < $1.0 }
    }

    var body: some View {
        if moodData.isEmpty { return AnyView(EmptyView()) }

        return AnyView(
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Constants.Colors.paperDark)
                        .frame(height: 6)

                    // Mood gradient line
                    if moodData.count > 1 {
                        moodPath(in: geometry.size)
                    }
                }
            }
            .frame(height: 6)
            .overlay(alignment: .topLeading) {
                Text("30-day mood")
                    .font(.custom(Constants.Typography.journalFont, size: 10))
                    .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
                    .offset(y: -14)
            }
            .padding(.top, 14)
        )
    }

    private func moodPath(in size: CGSize) -> some View {
        let points = moodData.enumerated().map { index, data -> CGPoint in
            let x = size.width * CGFloat(index) / CGFloat(moodData.count - 1)
            let y = size.height * (1 - CGFloat(data.1))
            return CGPoint(x: x, y: y)
        }

        return Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }
        .stroke(
            LinearGradient(
                colors: moodData.map { Float($0.1).moodColor },
                startPoint: .leading,
                endPoint: .trailing
            ),
            lineWidth: 3
        )
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }
}
