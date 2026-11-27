import SwiftUI

/// Editable values for a task, shared by the create and edit pages.
struct TaskDraft {
    var title = ""
    var notes = ""
    var date: Date
    /// Start time of day, or nil if not entered.
    var startTime: Date?
    /// End time of day, or nil if not entered.
    var endTime: Date?

    init(date: Date = .now) {
        self.date = date
    }

    init(task: AgendaTask) {
        title = task.title
        notes = task.notes
        date = task.date
        startTime = task.startMinutes.map(TimeOfDay.date(fromMinutes:))
        endTime = task.endMinutes.map(TimeOfDay.date(fromMinutes:))
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var startMinutes: Int? { startTime.map(TimeOfDay.minutes(from:)) }
    var endMinutes: Int? { endTime.map(TimeOfDay.minutes(from:)) }

    /// True when both times are set and the end isn't after the start.
    var hasInvalidTimeRange: Bool {
        guard let start = startMinutes, let end = endMinutes else { return false }
        return end <= start
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty && !hasInvalidTimeRange
    }

    /// Suggested start when the user first taps the start field: the next whole hour.
    var suggestedStartTime: Date {
        let nextHour = min(TimeOfDay.minutes(from: .now) / 60 + 1, 23)
        return TimeOfDay.date(fromMinutes: nextHour * 60)
    }

    /// Suggested end when the user first taps the end field: an hour after the start.
    var suggestedEndTime: Date {
        let start = startMinutes ?? TimeOfDay.minutes(from: suggestedStartTime)
        return TimeOfDay.date(fromMinutes: min(start + 60, 23 * 60 + 59))
    }

    func apply(to task: AgendaTask) {
        task.title = trimmedTitle
        task.notes = notes
        task.date = date.startOfDay
        task.startMinutes = startMinutes
        task.endMinutes = endMinutes
    }

    func makeTask() -> AgendaTask {
        AgendaTask(title: trimmedTitle, notes: notes, date: date, startMinutes: startMinutes, endMinutes: endMinutes)
    }
}

/// The themed form shared by the create and edit pages, with a confirm button
/// that's disabled until the draft is valid. `extraContent` adds sections below the fields.
struct TaskForm<ExtraContent: View>: View {
    let title: LocalizedStringKey
    let confirmLabel: LocalizedStringKey
    @Binding var draft: TaskDraft
    let onConfirm: () -> Void
    @ViewBuilder var extraContent: ExtraContent

    var body: some View {
        Form {
            Section("Task") {
                TextField("Title", text: $draft.title)
                TextField("Notes", text: $draft.notes, axis: .vertical)
                    .lineLimit(3...6)
            }
            .listRowBackground(Theme.surface)

            Section("When") {
                DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                OptionalTimeRow(title: "Start Time", time: $draft.startTime, suggestedTime: draft.suggestedStartTime)
                OptionalTimeRow(title: "End Time", time: $draft.endTime, suggestedTime: draft.suggestedEndTime)

                if draft.hasInvalidTimeRange {
                    Text("End time must be after the start time.")
                        .font(.footnote)
                        .foregroundStyle(TaskUrgency.overdue.color)
                }
            }
            .listRowBackground(Theme.surface)

            extraContent
        }
        .themedListBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(confirmLabel, action: onConfirm)
                    .disabled(!draft.isValid)
            }
        }
    }
}

extension TaskForm where ExtraContent == EmptyView {
    init(title: LocalizedStringKey, confirmLabel: LocalizedStringKey, draft: Binding<TaskDraft>, onConfirm: @escaping () -> Void) {
        self.init(title: title, confirmLabel: confirmLabel, draft: draft, onConfirm: onConfirm) { EmptyView() }
    }
}

/// A time field that can be left empty. Shows "None" until tapped; once a
/// time is entered, a clear button removes it again.
private struct OptionalTimeRow: View {
    let title: String
    @Binding var time: Date?
    /// The time filled in when the user first taps an empty field.
    let suggestedTime: Date

    var body: some View {
        if let current = time {
            HStack {
                DatePicker(
                    title,
                    selection: Binding(get: { current }, set: { time = $0 }),
                    displayedComponents: .hourAndMinute
                )

                Button("Clear \(title)", systemImage: "xmark.circle.fill") {
                    withAnimation { time = nil }
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .buttonStyle(.borderless)
            }
        } else {
            Button {
                withAnimation { time = suggestedTime }
            } label: {
                LabeledContent(title) {
                    Text("None")
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Adds a \(title.lowercased())")
        }
    }
}
