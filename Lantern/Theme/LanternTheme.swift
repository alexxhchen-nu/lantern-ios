import SwiftUI

enum LanternColor {
    static let inkTitle = Color(red: 20 / 255, green: 20 / 255, blue: 19 / 255)
    static let inkBody = Color(red: 46 / 255, green: 46 / 255, blue: 45 / 255)
    static let inkMuted = Color(red: 92 / 255, green: 92 / 255, blue: 89 / 255)
    static let unread = Color(red: 31 / 255, green: 95 / 255, blue: 208 / 255)
    static let primaryButton = Color(red: 42 / 255, green: 95 / 255, blue: 214 / 255)
    static let washTop = Color(red: 238 / 255, green: 244 / 255, blue: 251 / 255)
    static let washBottom = Color(red: 232 / 255, green: 241 / 255, blue: 248 / 255)
    static let orbBlue = Color(red: 61 / 255, green: 143 / 255, blue: 230 / 255)
    static let orbTeal = Color(red: 78 / 255, green: 205 / 255, blue: 196 / 255)
    static let hairline = Color(red: 20 / 255, green: 20 / 255, blue: 19 / 255).opacity(0.08)
}

struct LanternWash: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [LanternColor.washTop, LanternColor.washBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(LanternColor.orbBlue.opacity(0.38))
                .frame(width: 280, height: 280)
                .blur(radius: 50)
                .offset(x: -130, y: -240)
            Circle()
                .fill(LanternColor.orbTeal.opacity(0.30))
                .frame(width: 240, height: 240)
                .blur(radius: 48)
                .offset(x: 150, y: 40)
            Circle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 220, height: 220)
                .blur(radius: 40)
                .offset(x: 30, y: 380)
        }
        .accessibilityHidden(true)
    }
}

struct GlassRowBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(reduceTransparency ? AnyShapeStyle(Color.white.opacity(0.96)) : AnyShapeStyle(.ultraThinMaterial))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(reduceTransparency ? 0 : 0.72), lineWidth: 1)
            )
            .padding(.vertical, 4)
            .padding(.horizontal, 12)
    }
}

struct GlassCard: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(reduceTransparency ? AnyShapeStyle(Color.white.opacity(0.96)) : AnyShapeStyle(.ultraThinMaterial))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(reduceTransparency ? 0 : 0.72), lineWidth: 1)
            }
            .shadow(color: Color(red: 20 / 255, green: 18 / 255, blue: 14 / 255).opacity(0.08), radius: 12, y: 6)
    }
}

struct LanternScreen: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(LanternWash().ignoresSafeArea())
            .toolbarBackground(
                reduceTransparency ? AnyShapeStyle(Color(white: 0.98)) : AnyShapeStyle(.ultraThinMaterial),
                for: .navigationBar
            )
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassCard())
    }

    func lanternScreen() -> some View {
        modifier(LanternScreen())
    }
}
