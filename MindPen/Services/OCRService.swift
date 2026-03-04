import Foundation
import Vision
import PencilKit
import UIKit

@MainActor
class OCRService: ObservableObject {
    @Published var isProcessing = false

    private var debounceTask: Task<Void, Never>?

    func scheduleOCR(for drawing: PKDrawing, completion: @escaping (String, Float) -> Void) async {
        // Cancel pending OCR task (debounce)
        debounceTask?.cancel()

        debounceTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(Constants.OCR.debounceInterval * 1_000_000_000))

            guard !Task.isCancelled else { return }

            isProcessing = true
            let result = await performOCR(on: drawing)
            isProcessing = false

            if !Task.isCancelled {
                completion(result.text, result.confidence)
            }
        }

        await debounceTask?.value
    }

    // MARK: - On-device OCR via VisionKit
    private func performOCR(on drawing: PKDrawing) async -> (text: String, confidence: Float) {
        guard !drawing.bounds.isEmpty else {
            return ("", 1.0)
        }

        // Render drawing to UIImage at a resolution good for OCR
        let renderRect = drawing.bounds.insetBy(dx: -20, dy: -20)
        let scale: CGFloat = 2.0
        let image = drawing.image(from: renderRect, scale: scale)

        guard let cgImage = image.cgImage else {
            return ("", 0.0)
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: ("", 0.0))
                    return
                }

                var textParts: [String] = []
                var confidenceScores: [Float] = []

                for observation in observations {
                    guard let candidate = observation.topCandidates(1).first else { continue }
                    textParts.append(candidate.string)
                    confidenceScores.append(candidate.confidence)
                }

                let fullText = textParts.joined(separator: "\n")
                let avgConfidence = confidenceScores.isEmpty ? 1.0 :
                    confidenceScores.reduce(0, +) / Float(confidenceScores.count)

                continuation.resume(returning: (fullText, avgConfidence))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
        }
    }

    // MARK: - Cloud Vision fallback (for low-confidence segments)
    func requestCloudOCR(for image: UIImage) async -> (text: String, confidence: Float) {
        // Google Cloud Vision API fallback for ambiguous handwriting
        // This requires a Cloud Vision API key to be set in Constants
        guard let apiKey = loadCloudVisionAPIKey(),
              let imageData = image.jpegData(compressionQuality: 0.8) else {
            return ("", 0.0)
        }

        let base64Image = imageData.base64EncodedString()
        let requestBody: [String: Any] = [
            "requests": [[
                "image": ["content": base64Image],
                "features": [["type": "DOCUMENT_TEXT_DETECTION"]],
                "imageContext": ["languageHints": ["en"]]
            ]]
        ]

        guard let url = URL(string: "https://vision.googleapis.com/v1/images:annotate?key=\(apiKey)"),
              let body = try? JSONSerialization.data(withJSONObject: requestBody) else {
            return ("", 0.0)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            return parseCloudVisionResponse(data)
        } catch {
            return ("", 0.0)
        }
    }

    private func parseCloudVisionResponse(_ data: Data) -> (text: String, confidence: Float) {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let responses = json["responses"] as? [[String: Any]],
              let firstResponse = responses.first,
              let annotation = firstResponse["fullTextAnnotation"] as? [String: Any],
              let text = annotation["text"] as? String else {
            return ("", 0.0)
        }

        // Cloud Vision doesn't return a single confidence score; we'll use 0.9 as default
        return (text, 0.9)
    }

    private func loadCloudVisionAPIKey() -> String? {
        // Load from Keychain in production
        // For MVP: check Info.plist or return nil to skip cloud fallback
        return Bundle.main.infoDictionary?["CLOUD_VISION_API_KEY"] as? String
    }
}
