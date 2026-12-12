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
    /// Title colors are written onto every bar appearance, including the scroll-edge one iOS 26 uses for large titles.
    /// The appearances stay transparent so they do not paint over Liquid Glass.
    static func installAppearance() {
        let ink = LanternColor.uiColor(\.inkTitle)
        let large = scaled(34, style: .largeTitle)
        let inline = scaled(17, style: .headline)
        let bar = scaled(17, style: .body)
        let tab = scaled(10, style: .caption2)
        let search = scaled(17, style: .body)

        let titleAttributes: [NSAttributedString.Key: Any] = [.font: inline, .foregroundColor: ink]
        let largeAttributes: [NSAttributedString.Key: Any] = [.font: large, .foregroundColor: ink]
        let navigationAppearance = UINavigationBarAppearance()
        navigationAppearance.configureWithTransparentBackground()
        navigationAppearance.titleTextAttributes = titleAttributes
        navigationAppearance.largeTitleTextAttributes = largeAttributes

        let navigation = UINavigationBar.appearance()
        navigation.standardAppearance = navigationAppearance
        navigation.compactAppearance = navigationAppearance
        navigation.scrollEdgeAppearance = navigationAppearance
        navigation.compactScrollEdgeAppearance = navigationAppearance
        navigation.titleTextAttributes = titleAttributes
        navigation.largeTitleTextAttributes = largeAttributes
        navigation.tintColor = ink

        let barAttributes: [NSAttributedString.Key: Any] = [.font: bar, .foregroundColor: ink]
        let items = UIBarButtonItem.appearance()
        items.setTitleTextAttributes(barAttributes, for: .normal)
        items.setTitleTextAttributes(barAttributes, for: .highlighted)
        items.tintColor = ink

        let tabAttributes: [NSAttributedString.Key: Any] = [.font: tab, .foregroundColor: ink]
        let tabItem = UITabBarItemAppearance()
        tabItem.normal.titleTextAttributes = tabAttributes
        tabItem.selected.titleTextAttributes = tabAttributes
        tabItem.normal.iconColor = ink
        tabItem.selected.iconColor = ink
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.stackedLayoutAppearance = tabItem
        tabAppearance.inlineLayoutAppearance = tabItem
        tabAppearance.compactInlineLayoutAppearance = tabItem
        let tabBar = UITabBar.appearance()
        tabBar.standardAppearance = tabAppearance
        tabBar.scrollEdgeAppearance = tabAppearance
        tabBar.tintColor = ink
        tabBar.unselectedItemTintColor = ink
        UIImageView.appearance(whenContainedInInstancesOf: [UITabBar.self]).tintColor = ink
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
