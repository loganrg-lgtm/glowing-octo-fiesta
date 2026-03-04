import Foundation
import SwiftData

@Model
final class ActionItem {
    @Attribute(.unique) var id: UUID
    var taskDescription: String
    var why: String
    var createdAt: Date
    var sourceInsightId: UUID
    var isCompleted: Bool
    var completedAt: Date?

    @Relationship(inverse: \TherapistInsight.actionItems)
    var insight: TherapistInsight?

    init(
        id: UUID = UUID(),
        taskDescription: String,
        why: String,
        createdAt: Date = Date(),
        sourceInsightId: UUID,
        isCompleted: Bool = false,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.taskDescription = taskDescription
        self.why = why
        self.createdAt = createdAt
        self.sourceInsightId = sourceInsightId
        self.isCompleted = isCompleted
        self.completedAt = completedAt
    }

    func markCompleted() {
        isCompleted = true
        completedAt = Date()
    }

    func markIncomplete() {
        isCompleted = false
        completedAt = nil
    }
}
