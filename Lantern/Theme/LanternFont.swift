import SwiftUI
import UIKit

/// PostScript names for the bundled Cal Sans faces.
/// Cal Sans: https://github.com/calcom/font — SIL OFL 1.1, `CalSans-OFL.txt`.
enum LanternFontName {
    static let calSansRegular = "CalSans-Regular"
    static let calSansItalic = "CalSans-Italic"
    static let calSansMedium = "CalSans-Medium"
    static let calSansSemiBold = "CalSans-SemiBold"
    static let calSansBold = "CalSans-Bold"

    static let files = [
        "CalSans-Regular.ttf",
        "CalSans-Italic.ttf",
        "CalSans-Medium.ttf",
        "CalSans-SemiBold.ttf",
        "CalSans-Bold.ttf"
    ]

    static let licenseFiles = [
        "CalSans-OFL.txt"
    ]

    static let registered = [
        calSansRegular,
        calSansItalic,
        calSansMedium,
        calSansSemiBold,
        calSansBold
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
        .custom(LanternFontName.calSansRegular, size: size, relativeTo: style)
    }

    static func bodyItalic(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansItalic, size: size, relativeTo: style)
    }

    static func label(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansSemiBold, size: size, relativeTo: style)
    }

    static func byline(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansBold, size: size, relativeTo: style)
    }

    /// Navigation titles, bar buttons, tab labels, and the search field are UIKit chrome.
    /// `UIFontMetrics` matches the Dynamic Type scaling of `Font.custom(_:relativeTo:)`.
    /// Title attributes are set on the bar appearance proxy only. A full bar appearance would cover Liquid Glass.
    static func installAppearance() {
        let ink = LanternColor.uiColor(\.inkTitle)
        let large = scaled(LanternFontName.calSansMedium, size: 34, style: .largeTitle, fallback: .medium)
        let inline = scaled(LanternFontName.calSansMedium, size: 17, style: .headline, fallback: .medium)
        let bar = scaled(LanternFontName.calSansSemiBold, size: 17, style: .body, fallback: .semibold)
        let tab = scaled(LanternFontName.calSansSemiBold, size: 10, style: .caption2, fallback: .semibold)
        let search = scaled(LanternFontName.calSansRegular, size: 17, style: .body, fallback: .regular)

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

        let searchAttributes: [NSAttributedString.Key: Any] = [.font: search, .foregroundColor: ink]
        UISearchTextField.appearance().font = search
        UISearchTextField.appearance().defaultTextAttributes = searchAttributes
        let searchFields = UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self])
        searchFields.font = search
        searchFields.defaultTextAttributes = searchAttributes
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
