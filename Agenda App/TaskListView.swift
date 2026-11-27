import SwiftUI

/// Page that shows all tasks, grouped by date and color coded by how close they are.
struct TaskListView: View {
    /// All tasks, sorted by date and then start time.
    let tasks: [AgendaTask]
    let now: Date

    var body: some View {
        List {
            // One section per date; tasks on the same date share a section.
            ForEach(taskGroups, id: \.date) { group in
                Section(group.date.formatted(date: .complete, time: .omitted)) {
                    ForEach(group.tasks) { task in
                        NavigationLink(value: task) {
                            TaskRow(task: task, now: now)
                        }
                        .listRowBackground(Theme.surface)
                    }
                }
            }
        }
        .themedListBackground()
        .overlay {
            if tasks.isEmpty {
                ContentUnavailableView(
                    "No Tasks",
                    systemImage: "calendar.badge.plus",
                    description: Text("Tap + to add a task.")
                )
            }
        }
    }

    /// Tasks grouped by day. `tasks` is already sorted by date, so consecutive
    /// tasks with the same date belong to the same group.
    private var taskGroups: [(date: Date, tasks: [AgendaTask])] {
        var groups: [(date: Date, tasks: [AgendaTask])] = []
        for task in tasks {
            if let last = groups.last, last.date.isSameDay(as: task.date) {
                groups[groups.count - 1].tasks.append(task)
            } else {
                groups.append((date: task.date, tasks: [task]))
            }
        }
        return groups
    }
}
