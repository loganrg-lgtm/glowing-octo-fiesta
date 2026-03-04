import SwiftUI

struct SearchBarView: View {
    @Binding var searchText: String
    var onCancel: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(Constants.Colors.inkSecondary)
                    .font(.system(size: 15))

                TextField("Search entries...", text: $searchText)
                    .font(.custom(Constants.Typography.journalFont, size: 15))
                    .foregroundColor(Constants.Colors.inkPrimary)
                    .focused($isFocused)
                    .submitLabel(.search)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(Constants.Colors.inkSecondary)
                            .font(.system(size: 14))
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Constants.Colors.paperDark)
            )

            if isFocused {
                Button("Cancel", action: {
                    searchText = ""
                    isFocused = false
                    onCancel()
                })
                .font(.custom(Constants.Typography.journalFont, size: 15))
                .foregroundColor(Constants.Colors.accentWarm)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}
