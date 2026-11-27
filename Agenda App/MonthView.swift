import SwiftUI

/// Page showing a calendar month. Each day shows dots for its tasks;
/// tapping a day opens it in the day view.
struct MonthView: View {
    let tasks: [AgendaTask]
    let now: Date
    /// The first day of the month being displayed.
    @Binding var month: Date
    let onSelectDay: (Date) -> Void

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        // Look up tasks by day once per render rather than filtering per cell.
        let tasksByDay = Dictionary(grouping: tasks) { $0.date.startOfDay }

        ScrollView {
            VStack(spacing: 16) {
                PeriodHeader(previousLabel: "Previous Month", nextLabel: "Next Month") { step in
                    withAnimation { month = month.adding(.month, step) }
                } title: {
                    Text(month.formatted(.dateTime.month(.wide).year()))
                        .font(.title2.bold())
                }

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }

                    ForEach(dayCells) { cell in
                        if let date = cell.date {
                            DayCell(date: date, tasks: tasksByDay[date] ?? [], now: now) {
                                onSelectDay(date)
                            }
                        } else {
                            Color.clear.frame(height: 56)
                        }
                    }
                }
            }
            .padding()
        }
        .background(Theme.background)
    }

    /// Weekday headers ordered to match the user's first day of the week.
    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...] + symbols[..<shift])
    }

    /// Blank cells to align the first day under its weekday, followed by each day of the month.
    private var dayCells: [MonthDayCell] {
        let dayRange = calendar.range(of: .day, in: .month, for: month) ?? 1..<31
        let leadingBlanks = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7

        let blanks = (0..<leadingBlanks).map { MonthDayCell(id: -$0 - 1, date: nil) }
        let days = dayRange.map { MonthDayCell(id: $0, date: month.adding(.day, $0 - 1)) }
        return blanks + days
    }
}

private struct MonthDayCell: Identifiable {
    let id: Int
    let date: Date?
}

/// A single tappable day in the month grid.
private struct DayCell: View {
    let date: Date
    let tasks: [AgendaTask]
    let now: Date
    let action: () -> Void

    var body: some View {
        let isToday = date.isSameDay(as: now)

        Button(action: action) {
            VStack(spacing: 6) {
                Text(date.formatted(.dateTime.day()))
                    .font(.callout.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isToday ? Theme.background : .primary)
                    .frame(width: 28, height: 28)
                    .background {
                        if isToday {
                            Circle().fill(Theme.accent)
                        }
                    }

                // Up to three dots, colored by urgency, plus a hint if there are more.
                HStack(spacing: 3) {
                    ForEach(tasks.prefix(3)) { task in
                        Circle()
                            .fill(task.urgency(relativeTo: now).color)
                            .frame(width: 5, height: 5)
                    }
                    if tasks.count > 3 {
                        Text("+")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let day = date.formatted(date: .complete, time: .omitted)
        switch tasks.count {
        case 0: return day
        case 1: return "\(day), 1 task"
        default: return "\(day), \(tasks.count) tasks"
        }
    }
}

#Preview {
    @Previewable @State var month = Date.now.startOfMonth
    let tasks = [
        AgendaTask(title: "Overdue", date: .now.adding(.day, -2)),
        AgendaTask(title: "Today", date: .now),
        AgendaTask(title: "Soon", date: .now.adding(.day, 2)),
        AgendaTask(title: "Later", date: .now.adding(.day, 12)),
    ]
    MonthView(tasks: tasks, now: .now, month: $month) { _ in }
        .appTheme()
}
