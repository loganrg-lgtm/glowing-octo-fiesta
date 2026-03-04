import Foundation
import SwiftData

@Model
final class JournalEntry {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var drawingData: Data
    var transcribedText: String
    var ocrConfidence: Float
    var tagsData: Data             // Encoded [String]
    var moodScore: Float?
    var distortionsData: Data      // Encoded [CognitiveDistortion]
    var hasBeenAnalyzed: Bool
    var lastModifiedAt: Date

    // Computed properties for decoded data
    var tags: [String] {
        get { (try? JSONDecoder().decode([String].self, from: tagsData)) ?? [] }
        set { tagsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var cognitiveDistortions: [CognitiveDistortion] {
        get { (try? JSONDecoder().decode([CognitiveDistortion].self, from: distortionsData)) ?? [] }
        set { distortionsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var dayKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: createdAt)
    }

    var isOCRConfident: Bool {
        ocrConfidence >= Constants.OCR.confidenceThreshold
    }

    var isEmpty: Bool {
        drawingData.isEmpty && transcribedText.isEmpty
    }

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        drawingData: Data = Data(),
        transcribedText: String = "",
        ocrConfidence: Float = 1.0,
        tags: [String] = [],
        moodScore: Float? = nil,
        cognitiveDistortions: [CognitiveDistortion] = [],
        hasBeenAnalyzed: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.drawingData = drawingData
        self.transcribedText = transcribedText
        self.ocrConfidence = ocrConfidence
        self.tagsData = (try? JSONEncoder().encode(tags)) ?? Data()
        self.moodScore = moodScore
        self.distortionsData = (try? JSONEncoder().encode(cognitiveDistortions)) ?? Data()
        self.hasBeenAnalyzed = hasBeenAnalyzed
        self.lastModifiedAt = createdAt
    }

    func updateDrawing(_ data: Data) {
        drawingData = data
        lastModifiedAt = Date()
    }

    func updateTranscription(_ text: String, confidence: Float) {
        transcribedText = text
        ocrConfidence = confidence
        lastModifiedAt = Date()
    }
}

// MARK: - Date helpers
extension JournalEntry {
    static func entryFor(date: Date, entries: [JournalEntry]) -> JournalEntry? {
        let calendar = Calendar.current
        return entries.first { entry in
            calendar.isDate(entry.createdAt, inSameDayAs: date)
        }
    }

    static func entriesForWeek(ending date: Date, entries: [JournalEntry]) -> [JournalEntry] {
        let calendar = Calendar.current
        guard let weekStart = calendar.date(byAdding: .day, value: -6, to: date) else { return [] }
        return entries.filter { entry in
            entry.createdAt >= weekStart && entry.createdAt <= date
        }.sorted { $0.createdAt < $1.createdAt }
    }
}
