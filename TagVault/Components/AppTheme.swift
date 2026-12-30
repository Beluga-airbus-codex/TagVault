import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.043, green: 0.051, blue: 0.071)
    static let surface = Color(red: 0.086, green: 0.102, blue: 0.137)
    static let surfaceElevated = Color(red: 0.122, green: 0.145, blue: 0.196)
    static let border = Color.white.opacity(0.08)

    static let accent = Color(red: 0.220, green: 0.541, blue: 1.000)
    static let accentSoft = Color(red: 0.220, green: 0.541, blue: 1.000).opacity(0.16)
    static let cyan = Color(red: 0.220, green: 0.741, blue: 0.973)

    static let success = Color(red: 0.188, green: 0.820, blue: 0.345)
    static let warning = Color(red: 1.000, green: 0.624, blue: 0.039)
    static let danger = Color(red: 1.000, green: 0.271, blue: 0.227)

    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.66)
    static let textTertiary = Color(white: 0.45)

    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

struct SurfaceCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
    }
}

extension View {
    func surfaceCard(cornerRadius: CGFloat = 20, padding: CGFloat = 16) -> some View {
        modifier(SurfaceCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}
