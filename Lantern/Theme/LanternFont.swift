import SwiftUI
import UIKit

/// PostScript names for the bundled faces.
/// Cal Sans (headings and titles): https://github.com/calcom/font — SIL OFL 1.1, `CalSans-OFL.txt`.
/// Inter (body, bylines, labels): https://github.com/rsms/inter — SIL OFL 1.1, `Inter-OFL.txt`.
enum LanternFontName {
    static let calSansRegular = "CalSans-Regular"
    static let calSansMedium = "CalSans-Medium"
    static let calSansSemiBold = "CalSans-SemiBold"
    static let interRegular = "Inter-Regular"
    static let interItalic = "Inter-Italic"
    static let interSemiBold = "Inter-SemiBold"
    static let interBold = "Inter-Bold"

    static let files = [
        "CalSans-Regular.ttf",
        "CalSans-Medium.ttf",
        "CalSans-SemiBold.ttf",
        "Inter-Regular.ttf",
        "Inter-Italic.ttf",
        "Inter-SemiBold.ttf",
        "Inter-Bold.ttf"
    ]

    static let licenseFiles = [
        "CalSans-OFL.txt",
        "Inter-OFL.txt"
    ]

    static let registered = [
        calSansRegular,
        calSansMedium,
        calSansSemiBold,
        interRegular,
        interItalic,
        interSemiBold,
        interBold
    ]
}

enum LanternFont {
    static func displayRegular(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansRegular, size: size, relativeTo: style)
    }

    static func displayMedium(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansMedium, size: size, relativeTo: style)
    }

    static func displaySemibold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansSemiBold, size: size, relativeTo: style)
    }

    static func body(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.interRegular, size: size, relativeTo: style)
    }

    static func bodyItalic(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.interItalic, size: size, relativeTo: style)
    }

    static func label(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.interSemiBold, size: size, relativeTo: style)
    }

    static func byline(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.interBold, size: size, relativeTo: style)
    }

    /// Navigation titles and tab labels are UIKit chrome. `UIFontMetrics` is the same Dynamic Type scaling `Font.custom(_:relativeTo:)` uses for SwiftUI text.
    static func installAppearance() {
        let ink = LanternColor.uiColor(\.inkTitle)
        let large = scaled(LanternFontName.calSansMedium, size: 34, style: .largeTitle, fallback: .medium)
        let inline = scaled(LanternFontName.calSansMedium, size: 17, style: .headline, fallback: .medium)
        let bar = scaled(LanternFontName.interSemiBold, size: 17, style: .body, fallback: .semibold)
        let tab = scaled(LanternFontName.interSemiBold, size: 10, style: .caption2, fallback: .semibold)

        let navigation = UINavigationBar.appearance()
        navigation.titleTextAttributes = [.font: inline, .foregroundColor: ink]
        navigation.largeTitleTextAttributes = [.font: large, .foregroundColor: ink]

        let barAttributes: [NSAttributedString.Key: Any] = [.font: bar]
        let items = UIBarButtonItem.appearance()
        items.setTitleTextAttributes(barAttributes, for: .normal)
        items.setTitleTextAttributes(barAttributes, for: .highlighted)

        let tabAttributes: [NSAttributedString.Key: Any] = [.font: tab]
        let tabs = UITabBarItem.appearance()
        tabs.setTitleTextAttributes(tabAttributes, for: .normal)
        tabs.setTitleTextAttributes(tabAttributes, for: .selected)
    }

    private static func scaled(
        _ name: String,
        size: CGFloat,
        style: UIFont.TextStyle,
        fallback: UIFont.Weight
    ) -> UIFont {
        let base = UIFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: fallback)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: base)
    }
}
