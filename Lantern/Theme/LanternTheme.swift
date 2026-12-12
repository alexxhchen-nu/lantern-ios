import SwiftUI

enum LanternColor {
    static let inkTitle = Color(red: 20 / 255, green: 20 / 255, blue: 19 / 255)
    static let inkBody = Color(red: 46 / 255, green: 46 / 255, blue: 45 / 255)
    static let inkMuted = Color(red: 92 / 255, green: 92 / 255, blue: 89 / 255)
    static let unread = Color(red: 31 / 255, green: 95 / 255, blue: 208 / 255)
    static let primaryButton = Color(red: 42 / 255, green: 95 / 255, blue: 214 / 255)
    static let hairline = Color(red: 20 / 255, green: 20 / 255, blue: 19 / 255).opacity(0.08)
    /// Editorial accent, dark enough for small caps on white and for white chip labels.
    static let accent = Color(red: 158 / 255, green: 18 / 255, blue: 36 / 255)
    /// Filled star and the star swipe. Matches `accent` until the palette pass.
    static let star = Color(red: 158 / 255, green: 18 / 255, blue: 36 / 255)
    /// Archive swipe. Matches title ink until the palette pass.
    static let archive = Color(red: 20 / 255, green: 20 / 255, blue: 19 / 255)
    static let opaqueSurface = Color.white.opacity(0.96)
    static let legacyShadow = Color(red: 20 / 255, green: 18 / 255, blue: 14 / 255).opacity(0.08)
}

struct EditorialRule: View {
    var body: some View {
        Rectangle()
            .fill(LanternColor.inkTitle.opacity(0.16))
            .frame(height: 0.5)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

struct LanternFilterChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? Color.white : LanternColor.inkTitle)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background {
                    if selected {
                        Capsule(style: .continuous).fill(LanternColor.accent)
                    }
                }
                .modifier(LanternChipPlate(glass: !selected))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct LanternChipPlate: ViewModifier {
    var glass: Bool

    func body(content: Content) -> some View {
        if glass {
            content
                .lanternGlass(cornerRadius: 18, interactive: true)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.5)
                )
                .shadow(color: Color.black.opacity(0.12), radius: 6, y: 2)
        } else {
            content
        }
    }
}

/// Round Liquid Glass toolbar control. Earlier systems use a bordered circle.
struct LanternRoundToolbarButton: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.buttonStyle(.bordered).buttonBorderShape(.circle)
        } else {
            glass(content)
        }
    }

    @ViewBuilder
    private func glass(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
        } else {
            content.buttonStyle(.bordered).buttonBorderShape(.circle)
        }
    }
}

/// Plain white in light mode. Dark mode uses the system background so the page stays readable.
struct LanternWash: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            if colorScheme == .dark {
                Color(.systemBackground)
            } else {
                Color.white
            }
        }
        .accessibilityHidden(true)
    }
}

/// Groups Liquid Glass shapes so nearby panes can blend. Before iOS 26 this is a plain container.
struct LanternGlassGroup<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        glass(content)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func glass(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 12) {
                content
            }
        } else {
            content
        }
    }
}

/// Liquid Glass plate on iOS 26. Reduce Transparency uses opaque white.
/// Earlier systems keep the frosted material this plate replaces.
private struct LanternGlassPlate: ViewModifier {
    var cornerRadius: CGFloat
    var interactive: Bool
    var legacyShadow: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if reduceTransparency {
            shadowed(content.background(shape.fill(LanternColor.opaqueSurface)))
        } else {
            plated(content, shape: shape)
        }
    }

    @ViewBuilder
    private func plated(_ content: Content, shape: RoundedRectangle) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            shadowed(
                content
                    .background(shape.fill(.ultraThinMaterial))
                    .overlay(shape.strokeBorder(Color.white.opacity(0.72), lineWidth: 1))
            )
        }
    }

    @ViewBuilder
    private func shadowed<V: View>(_ content: V) -> some View {
        if legacyShadow {
            content.shadow(color: LanternColor.legacyShadow, radius: 12, y: 6)
        } else {
            content
        }
    }
}

private struct LanternFieldGlass: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        if reduceTransparency {
            content.background(LanternColor.opaqueSurface, in: shape)
        } else {
            field(content, shape: shape)
        }
    }

    @ViewBuilder
    private func field(_ content: Content, shape: RoundedRectangle) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(Color.white.opacity(0.72), in: shape)
        }
    }
}

private struct LanternProminentButton: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.buttonStyle(.borderedProminent)
        } else {
            styled(content)
        }
    }

    @ViewBuilder
    private func styled(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

/// iOS 26 navigation bars and sheets draw Liquid Glass unless a custom bar background covers it.
private struct LanternToolbarChrome: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .toolbarBackground(Color(white: 0.98), for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(.light, for: .navigationBar)
        } else {
            chrome(content)
        }
    }

    @ViewBuilder
    private func chrome(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            content.toolbarColorScheme(.light, for: .navigationBar)
        } else {
            content
                .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(.light, for: .navigationBar)
        }
    }
}

struct LanternScreen: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(LanternWash().ignoresSafeArea())
            .modifier(LanternToolbarChrome())
    }
}

/// Clears the navigation stack's opaque fill so the sheet material shows through.
/// A full-height sheet is opaque on iOS 26; the sheet itself uses a medium detent.
struct LanternSheetChrome: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .modifier(LanternSheetFill(reduceTransparency: reduceTransparency))
            .modifier(LanternToolbarChrome())
    }
}

private struct LanternSheetFill: ViewModifier {
    var reduceTransparency: Bool

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Color(white: 0.98).ignoresSafeArea())
        } else {
            cleared(content)
        }
    }

    @ViewBuilder
    private func cleared(_ content: Content) -> some View {
        if #available(iOS 18, *) {
            content.containerBackground(.clear, for: .navigation)
        } else {
            content
        }
    }
}

/// iOS 26 keeps the system Liquid Glass sheet. Earlier systems use a material.
struct LanternSheetPresentation: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.presentationBackground(Color(white: 0.98))
        } else {
            presented(content)
        }
    }

    @ViewBuilder
    private func presented(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            content
        } else {
            content.presentationBackground(.ultraThinMaterial)
        }
    }
}

extension View {
    func lanternGlass(cornerRadius: CGFloat = 22, interactive: Bool = false, legacyShadow: Bool = false) -> some View {
        modifier(LanternGlassPlate(cornerRadius: cornerRadius, interactive: interactive, legacyShadow: legacyShadow))
    }

    func glassCard() -> some View {
        lanternGlass(cornerRadius: 22, interactive: false, legacyShadow: true)
    }

    func lanternFieldGlass() -> some View {
        modifier(LanternFieldGlass())
    }

    func lanternProminentButton() -> some View {
        modifier(LanternProminentButton())
    }

    func lanternScreen() -> some View {
        modifier(LanternScreen())
    }

    func lanternSheet() -> some View {
        modifier(LanternSheetChrome())
    }

    func lanternSheetPresentation() -> some View {
        modifier(LanternSheetPresentation())
    }
}
