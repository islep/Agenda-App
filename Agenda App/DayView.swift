import SwiftUI

/// Page showing a single day: untimed tasks at the top, then an hourly timeline.
struct DayView: View {
    @Binding var date: Date
    let tasks: [AgendaTask]
    let now: Date

    private let hourHeight: CGFloat = 56
    private let hourLabelWidth: CGFloat = 68

    var body: some View {
        let dayTasks = tasks.filter { $0.date.isSameDay(as: date) }
        let untimed = dayTasks.filter { $0.startMinutes == nil && $0.endMinutes == nil }
        let placed = Self.layout(dayTasks)

        VStack(spacing: 0) {
            PeriodHeader(previousLabel: "Previous Day", nextLabel: "Next Day") { step in
                withAnimation { date = date.adding(.day, step) }
            } title: {
                VStack(spacing: 2) {
                    Text(date.formatted(.dateTime.weekday(.wide)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(date.formatted(.dateTime.month(.wide).day().year()))
                        .font(.title2.bold())
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Kept outside the scrolling timeline so untimed tasks are always visible.
            if !untimed.isEmpty {
                anyTimeSection(untimed)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    timeline(placed)
                        .padding()
                }
                .onAppear { scrollToFirstTask(placed, proxy: proxy) }
                .onChange(of: date) { scrollToFirstTask(placed, proxy: proxy) }
            }
        }
        .background(Theme.background)
    }

    // MARK: - Untimed tasks

    private func anyTimeSection(_ untimed: [AgendaTask]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Any Time")
                .font(.footnote.bold())
                .foregroundStyle(.secondary)

            ForEach(untimed) { task in
                NavigationLink(value: task) {
                    TaskRow(task: task, now: now)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .fixedSize(horizontal: false, vertical: true)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Timeline

    /// Vertical position of a time of day on the timeline.
    private func yPosition(forMinutes minutes: Int) -> CGFloat {
        CGFloat(minutes) / 60 * hourHeight
    }

    private func timeline(_ placed: [PlacedTask]) -> some View {
        ZStack(alignment: .topLeading) {
            // Hour grid
            VStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { hour in
                    HStack(alignment: .top, spacing: 8) {
                        Text(TimeOfDay.formatted(hour * 60))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(width: hourLabelWidth - 8, alignment: .trailing)
                            .offset(y: -6)
                        Rectangle()
                            .fill(Theme.separator)
                            .frame(height: 1)
                    }
                    .frame(height: hourHeight, alignment: .top)
                    .id(hour)
                }
            }

            // Task blocks, laid out side by side when they overlap.
            GeometryReader { proxy in
                // Clamped so the first layout pass (when the width may still be zero)
                // never produces a negative frame size.
                let columnArea = max(proxy.size.width - hourLabelWidth, 0)
                ForEach(placed) { item in
                    let width = columnArea / CGFloat(item.columnCount)
                    let height = max(yPosition(forMinutes: item.end - item.start), 28)
                    NavigationLink(value: item.task) {
                        TimelineBlock(task: item.task, now: now)
                            .frame(width: max(width - 4, 0), height: height - 2)
                    }
                    .buttonStyle(.plain)
                    .offset(
                        x: hourLabelWidth + CGFloat(item.column) * width,
                        y: yPosition(forMinutes: item.start)
                    )
                }

                // Current time indicator
                if date.isSameDay(as: now) {
                    HStack(spacing: 0) {
                        Circle().frame(width: 8, height: 8)
                        Rectangle().frame(height: 1.5)
                    }
                    .foregroundStyle(TaskUrgency.overdue.color)
                    .frame(width: columnArea + 4)
                    .offset(x: hourLabelWidth - 4, y: yPosition(forMinutes: TimeOfDay.minutes(from: now)) - 4)
                    .allowsHitTesting(false)
                }
            }
        }
        .frame(height: hourHeight * 24)
    }

    private func scrollToFirstTask(_ placed: [PlacedTask], proxy: ScrollViewProxy) {
        let firstHour = placed.map(\.start).min().map { $0 / 60 } ?? 8
        proxy.scrollTo(max(firstHour - 1, 0), anchor: .top)
    }

    // MARK: - Layout

    /// A timed task positioned within the day.
    struct PlacedTask: Identifiable {
        let task: AgendaTask
        let start: Int
        let end: Int
        let column: Int
        /// Number of side-by-side columns in this task's group of overlapping tasks.
        var columnCount = 1
        var id: ObjectIdentifier { ObjectIdentifier(task) }
    }

    /// Assigns overlapping tasks to side-by-side columns. Tasks with only a
    /// start or only an end time are shown as one hour long.
    static func layout(_ tasks: [AgendaTask]) -> [PlacedTask] {
        let spans: [(task: AgendaTask, start: Int, end: Int)] = tasks.compactMap { task in
            switch (task.startMinutes, task.endMinutes) {
            case let (start?, end?): (task, start, end)
            case let (start?, nil): (task, start, min(start + 60, 24 * 60))
            case let (nil, end?): (task, max(end - 60, 0), end)
            case (nil, nil): nil
            }
        }
        .sorted { $0.start < $1.start }

        var result: [PlacedTask] = []
        // Tasks from `groupStart` onward overlap each other; `columnEnds` holds
        // the latest end time in each of their columns.
        var groupStart = 0
        var columnEnds: [Int] = []

        func finishGroup() {
            for index in groupStart..<result.count {
                result[index].columnCount = columnEnds.count
            }
            groupStart = result.count
            columnEnds.removeAll()
        }

        for span in spans {
            // Once every column has ended, this task starts a new group.
            if columnEnds.allSatisfy({ $0 <= span.start }) {
                finishGroup()
            }
            // Reuse the first column that's free by this task's start, or add a new one.
            let column = columnEnds.firstIndex { $0 <= span.start } ?? columnEnds.count
            if column == columnEnds.count {
                columnEnds.append(span.end)
            } else {
                columnEnds[column] = span.end
            }
            result.append(PlacedTask(task: span.task, start: span.start, end: span.end, column: column))
        }
        finishGroup()
        return result
    }
}

/// A task block on the day timeline.
private struct TimelineBlock: View {
    let task: AgendaTask
    let now: Date

    var body: some View {
        let color = task.urgency(relativeTo: now).color

        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.caption.bold())
                    .lineLimit(1)
                if let timeRangeText = task.timeRangeText {
                    Text(timeRangeText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(4)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @State var date = Date.now.startOfDay
    let tasks = [
        AgendaTask(title: "Water plants", date: .now),
        AgendaTask(title: "Standup", date: .now, startMinutes: 9 * 60, endMinutes: 9 * 60 + 30),
        AgendaTask(title: "Design review", date: .now, startMinutes: 9 * 60 + 15, endMinutes: 10 * 60 + 30),
        AgendaTask(title: "Lunch", date: .now, startMinutes: 12 * 60),
    ]
    NavigationStack {
        DayView(date: $date, tasks: tasks, now: .now)
    }
    .appTheme()
}
