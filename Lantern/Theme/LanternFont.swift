import SwiftUI
import UIKit

/// Cal Sans ships one weight, SemiBold. https://github.com/calcom/font — SIL OFL 1.1, `CalSans-OFL.txt`.
/// Do not add `.bold()`, `.fontWeight`, or a second face. Hierarchy is size, tracking, and ink color.
enum LanternFontName {
    static let calSansSemiBold = "CalSans-SemiBold"

    static let files = [
        "CalSans-SemiBold.ttf"
    ]

    static let licenseFiles = [
        "CalSans-OFL.txt"
    ]

    static let registered = [
        calSansSemiBold
    ]
}

enum LanternFont {
    static func displayRegular(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func displayMedium(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func displaySemibold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func body(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func label(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func byline(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        text(size, relativeTo: style)
    }

    static func text(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(LanternFontName.calSansSemiBold, size: size, relativeTo: style)
    }

    /// Navigation titles, bar buttons, tab labels, and the search field are UIKit chrome.
    /// `UIFontMetrics` matches the Dynamic Type scaling of `Font.custom(_:relativeTo:)`.
    /// Title attributes are set on the bar appearance proxy only. A full bar appearance would cover Liquid Glass.
    static func installAppearance() {
        let ink = LanternColor.uiColor(\.inkTitle)
        let large = scaled(34, style: .largeTitle)
        let inline = scaled(17, style: .headline)
        let bar = scaled(17, style: .body)
        let tab = scaled(10, style: .caption2)
        let search = scaled(17, style: .body)

        let navigation = UINavigationBar.appearance()
        navigation.largeTitleTextAttributes = [.font: large, .foregroundColor: ink]
        navigation.titleTextAttributes = [.font: inline, .foregroundColor: ink]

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

    private static func scaled(_ size: CGFloat, style: UIFont.TextStyle) -> UIFont {
        let base = UIFont(name: LanternFontName.calSansSemiBold, size: size) ?? .systemFont(ofSize: size)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: base)
    }
}
