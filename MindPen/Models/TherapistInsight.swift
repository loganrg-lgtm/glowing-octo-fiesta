import Foundation
import SwiftData

enum InsightType: String, Codable {
    case weekly = "weekly"
    case onDemand = "onDemand"

    var displayName: String {
        switch self {
        case .weekly: return "Weekly Reflection"
        case .onDemand: return "Session"
        }
    }
}

enum MoodTrend: String, Codable {
    case improving = "improving"
    case declining = "declining"
    case stable = "stable"
    case cycling = "cycling"

    var displayName: String {
        switch self {
        case .improving: return "Improving"
        case .declining: return "Declining"
        case .stable: return "Stable"
        case .cycling: return "Cycling"
        }
    }

    var symbol: String {
        switch self {
        case .improving: return "arrow.up.right"
        case .declining: return "arrow.down.right"
        case .stable: return "arrow.right"
        case .cycling: return "arrow.triangle.2.circlepath"
        }
    }
}

struct EntryConnection: Codable, Identifiable {
    let id: UUID
    let toEntryDate: String
    let theme: String
    var toEntryId: UUID?

    init(id: UUID = UUID(), toEntryDate: String, theme: String, toEntryId: UUID? = nil) {
        self.id = id
        self.toEntryDate = toEntryDate
        self.theme = theme
        self.toEntryId = toEntryId
    }
}

@Model
final class TherapistInsight {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var type: InsightType
    var relatedEntryIdsData: Data  // Encoded [UUID]
    var feedback: String
    var moodScore: Float
    var moodTrend: MoodTrend
    var distortionsData: Data      // Encoded [DetectedDistortion]
    var connectionsData: Data      // Encoded [EntryConnection]
    var challengeQuestion: String

    @Relationship(deleteRule: .cascade)
    var actionItems: [ActionItem]

    // Computed properties for decoded data
    var relatedEntryIds: [UUID] {
        get { (try? JSONDecoder().decode([UUID].self, from: relatedEntryIdsData)) ?? [] }
        set { relatedEntryIdsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var distortionsDetected: [DetectedDistortion] {
        get { (try? JSONDecoder().decode([DetectedDistortion].self, from: distortionsData)) ?? [] }
        set { distortionsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var connections: [EntryConnection] {
        get { (try? JSONDecoder().decode([EntryConnection].self, from: connectionsData)) ?? [] }
        set { connectionsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        type: InsightType,
        relatedEntryIds: [UUID] = [],
        feedback: String,
        moodScore: Float,
        moodTrend: MoodTrend,
        distortionsDetected: [DetectedDistortion] = [],
        connections: [EntryConnection] = [],
        challengeQuestion: String,
        actionItems: [ActionItem] = []
    ) {
        self.id = id
        self.createdAt = createdAt
        self.type = type
        self.relatedEntryIdsData = (try? JSONEncoder().encode(relatedEntryIds)) ?? Data()
        self.feedback = feedback
        self.moodScore = moodScore
        self.moodTrend = moodTrend
        self.distortionsData = (try? JSONEncoder().encode(distortionsDetected)) ?? Data()
        self.connectionsData = (try? JSONEncoder().encode(connections)) ?? Data()
        self.challengeQuestion = challengeQuestion
        self.actionItems = actionItems
    }
}
