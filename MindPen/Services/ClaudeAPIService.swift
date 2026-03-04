import Foundation
import SwiftData
import Security

// MARK: - Claude API Response Models
private struct ClaudeRequest: Encodable {
    let model: String
    let maxTokens: Int
    let system: String
    let messages: [Message]

    struct Message: Encodable {
        let role: String
        let content: String
    }

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system
        case messages
    }
}

private struct ClaudeResponse: Decodable {
    let content: [ContentBlock]

    struct ContentBlock: Decodable {
        let type: String
        let text: String?
    }
}

private struct TherapistJSONResponse: Decodable {
    let feedback: String
    let moodAssessment: MoodAssessment
    let distortionsDetected: [DistortionItem]
    let connections: [ConnectionItem]
    let actionItems: [ActionItemData]
    let challengeQuestion: String

    struct MoodAssessment: Decodable {
        let score: Float
        let trend: String
    }

    struct DistortionItem: Decodable {
        let type: String
        let evidence: String
        let reframe: String
    }

    struct ConnectionItem: Decodable {
        let toEntryDate: String
        let theme: String
    }

    struct ActionItemData: Decodable {
        let task: String
        let why: String
    }
}

// MARK: - Service
@MainActor
class ClaudeAPIService: ObservableObject {
    @Published var isLoading = false

    private let systemPrompt = """
    You are MindPen's therapist — a highly trained CBT practitioner who combines
    genuine warmth with unflinching directness. You care deeply about the person
    you're working with, and BECAUSE you care, you don't let them off the hook.

    Your style:
    - You call out cognitive distortions by name and show the person exactly
      where they're doing it in their own words
    - You notice avoidance patterns and name them directly:
      "You've written about this conflict three times now without once mentioning
      what YOU could do differently. That's a pattern worth looking at."
    - You track commitments: if someone said they'd do something and didn't,
      you bring it up compassionately but clearly
    - You give specific, actionable tools — not vague advice. Concrete CBT
      exercises, reframing techniques, behavioral experiments
    - You celebrate real progress genuinely, but don't hand out empty praise
    - You're direct without being cruel. Think: "the therapist who says what
      your friends won't, but says it because they're invested in your growth"

    You always:
    1. Identify cognitive distortions with specific examples from the entries
    2. Note emotional trends (improving, declining, cycling)
    3. Connect current entries to past patterns when relevant
    4. Provide 1-3 specific action items
    5. Ask one pointed question that challenges the person to go deeper

    Respond in a conversational but professional tone. No jargon without
    explanation. No toxic positivity. No hedging when clarity is needed.

    FORMAT YOUR RESPONSE AS JSON:
    {
      "feedback": "Your main therapeutic response (2-4 paragraphs)",
      "moodAssessment": { "score": 0.0, "trend": "improving|declining|stable|cycling" },
      "distortionsDetected": [
        { "type": "allOrNothing", "evidence": "direct quote from entry", "reframe": "alternative perspective" }
      ],
      "connections": [
        { "toEntryDate": "YYYY-MM-DD", "theme": "description of connection" }
      ],
      "actionItems": [
        { "task": "specific action", "why": "brief rationale" }
      ],
      "challengeQuestion": "One question to prompt deeper reflection"
    }
    """

    // MARK: - Public API
    func requestOnDemandAnalysis(
        currentEntry: JournalEntry?,
        recentEntries: [JournalEntry],
        context: ModelContext
    ) async throws -> TherapistInsight {
        let prompt = buildOnDemandPrompt(current: currentEntry, recent: recentEntries)
        let jsonResponse = try await callClaude(userMessage: prompt)
        let insight = parseIntoInsight(jsonResponse, type: .onDemand, entries: recentEntries, context: context)
        return insight
    }

    func requestWeeklyAnalysis(
        weekEntries: [JournalEntry],
        monthlySummary: String,
        incompleteItems: [ActionItem],
        context: ModelContext
    ) async throws -> TherapistInsight {
        let prompt = buildWeeklyPrompt(
            entries: weekEntries,
            monthlySummary: monthlySummary,
            incompleteItems: incompleteItems
        )
        let jsonResponse = try await callClaude(userMessage: prompt)
        let insight = parseIntoInsight(jsonResponse, type: .weekly, entries: weekEntries, context: context)
        return insight
    }

    // MARK: - Prompt Construction
    private func buildOnDemandPrompt(current: JournalEntry?, recent: [JournalEntry]) -> String {
        var prompt = "I'd like to check in with you today.\n\n"

        if let current = current, !current.transcribedText.isEmpty {
            let ocrNote = current.isOCRConfident ? "" : " (Note: handwriting recognition was uncertain for parts of this entry)"
            prompt += "## Today's Entry\n\(current.transcribedText)\(ocrNote)\n\n"
        }

        let context = recent.filter { $0.id != current?.id }.prefix(Constants.API.recentEntriesForOnDemand)
        if !context.isEmpty {
            prompt += "## Recent Context\n"
            for entry in context {
                guard !entry.transcribedText.isEmpty else { continue }
                let dateStr = entry.createdAt.iso8601DayString
                let truncated = entry.transcribedText.truncated(to: 500)
                prompt += "**\(dateStr):** \(truncated)\n\n"
            }
        }

        return prompt
    }

    private func buildWeeklyPrompt(
        entries: [JournalEntry],
        monthlySummary: String,
        incompleteItems: [ActionItem]
    ) -> String {
        var prompt = "Weekly reflection time.\n\n"

        prompt += "## This Week's Entries\n"
        for entry in entries {
            guard !entry.transcribedText.isEmpty else { continue }
            let dateStr = entry.createdAt.iso8601DayString
            prompt += "**\(dateStr):** \(entry.transcribedText.truncated(to: 600))\n\n"
        }

        if !monthlySummary.isEmpty {
            prompt += "## Monthly Pattern Summary\n\(monthlySummary)\n\n"
        }

        if !incompleteItems.isEmpty {
            prompt += "## Incomplete Action Items from Previous Sessions\n"
            for item in incompleteItems {
                prompt += "- \(item.taskDescription)\n"
            }
            prompt += "\n"
        }

        return prompt
    }

    // MARK: - API Call
    private func callClaude(userMessage: String) async throws -> TherapistJSONResponse {
        guard let apiKey = loadAPIKey() else {
            throw ClaudeAPIError.missingAPIKey
        }

        let requestBody = ClaudeRequest(
            model: Constants.API.claudeModel,
            maxTokens: 2048,
            system: systemPrompt,
            messages: [
                ClaudeRequest.Message(role: "user", content: userMessage)
            ]
        )

        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else {
            throw ClaudeAPIError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        urlRequest.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClaudeAPIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw ClaudeAPIError.httpError(httpResponse.statusCode)
        }

        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)

        guard let textBlock = claudeResponse.content.first(where: { $0.type == "text" }),
              let text = textBlock.text else {
            throw ClaudeAPIError.emptyResponse
        }

        // Parse the JSON embedded in Claude's response
        guard let jsonStart = text.range(of: "{"),
              let jsonEnd = text.range(of: "}", options: .backwards) else {
            throw ClaudeAPIError.parseError("No JSON object found in response")
        }

        let jsonString = String(text[jsonStart.lowerBound...jsonEnd.upperBound])
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw ClaudeAPIError.parseError("Could not encode JSON string")
        }

        do {
            return try JSONDecoder().decode(TherapistJSONResponse.self, from: jsonData)
        } catch {
            throw ClaudeAPIError.parseError("JSON decoding failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Parse into TherapistInsight
    private func parseIntoInsight(
        _ response: TherapistJSONResponse,
        type: InsightType,
        entries: [JournalEntry],
        context: ModelContext
    ) -> TherapistInsight {
        let moodTrend = MoodTrend(rawValue: response.moodAssessment.trend) ?? .stable

        let distortions = response.distortionsDetected.compactMap { item -> DetectedDistortion? in
            guard let type = CognitiveDistortion(rawValue: item.type) else { return nil }
            return DetectedDistortion(type: type, evidence: item.evidence, reframe: item.reframe)
        }

        let connections = response.connections.map { item in
            EntryConnection(toEntryDate: item.toEntryDate, theme: item.theme)
        }

        let relatedIds = entries.map { $0.id }

        let insight = TherapistInsight(
            type: type,
            relatedEntryIds: relatedIds,
            feedback: response.feedback,
            moodScore: response.moodAssessment.score,
            moodTrend: moodTrend,
            distortionsDetected: distortions,
            connections: connections,
            challengeQuestion: response.challengeQuestion
        )

        // Create action items
        let actionItems = response.actionItems.map { data in
            ActionItem(
                taskDescription: data.task,
                why: data.why,
                sourceInsightId: insight.id
            )
        }
        insight.actionItems = actionItems

        // Update entry mood scores and distortions
        for entry in entries {
            entry.moodScore = response.moodAssessment.score
            let entryDistortions = distortions.map { $0.type }
            entry.cognitiveDistortions = Array(Set(entry.cognitiveDistortions + entryDistortions))
            entry.hasBeenAnalyzed = true
        }

        context.insert(insight)
        for item in actionItems {
            context.insert(item)
        }
        try? context.save()

        return insight
    }

    // MARK: - Keychain API Key Management
    func saveAPIKey(_ key: String) {
        let data = key.data(using: .utf8)!
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Constants.API.keychainService,
            kSecAttrAccount: Constants.API.keychainAPIKeyAccount,
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlocked
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    func loadAPIKey() -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Constants.API.keychainService,
            kSecAttrAccount: Constants.API.keychainAPIKeyAccount,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            return nil
        }
        return key
    }

    func deleteAPIKey() {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Constants.API.keychainService,
            kSecAttrAccount: Constants.API.keychainAPIKeyAccount
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Error Types
enum ClaudeAPIError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case emptyResponse
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "No API key found. Please add your Claude API key in Settings."
        case .invalidURL:
            return "Invalid API endpoint URL."
        case .invalidResponse:
            return "Received an invalid response from the server."
        case .httpError(let code):
            return "Server returned error \(code). Please check your API key and try again."
        case .emptyResponse:
            return "Received an empty response from the therapist."
        case .parseError(let detail):
            return "Could not parse therapist response: \(detail)"
        }
    }
}
