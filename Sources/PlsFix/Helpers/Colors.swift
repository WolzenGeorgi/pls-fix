import SwiftUI

enum DesignTokens {
    static let annotationRed: Color = Color(red: 1.0, green: 0.23, blue: 0.19)
    static let annotationBlue: Color = Color(red: 0.0, green: 0.48, blue: 1.0)
    static let annotationYellow: Color = Color(red: 1.0, green: 0.8, blue: 0.0)

    static let backgroundPrimary: Color = Color(nsColor: .windowBackgroundColor)
    static let backgroundSecondary: Color = Color(nsColor: .controlBackgroundColor)
    static let textPrimary: Color = Color(nsColor: .labelColor)
    static let textSecondary: Color = Color(nsColor: .secondaryLabelColor)

    static let pinSize: CGFloat = 24
    static let annotationStrokeWidth: CGFloat = 2
    static let cornerRadius: CGFloat = 8

    static func annotationColor(for number: Int) -> Color {
        let colors: [Color] = [annotationRed, annotationBlue, annotationYellow, .green, .purple, .orange]
        return colors[(number - 1) % colors.count]
    }
}
