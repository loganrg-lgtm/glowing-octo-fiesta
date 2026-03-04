import SwiftUI
import PencilKit

struct EntryThumbnail: View {
    let entry: JournalEntry
    let onTap: () -> Void

    @State private var thumbnailImage: UIImage?

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                // Drawing thumbnail
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Constants.Colors.paperBackground)
                        .frame(
                            width: Constants.Layout.thumbnailSize.width,
                            height: Constants.Layout.thumbnailSize.height
                        )
                        .shadow(color: Constants.Colors.shadowColor, radius: 3, y: 2)

                    if let image = thumbnailImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .padding(8)
                            .frame(
                                width: Constants.Layout.thumbnailSize.width,
                                height: Constants.Layout.thumbnailSize.height
                            )
                    } else if entry.transcribedText.isEmpty {
                        // Empty entry placeholder
                        VStack(spacing: 4) {
                            ForEach(0..<5, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(Constants.Colors.paperDark)
                                    .frame(width: 80, height: 2)
                            }
                        }
                    } else {
                        // Show text snippet if no drawing thumbnail
                        Text(entry.transcribedText.truncated(to: 80))
                            .font(.custom(Constants.Typography.journalFont, size: 9))
                            .foregroundColor(Constants.Colors.inkSecondary)
                            .padding(8)
                            .multilineTextAlignment(.leading)
                            .frame(
                                width: Constants.Layout.thumbnailSize.width,
                                height: Constants.Layout.thumbnailSize.height,
                                alignment: .topLeading
                            )
                    }

                    // Mood indicator strip on left edge
                    if let moodScore = entry.moodScore {
                        HStack {
                            Rectangle()
                                .fill(Float(moodScore).moodColor)
                                .frame(width: 3)
                                .cornerRadius(1.5)
                            Spacer()
                        }
                        .frame(
                            width: Constants.Layout.thumbnailSize.width,
                            height: Constants.Layout.thumbnailSize.height
                        )
                    }
                }

                // Date label
                Text(entry.createdAt.shortMonthDay)
                    .font(.custom(Constants.Typography.journalFont, size: 11))
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .frame(width: Constants.Layout.thumbnailSize.width, alignment: .center)
            }
        }
        .buttonStyle(.plain)
        .task {
            await generateThumbnail()
        }
    }

    private func generateThumbnail() async {
        guard !entry.drawingData.isEmpty,
              let drawing = try? PKDrawing(data: entry.drawingData),
              !drawing.bounds.isEmpty else { return }

        let scale: CGFloat = 0.3
        let thumbnailRect = drawing.bounds
        let image = drawing.image(from: thumbnailRect, scale: scale)
        await MainActor.run {
            thumbnailImage = image
        }
    }
}
