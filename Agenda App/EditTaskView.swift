import SwiftUI
import SwiftData

/// Page for editing an existing task. Marking it completed deletes it.
struct EditTaskView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let task: AgendaTask
    @State private var draft: TaskDraft

    init(task: AgendaTask) {
        self.task = task
        _draft = State(initialValue: TaskDraft(task: task))
    }

    var body: some View {
        TaskForm(title: "Edit Task", confirmLabel: "Save", draft: $draft) {
            draft.apply(to: task)
            dismiss()
        } extraContent: {
            Section {
                Button {
                    modelContext.delete(task)
                    dismiss()
                } label: {
                    Label("Mark as Completed", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .tint(TaskUrgency.thisWeek.color)
                .listRowBackground(Theme.surface)
            } footer: {
                Text("Completed tasks are removed from your agenda.")
            }
        }
    }
}

#Preview {
    NavigationStack {
        EditTaskView(task: AgendaTask(title: "Dentist", date: .now))
    }
    .modelContainer(for: AgendaTask.self, inMemory: true)
    .appTheme()
}
