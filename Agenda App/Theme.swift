import SwiftUI

/// Dark, low-contrast palette that's easy on the eyes.
enum Theme {
    /// Page background: a deep blue-gray.
    static let background = Color(red: 0.07, green: 0.08, blue: 0.11)
    /// Cards, rows, and calendar cells: slightly lighter than the background.
    static let surface = Color(red: 0.12, green: 0.13, blue: 0.17)
    /// Hairlines such as the day view's hour grid.
    static let separator = Color.white.opacity(0.07)
    /// Soft periwinkle used for buttons and highlights.
    static let accent = Color(red: 0.56, green: 0.64, blue: 0.84)
}

extension TaskUrgency {
    /// Muted color used to code tasks by how close they are.
    var color: Color {
        switch self {
        case .overdue: Color(red: 0.80, green: 0.47, blue: 0.47)  // dusty rose
        case .today: Color(red: 0.84, green: 0.63, blue: 0.44)    // soft amber
        case .soon: Color(red: 0.80, green: 0.75, blue: 0.50)     // muted gold
        case .thisWeek: Color(red: 0.52, green: 0.72, blue: 0.59) // sage
        case .later: Color(red: 0.50, green: 0.63, blue: 0.82)    // slate blue
        }
    }
}

extension View {
    /// Applies the app's dark color scheme and accent color.
    func appTheme() -> some View {
        preferredColorScheme(.dark)
            .tint(Theme.accent)
    }

    /// Applies the dark theme background to a List or Form.
    func themedListBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background)
    }
}
