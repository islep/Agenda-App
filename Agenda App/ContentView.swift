import SwiftUI
import SwiftData

/// The pages you can swipe between.
enum AgendaPage: Hashable, CaseIterable {
    case tasks
    case month
    case day
}

/// Root view: swipe between the task list, month view, and day view.
/// The pages loop: swiping past Day returns to Tasks, and vice versa.
struct ContentView: View {
    @Query(sort: [SortDescriptor(\AgendaTask.date), SortDescriptor(\AgendaTask.startMinutes)])
    private var tasks: [AgendaTask]
    @State private var page: AgendaPage = .tasks
    @State private var selectedDay = Date.now.startOfDay
    @State private var displayedMonth = Date.now.startOfMonth
    @State private var isAddingTask = false

    var body: some View {
        NavigationStack {
            // Refresh periodically so colors and the current-time line stay up to date.
            TimelineView(.periodic(from: .now, by: 60)) { context in
                LoopingPager(pages: AgendaPage.allCases, selection: $page) { page in
                    switch page {
                    case .tasks:
                        TaskListView(tasks: tasks, now: context.date)
                    case .month:
                        MonthView(tasks: tasks, now: context.date, month: $displayedMonth) { day in
                            selectedDay = day
                            // The pager animates the page change itself.
                            self.page = .day
                        }
                    case .day:
                        DayView(date: $selectedDay, tasks: tasks, now: context.date)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                PageIndicator(current: page)
                    .padding(.bottom, 8)
            }
            .background(Theme.background)
            .navigationDestination(for: AgendaTask.self) { task in
                EditTaskView(task: task)
            }
            .toolbar {
                // Back-to-current button, only shown when viewing another month or day.
                if let backToCurrent = backToCurrentAction {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(backToCurrent.title, action: backToCurrent.action)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Task", systemImage: "plus") {
                        isAddingTask = true
                    }
                }
            }
            .sheet(isPresented: $isAddingTask) {
                // When adding from the day view, default to the day being viewed.
                AddTaskView(date: page == .day ? selectedDay : .now)
            }
        }
    }

    /// The top-left button's title and action, or nil when already on the current month/day.
    private var backToCurrentAction: (title: String, action: () -> Void)? {
        let now = Date.now
        switch page {
        case .month where displayedMonth != now.startOfMonth:
            return ("This Month", {
                withAnimation { displayedMonth = now.startOfMonth }
            })
        case .day where !selectedDay.isSameDay(as: now):
            return ("Today", {
                withAnimation { selectedDay = now.startOfDay }
            })
        default:
            return nil
        }
    }
}

/// Dots showing which of the three pages is visible.
private struct PageIndicator: View {
    let current: AgendaPage

    var body: some View {
        HStack(spacing: 8) {
            ForEach(AgendaPage.allCases, id: \.self) { page in
                Circle()
                    .fill(page == current ? Theme.accent : Color.white.opacity(0.25))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.surface.opacity(0.9), in: Capsule())
        .accessibilityHidden(true)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: AgendaTask.self, inMemory: true)
        .appTheme()
}
