import SwiftUI
import PencilKit
import SwiftData

struct CanvasView: View {
    let entry: JournalEntry?
    let date: Date
    let onAskTherapist: () -> Void

    @Environment(\.modelContext) private var modelContext
    @StateObject private var ocrService = OCRService()
    @State private var showToolbar = true
    @State private var isAnalyzing = false
    @State private var selectedTool: DrawingTool = .pen

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // PencilKit Canvas
            PKCanvasRepresentable(
                entry: entry,
                date: date,
                selectedTool: selectedTool,
                onDrawingChanged: handleDrawingChanged
            )

            // Floating Toolbar
            if showToolbar {
                ToolbarView(
                    selectedTool: $selectedTool,
                    isAnalyzing: isAnalyzing,
                    onAskTherapist: onAskTherapist
                )
                .padding(.trailing, 20)
                .padding(.bottom, 40)
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottomTrailing)))
            }

            // Entry indicator dot
            if entry != nil && !date.isToday {
                Circle()
                    .fill(Constants.Colors.accentWarm)
                    .frame(width: 6, height: 6)
                    .padding(.trailing, 20)
                    .padding(.bottom, 20)
            }
        }
        .onTapGesture(count: 2) {
            withAnimation(.easeInOut(duration: 0.2)) {
                showToolbar.toggle()
            }
        }
    }

    private func handleDrawingChanged(_ drawing: PKDrawing) {
        let drawingData = drawing.dataRepresentation()
        saveDrawing(drawingData)
        scheduleOCR(for: drawing)
    }

    private func saveDrawing(_ data: Data) {
        if let entry = entry {
            entry.updateDrawing(data)
        } else {
            let newEntry = JournalEntry(
                createdAt: date.startOfDay(),
                drawingData: data
            )
            modelContext.insert(newEntry)
        }
        try? modelContext.save()
    }

    private func scheduleOCR(for drawing: PKDrawing) {
        isAnalyzing = true
        Task {
            await ocrService.scheduleOCR(for: drawing) { text, confidence in
                DispatchQueue.main.async {
                    self.isAnalyzing = false
                    if let entry = self.entry {
                        entry.updateTranscription(text, confidence: confidence)
                        try? self.modelContext.save()
                    }
                }
            }
        }
    }
}

// MARK: - PencilKit UIViewRepresentable
struct PKCanvasRepresentable: UIViewRepresentable {
    let entry: JournalEntry?
    let date: Date
    let selectedTool: DrawingTool
    let onDrawingChanged: (PKDrawing) -> Void

    func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.drawingPolicy = .pencilOnly
        canvasView.delegate = context.coordinator

        // Load existing drawing if available
        if let entry = entry, !entry.drawingData.isEmpty {
            if let drawing = try? PKDrawing(data: entry.drawingData) {
                canvasView.drawing = drawing
            }
        }

        // Set initial tool
        canvasView.tool = selectedTool.pkTool

        return canvasView
    }

    func updateUIView(_ canvasView: PKCanvasView, context: Context) {
        // Update tool when selection changes
        canvasView.tool = selectedTool.pkTool

        // Update drawing if entry changed
        if let entry = entry,
           !entry.drawingData.isEmpty,
           let drawing = try? PKDrawing(data: entry.drawingData),
           drawing != canvasView.drawing {
            canvasView.drawing = drawing
        } else if entry == nil && !canvasView.drawing.bounds.isEmpty {
            canvasView.drawing = PKDrawing()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChanged: onDrawingChanged)
    }

    class Coordinator: NSObject, PKCanvasViewDelegate {
        let onDrawingChanged: (PKDrawing) -> Void

        init(onDrawingChanged: @escaping (PKDrawing) -> Void) {
            self.onDrawingChanged = onDrawingChanged
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChanged(canvasView.drawing)
        }
    }
}

// MARK: - Drawing Tool
enum DrawingTool: CaseIterable, Identifiable {
    case pen
    case pencil
    case highlighter
    case eraser

    var id: Self { self }

    var icon: String {
        switch self {
        case .pen: return "pencil.tip"
        case .pencil: return "pencil"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        }
    }

    var label: String {
        switch self {
        case .pen: return "Pen"
        case .pencil: return "Pencil"
        case .highlighter: return "Highlighter"
        case .eraser: return "Eraser"
        }
    }

    var pkTool: PKTool {
        switch self {
        case .pen:
            return PKInkingTool(.pen, color: UIColor(Constants.Colors.inkPrimary), width: 2)
        case .pencil:
            return PKInkingTool(.pencil, color: UIColor(Constants.Colors.inkPrimary), width: 2)
        case .highlighter:
            return PKInkingTool(.marker, color: UIColor(Constants.Colors.accentWarm).withAlphaComponent(0.4), width: 12)
        case .eraser:
            return PKEraserTool(.bitmap)
        }
    }
}
