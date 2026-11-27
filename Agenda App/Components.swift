import SwiftUI

extension AgendaTask {
    /// The task's time range, such as "9:00 AM – 10:00 AM", or nil if it has no times.
    var timeRangeText: String? {
        switch (startMinutes, endMinutes) {
        case let (start?, end?):
            "\(TimeOfDay.formatted(start)) – \(TimeOfDay.formatted(end))"
        case let (start?, nil):
            "Starts \(TimeOfDay.formatted(start))"
        case let (nil, end?):
            "Ends \(TimeOfDay.formatted(end))"
        case (nil, nil):
            nil
        }
    }
}

/// A single task row, used by the task list and the day view.
struct TaskRow: View {
    let task: AgendaTask
    let now: Date

    var body: some View {
        let urgency = task.urgency(relativeTo: now)

        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(urgency.color)
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)

                if let timeRangeText = task.timeRangeText {
                    Text(timeRangeText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text(urgency.label)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(urgency.color.opacity(0.18), in: Capsule())
                .foregroundStyle(urgency.color)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// A title flanked by previous/next chevron buttons, used by the month and day pages.
struct PeriodHeader<Title: View>: View {
    let previousLabel: LocalizedStringKey
    let nextLabel: LocalizedStringKey
    /// Called with -1 for previous and 1 for next.
    let onStep: (Int) -> Void
    @ViewBuilder let title: Title

    var body: some View {
        HStack {
            Button(previousLabel, systemImage: "chevron.left") { onStep(-1) }
                .labelStyle(.iconOnly)
            Spacer()
            title
            Spacer()
            Button(nextLabel, systemImage: "chevron.right") { onStep(1) }
                .labelStyle(.iconOnly)
        }
    }
}
