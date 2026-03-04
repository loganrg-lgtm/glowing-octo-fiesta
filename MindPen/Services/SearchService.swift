import Foundation
import SwiftData

class SearchService {
    // MARK: - Full-text search across journal entries
    static func search(query: String, in entries: [JournalEntry]) -> [SearchResult] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        let terms = query
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }

        var results: [SearchResult] = []

        for entry in entries {
            let text = entry.transcribedText.lowercased()
            let tagText = entry.tags.joined(separator: " ").lowercased()

            var matchCount = 0
            var snippets: [String] = []

            for term in terms {
                if text.contains(term) {
                    matchCount += 1
                    if let snippet = extractSnippet(around: term, in: entry.transcribedText) {
                        snippets.append(snippet)
                    }
                }
                if tagText.contains(term) {
                    matchCount += 1
                }
            }

            if matchCount > 0 {
                let relevance = Float(matchCount) / Float(terms.count)
                results.append(SearchResult(
                    entry: entry,
                    relevance: relevance,
                    snippet: snippets.first ?? entry.transcribedText.truncated(to: 120)
                ))
            }
        }

        // Sort by relevance (descending), then by date (most recent first)
        return results.sorted {
            if $0.relevance != $1.relevance {
                return $0.relevance > $1.relevance
            }
            return $0.entry.createdAt > $1.entry.createdAt
        }
    }

    // MARK: - Tag-based filtering
    static func filterByTag(_ tag: String, in entries: [JournalEntry]) -> [JournalEntry] {
        entries.filter { $0.tags.contains(tag) }
    }

    // MARK: - Mood-based filtering
    static func filterByMoodRange(
        min: Float,
        max: Float,
        in entries: [JournalEntry]
    ) -> [JournalEntry] {
        entries.filter { entry in
            guard let mood = entry.moodScore else { return false }
            return mood >= min && mood <= max
        }
    }

    // MARK: - Date range filtering
    static func filterByDateRange(
        from start: Date,
        to end: Date,
        in entries: [JournalEntry]
    ) -> [JournalEntry] {
        entries.filter { $0.createdAt >= start && $0.createdAt <= end }
    }

    // MARK: - Auto-tag extraction
    static func extractTags(from text: String) -> [String] {
        // Simple keyword extraction for common journal themes
        let themeKeywords: [String: [String]] = [
            "work": ["work", "job", "meeting", "boss", "colleague", "project", "deadline", "office"],
            "relationships": ["friend", "family", "partner", "relationship", "love", "conflict", "argument"],
            "health": ["sleep", "tired", "energy", "exercise", "sick", "anxious", "anxiety", "depression"],
            "growth": ["goal", "learn", "improve", "change", "progress", "better", "practice"],
            "gratitude": ["grateful", "thankful", "appreciate", "lucky", "blessed"],
            "stress": ["stress", "overwhelm", "pressure", "worry", "scared", "afraid", "fear"]
        ]

        let lowerText = text.lowercased()
        var tags: [String] = []

        for (tag, keywords) in themeKeywords {
            if keywords.contains(where: { lowerText.contains($0) }) {
                tags.append(tag)
            }
        }

        return tags
    }

    // MARK: - Snippet extraction
    private static func extractSnippet(around term: String, in text: String, radius: Int = 60) -> String? {
        guard let range = text.range(of: term, options: .caseInsensitive) else { return nil }

        let startIndex = text.index(range.lowerBound, offsetBy: -radius, limitedBy: text.startIndex) ?? text.startIndex
        let endIndex = text.index(range.upperBound, offsetBy: radius, limitedBy: text.endIndex) ?? text.endIndex

        var snippet = String(text[startIndex..<endIndex])
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if startIndex > text.startIndex { snippet = "..." + snippet }
        if endIndex < text.endIndex { snippet = snippet + "..." }

        return snippet
    }
}

// MARK: - Search Result Model
struct SearchResult: Identifiable {
    let id = UUID()
    let entry: JournalEntry
    let relevance: Float
    let snippet: String
}
