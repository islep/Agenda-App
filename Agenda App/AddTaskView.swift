import SwiftUI
import SwiftData

/// Page for creating a new task.
struct AddTaskView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TaskDraft

    init(date: Date = .now) {
        _draft = State(initialValue: TaskDraft(date: date))
    }

    var body: some View {
        NavigationStack {
            TaskForm(title: "New Task", confirmLabel: "Add", draft: $draft) {
                modelContext.insert(draft.makeTask())
                dismiss()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    AddTaskView()
        .modelContainer(for: AgendaTask.self, inMemory: true)
        .appTheme()
}
