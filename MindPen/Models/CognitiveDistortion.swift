import Foundation

enum CognitiveDistortion: String, Codable, CaseIterable {
    case allOrNothing = "allOrNothing"
    case catastrophizing = "catastrophizing"
    case mindReading = "mindReading"
    case shouldStatements = "shouldStatements"
    case emotionalReasoning = "emotionalReasoning"
    case overgeneralization = "overgeneralization"
    case discountingPositives = "discountingPositives"
    case labeling = "labeling"
    case personalization = "personalization"
    case fortuneTelling = "fortuneTelling"

    var displayName: String {
        switch self {
        case .allOrNothing: return "All-or-Nothing Thinking"
        case .catastrophizing: return "Catastrophizing"
        case .mindReading: return "Mind Reading"
        case .shouldStatements: return "Should Statements"
        case .emotionalReasoning: return "Emotional Reasoning"
        case .overgeneralization: return "Overgeneralization"
        case .discountingPositives: return "Discounting Positives"
        case .labeling: return "Labeling"
        case .personalization: return "Personalization"
        case .fortuneTelling: return "Fortune Telling"
        }
    }

    var description: String {
        switch self {
        case .allOrNothing:
            return "Viewing situations in black and white, with no middle ground."
        case .catastrophizing:
            return "Expecting the worst possible outcome in any situation."
        case .mindReading:
            return "Assuming you know what others are thinking, usually negatively."
        case .shouldStatements:
            return "Placing rigid rules on yourself or others using 'should,' 'must,' or 'ought.'"
        case .emotionalReasoning:
            return "Believing something is true because it feels true."
        case .overgeneralization:
            return "Drawing broad conclusions from a single event."
        case .discountingPositives:
            return "Dismissing positive experiences as if they don't count."
        case .labeling:
            return "Attaching a global negative label to yourself or others."
        case .personalization:
            return "Taking excessive personal responsibility for external events."
        case .fortuneTelling:
            return "Predicting negative outcomes as if they are certain facts."
        }
    }

    var accentColor: String {
        switch self {
        case .allOrNothing: return "#E57373"
        case .catastrophizing: return "#FF7043"
        case .mindReading: return "#AB47BC"
        case .shouldStatements: return "#5C6BC0"
        case .emotionalReasoning: return "#42A5F5"
        case .overgeneralization: return "#26A69A"
        case .discountingPositives: return "#66BB6A"
        case .labeling: return "#D4E157"
        case .personalization: return "#FFA726"
        case .fortuneTelling: return "#8D6E63"
        }
    }
}

struct DetectedDistortion: Codable, Identifiable {
    let id: UUID
    let type: CognitiveDistortion
    let evidence: String
    let reframe: String

    init(id: UUID = UUID(), type: CognitiveDistortion, evidence: String, reframe: String) {
        self.id = id
        self.type = type
        self.evidence = evidence
        self.reframe = reframe
    }
}
