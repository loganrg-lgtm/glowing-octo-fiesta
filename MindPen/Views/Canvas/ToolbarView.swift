import SwiftUI

struct ToolbarView: View {
    @Binding var selectedTool: DrawingTool
    let isAnalyzing: Bool
    let onAskTherapist: () -> Void

    @State private var showUndoRedo = false

    var body: some View {
        VStack(spacing: 8) {
            // Ask Therapist button
            Button(action: onAskTherapist) {
                ZStack {
                    Circle()
                        .fill(Constants.Colors.accentWarm)
                        .frame(width: 44, height: 44)
                        .shadow(color: Constants.Colors.accentWarm.opacity(0.4), radius: 6, y: 3)

                    if isAnalyzing {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.7)
                    } else {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 18, weight: .light))
                            .foregroundColor(.white)
                    }
                }
            }

            Divider()
                .frame(width: 32)
                .foregroundColor(Constants.Colors.inkSecondary.opacity(0.3))

            // Tool picker
            VStack(spacing: 4) {
                ForEach(DrawingTool.allCases) { tool in
                    ToolButton(
                        tool: tool,
                        isSelected: selectedTool == tool,
                        onTap: { selectedTool = tool }
                    )
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Constants.Layout.toolbarCornerRadius)
                .fill(.ultraThinMaterial)
                .shadow(color: Constants.Colors.shadowColor, radius: 8, y: 4)
        )
    }
}

struct ToolButton: View {
    let tool: DrawingTool
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Image(systemName: tool.icon)
                .font(.system(size: 18, weight: isSelected ? .medium : .light))
                .foregroundColor(isSelected ? Constants.Colors.accentWarm : Constants.Colors.inkSecondary)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? Constants.Colors.accentWarm.opacity(0.12) : Color.clear)
                )
        }
    }
}

// MARK: - Preview
#Preview {
    ZStack(alignment: .bottomTrailing) {
        Constants.Colors.paperBackground
        ToolbarView(
            selectedTool: .constant(.pen),
            isAnalyzing: false,
            onAskTherapist: {}
        )
        .padding()
    }
}
