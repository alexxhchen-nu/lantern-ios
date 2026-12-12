import SwiftUI
import UIKit

/// sRGB channels. `red`, `green`, and `blue` are 0...1.
struct LanternRGBA: Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    var hex: UInt32 {
        let r = UInt32(byte(red))
        let g = UInt32(byte(green))
        let b = UInt32(byte(blue))
        return (r << 16) | (g << 8) | b
    }

    /// Mix in 8-bit sRGB. `amount` is how far the result moves toward `other` (0 stays here, 1 is `other`).
    func mixed(with other: LanternRGBA, amount: Double) -> LanternRGBA {
        LanternRGBA(
            red: mix(byte(red), byte(other.red), amount),
            green: mix(byte(green), byte(other.green), amount),
            blue: mix(byte(blue), byte(other.blue), amount),
            alpha: 1
        )
    }

    private func byte(_ channel: Double) -> Double {
        (channel * 255).rounded()
    }

    private func mix(_ base: Double, _ target: Double, _ amount: Double) -> Double {
        (base * (1 - amount) + target * amount).rounded() / 255
    }
}

/// Light swatches are the 现代博物 (Modern Museum) source. Dark swatches are derived here and are not from that source.
struct LanternPalette: Equatable {
    var page: LanternRGBA
    var inkTitle: LanternRGBA
    var inkBody: LanternRGBA
    var inkMuted: LanternRGBA
    /// Terracotta for the unread dot and the star only. Contrast on the cream page is about 3:1, so it is never used for text.
    var accent: LanternRGBA
    var chipLabel: LanternRGBA
    var fieldFill: LanternRGBA
    var glassHighlight: LanternRGBA

    /// Derived from navy (primary text) at 10% opacity. Not a separate source swatch.
    var separator: LanternRGBA {
        LanternRGBA(red: inkTitle.red, green: inkTitle.green, blue: inkTitle.blue, alpha: 0.10)
    }

    /// Unread dot. Not the unread count, which is text.
    var unread: LanternRGBA { accent }
    /// Buttons, links, the selected tab, and the add-feed example URL.
    var primaryButton: LanternRGBA { inkTitle }
    var star: LanternRGBA { accent }
    /// Archive swipe. Navy, not terracotta.
    var archive: LanternRGBA { inkTitle }

    var opaqueSurface: LanternRGBA {
        LanternRGBA(red: page.red, green: page.green, blue: page.blue, alpha: 1)
    }

    var legacyShadow: LanternRGBA {
        LanternRGBA(red: inkTitle.red, green: inkTitle.green, blue: inkTitle.blue, alpha: 0.08)
    }

    /// Modern Museum source: page `#F9F5EB`, navy `#22356F`, terracotta `#C97B63`.
    /// Secondary `#58658E` is navy mixed 25% toward the page so it clears 4.5:1 (about 5.3:1). It is derived, not a source swatch.
    /// Chip labels use the page color so cream sits on the navy fill.
    static let light = LanternPalette(
        page: LanternRGBA(hex: 0xF9F5EB),
        inkTitle: LanternRGBA(hex: 0x22356F),
        inkBody: LanternRGBA(hex: 0x22356F),
        inkMuted: LanternRGBA(hex: 0x22356F).mixed(with: LanternRGBA(hex: 0xF9F5EB), amount: 0.25),
        accent: LanternRGBA(hex: 0xC97B63),
        chipLabel: LanternRGBA(hex: 0xF9F5EB),
        fieldFill: LanternRGBA(hex: 0xFFFFFF, alpha: 0.72),
        glassHighlight: LanternRGBA(hex: 0xFFFFFF, alpha: 0.72)
    )

    /// Derived dark variant, not from the Modern Museum source.
    /// Page `#0E1428` is a deep navy-black in the same family as `#22356F`.
    /// Primary text reuses the cream page color (about 16.8:1).
    /// Secondary text is that cream mixed 45% toward navy (`#989FB3`, about 6.9:1 on the dark page).
    /// Accent is terracotta mixed 20% toward cream (`#D3937E`), a slightly lifted mark color. It is still not used for text.
    /// Chip labels use the dark page so they sit on the cream fill.
    static let dark = LanternPalette(
        page: LanternRGBA(hex: 0x0E1428),
        inkTitle: light.page,
        inkBody: light.page,
        inkMuted: light.page.mixed(with: light.inkTitle, amount: 0.45),
        accent: light.accent.mixed(with: light.page, amount: 0.20),
        chipLabel: LanternRGBA(hex: 0x0E1428),
        fieldFill: LanternRGBA(red: light.page.red, green: light.page.green, blue: light.page.blue, alpha: 0.08),
        glassHighlight: LanternRGBA(red: light.page.red, green: light.page.green, blue: light.page.blue, alpha: 0.22)
    )

    static func forStyle(_ style: UIUserInterfaceStyle) -> LanternPalette {
        style == .dark ? dark : light
    }
}

enum LanternContrast {
    static func ratio(_ foreground: LanternRGBA, _ background: LanternRGBA) -> Double {
        let lighter = max(luminance(foreground), luminance(background))
        let darker = min(luminance(foreground), luminance(background))
        return (lighter + 0.05) / (darker + 0.05)
    }

    private static func luminance(_ color: LanternRGBA) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
    }
}

enum LanternColor {
    static let page = adaptive(\.page)
    static let inkTitle = adaptive(\.inkTitle)
    static let inkBody = adaptive(\.inkBody)
    static let inkMuted = adaptive(\.inkMuted)
    static let accent = adaptive(\.accent)
    static let unread = adaptive(\.unread)
    static let primaryButton = adaptive(\.primaryButton)
    static let star = adaptive(\.star)
    static let archive = adaptive(\.archive)
    static let separator = adaptive(\.separator)
    static let chipLabel = adaptive(\.chipLabel)
    static let opaqueSurface = adaptive(\.opaqueSurface)
    static let legacyShadow = adaptive(\.legacyShadow)
    static let fieldFill = adaptive(\.fieldFill)
    static let glassHighlight = adaptive(\.glassHighlight)

    static func uiColor(_ keyPath: KeyPath<LanternPalette, LanternRGBA>) -> UIColor {
        UIColor { traits in
            LanternPalette.forStyle(traits.userInterfaceStyle)[keyPath: keyPath].uiColor
        }
    }

    private static func adaptive(_ keyPath: KeyPath<LanternPalette, LanternRGBA>) -> Color {
        Color(uiColor: uiColor(keyPath))
    }
}

struct EditorialRule: View {
    var body: some View {
        Rectangle()
            .fill(LanternColor.separator)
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
                .font(LanternFont.label(15, relativeTo: .subheadline))
                .foregroundStyle(selected ? LanternColor.chipLabel : LanternColor.inkTitle)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background {
                    if selected {
                        Capsule(style: .continuous).fill(LanternColor.primaryButton)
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

/// Editorial page color. Light is the source paper; dark is the derived warm near-black.
struct LanternWash: View {
    var body: some View {
        LanternColor.page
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
                    .overlay(shape.strokeBorder(LanternColor.glassHighlight, lineWidth: 1))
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
            content.background(LanternColor.fieldFill, in: shape)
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
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .toolbarBackground(LanternColor.page, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(colorScheme, for: .navigationBar)
        } else {
            chrome(content)
        }
    }

    @ViewBuilder
    private func chrome(_ content: Content) -> some View {
        if #available(iOS 26, *) {
            content.toolbarColorScheme(colorScheme, for: .navigationBar)
        } else {
            content
                .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(colorScheme, for: .navigationBar)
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
            content.background(LanternColor.page.ignoresSafeArea())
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
            content.presentationBackground(LanternColor.page)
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
