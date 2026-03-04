import SwiftUI
import SwiftData

struct ActionItemList: View {
    let actionItems: [ActionItem]
    let onToggle: (ActionItem) -> Void

    var pendingItems: [ActionItem] { actionItems.filter { !$0.isCompleted } }
    var completedItems: [ActionItem] { actionItems.filter { $0.isCompleted } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !pendingItems.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Action Items")
                        .font(.custom(Constants.Typography.journalFont, size: 14))
                        .foregroundColor(Constants.Colors.inkSecondary)
                        .textCase(.uppercase)
                        .kerning(0.8)

                    ForEach(pendingItems) { item in
                        ActionItemRow(item: item, onToggle: { onToggle(item) })
                    }
                }
            }

            if !completedItems.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Completed")
                        .font(.custom(Constants.Typography.journalFont, size: 14))
                        .foregroundColor(Constants.Colors.inkSecondary.opacity(0.6))
                        .textCase(.uppercase)
                        .kerning(0.8)

                    ForEach(completedItems) { item in
                        ActionItemRow(item: item, onToggle: { onToggle(item) })
                    }
                }
            }
        }
    }
}

struct ActionItemRow: View {
    let item: ActionItem
    let onToggle: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                onToggle()
            }
        }) {
            HStack(alignment: .top, spacing: 12) {
                // Checkbox
                ZStack {
                    Circle()
                        .stroke(
                            item.isCompleted ? Constants.Colors.accentWarm : Constants.Colors.inkSecondary.opacity(0.4),
                            lineWidth: 1.5
                        )
                        .frame(width: 22, height: 22)

                    if item.isCompleted {
                        Circle()
                            .fill(Constants.Colors.accentWarm)
                            .frame(width: 22, height: 22)

                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(.top, 2)

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.taskDescription)
                        .font(.custom(Constants.Typography.journalFont, size: 15))
                        .foregroundColor(
                            item.isCompleted
                                ? Constants.Colors.inkSecondary.opacity(0.5)
                                : Constants.Colors.inkPrimary
                        )
                        .strikethrough(item.isCompleted, color: Constants.Colors.inkSecondary.opacity(0.4))
                        .multilineTextAlignment(.leading)

                    if !item.why.isEmpty && !item.isCompleted {
                        Text(item.why)
                            .font(.custom(Constants.Typography.journalFont, size: 12))
                            .foregroundColor(Constants.Colors.inkSecondary.opacity(0.7))
                            .multilineTextAlignment(.leading)
                    }

                    if item.isCompleted, let completedAt = item.completedAt {
                        Text("Done \(completedAt.shortMonthDay)")
                            .font(.custom(Constants.Typography.journalFont, size: 11))
                            .foregroundColor(Constants.Colors.accentWarm.opacity(0.7))
                    }
                }

                Spacer()
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isPressed)
    }
}

// MARK: - Standalone Active Items View (for Insights Dashboard)
struct ActiveActionItemsView: View {
    @Query(filter: #Predicate<ActionItem> { !$0.isCompleted })
    private var activeItems: [ActionItem]

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if activeItems.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 32, weight: .ultraLight))
                    .foregroundColor(Constants.Colors.accentWarm.opacity(0.6))
                Text("All caught up")
                    .font(.custom(Constants.Typography.journalFont, size: 14))
                    .foregroundColor(Constants.Colors.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        } else {
            ActionItemList(actionItems: Array(activeItems.prefix(5))) { item in
                if item.isCompleted {
                    item.markIncomplete()
                } else {
                    item.markCompleted()
                }
                try? modelContext.save()
            }
        }
    }
}
