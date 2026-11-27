import Foundation
import SwiftData

/// A task scheduled for a specific day, with an optional start and end time of day.
@Model
final class AgendaTask {
    var title: String
    var notes: String
    /// The day the task is scheduled for (normalized to the start of the day).
    var date: Date
    /// Optional start time of day, stored as minutes after midnight (0–1439).
    var startMinutes: Int?
    /// Optional end time of day, stored as minutes after midnight (0–1439).
    var endMinutes: Int?

    init(title: String, notes: String = "", date: Date, startMinutes: Int? = nil, endMinutes: Int? = nil) {
        self.title = title
        self.notes = notes
        self.date = date.startOfDay
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
    }

    /// How urgent the task is relative to `now`.
    func urgency(relativeTo now: Date) -> TaskUrgency {
        TaskUrgency(taskDate: date, now: now)
    }
}

/// Buckets tasks by how close their date is to today.
enum TaskUrgency {
    case overdue
    case today
    case soon      // within the next 3 days
    case thisWeek  // within the next 7 days
    case later

    init(taskDate: Date, now: Date) {
        let days = Calendar.current.dateComponents([.day], from: now.startOfDay, to: taskDate.startOfDay).day ?? 0
        switch days {
        case ..<0: self = .overdue
        case 0: self = .today
        case 1...3: self = .soon
        case 4...7: self = .thisWeek
        default: self = .later
        }
    }

    var label: String {
        switch self {
        case .overdue: "Overdue"
        case .today: "Today"
        case .soon: "Next 3 Days"
        case .thisWeek: "This Week"
        case .later: "Later"
        }
    }
}

/// Helpers for converting between a time of day (minutes after midnight) and `Date`.
/// Pure date math, so it's safe to use from any actor.
nonisolated enum TimeOfDay {
    /// Minutes after midnight for the hour and minute of `date`.
    static func minutes(from date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    /// A `Date` today at the given time of day, for use with time pickers.
    static func date(fromMinutes minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    /// A localized time string such as "9:30 AM".
    static func formatted(_ minutes: Int) -> String {
        date(fromMinutes: minutes).formatted(date: .omitted, time: .shortened)
    }
}

nonisolated extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var startOfMonth: Date {
        let calendar = Calendar.current
        return calendar.date(from: calendar.dateComponents([.year, .month], from: self)) ?? self
    }

    /// This date moved by `value` units of `component`, e.g. `adding(.day, 1)`.
    func adding(_ component: Calendar.Component, _ value: Int) -> Date {
        Calendar.current.date(byAdding: component, value: value, to: self) ?? self
    }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }
}
