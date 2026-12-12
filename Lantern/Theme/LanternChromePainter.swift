import SwiftUI
import UIKit

/// Large screen title drawn in navy. The system large title stays black on iOS 26, so screens use this instead.
struct LanternLargeTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(LanternFont.text(34, relativeTo: .largeTitle))
            .foregroundStyle(LanternColor.inkTitle)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// iOS 26 draws large titles and the glass tab glyphs itself, and ignores the appearance proxy's ink color.
/// This painter writes navy onto the live bars after SwiftUI lays them out, without adding a background.
struct LanternChromePainter: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Painter {
        Painter()
    }

    func updateUIViewController(_ painter: Painter, context: Context) {
        painter.paint()
    }

    final class Painter: UIViewController {
        private var displayLink: CADisplayLink?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
            view.backgroundColor = .clear
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard displayLink == nil else { return }
            let link = CADisplayLink(target: self, selector: #selector(paint))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            paint()
        }

        deinit {
            displayLink?.invalidate()
        }

        @objc func paint() {
            guard let window = view.window else { return }
            let ink = LanternColor.uiColor(\.inkTitle).resolvedColor(with: traitCollection)
            let muted = LanternColor.uiColor(\.inkMuted).resolvedColor(with: traitCollection)
            visit(window, ink: ink, muted: muted)
        }

        private func visit(_ view: UIView, ink: UIColor, muted: UIColor) {
            if let bar = view as? UINavigationBar {
                apply(bar, ink: ink)
            }
            if let tab = view as? UITabBar {
                tab.tintColor = ink
                tab.unselectedItemTintColor = ink
            }
            if let label = view as? UILabel, shouldPaint(label) {
                label.textColor = ink
                if let text = label.attributedText, text.length > 0 {
                    let colored = NSMutableAttributedString(attributedString: text)
                    colored.addAttribute(.foregroundColor, value: ink, range: NSRange(location: 0, length: colored.length))
                    label.attributedText = colored
                }
            }
            if let button = view as? UIButton {
                let name = (button.accessibilityLabel ?? "").lowercased()
                if name.contains("search") || name == "feeds" || name == "starred" {
                    button.tintColor = ink
                    button.setTitleColor(ink, for: .normal)
                    if let image = button.image(for: .normal) {
                        button.setImage(image.withRenderingMode(.alwaysTemplate), for: .normal)
                    }
                }
            }
            if let image = view as? UIImageView, isChromeGlyph(image) {
                image.image = image.image?.withRenderingMode(.alwaysTemplate)
                image.tintColor = ink
            }
            if let field = view as? UITextField {
                field.tintColor = ink
                field.textColor = ink
                if let placeholder = field.placeholder, !placeholder.isEmpty {
                    let font = field.font ?? UIFont(name: LanternFontName.calSansSemiBold, size: 17) ?? .systemFont(ofSize: 17)
                    field.attributedPlaceholder = NSAttributedString(
                        string: placeholder,
                        attributes: [.foregroundColor: muted, .font: font]
                    )
                }
            }
            for subview in view.subviews {
                visit(subview, ink: ink, muted: muted)
            }
        }

        private func apply(_ bar: UINavigationBar, ink: UIColor) {
            let largeBase = UIFont(name: LanternFontName.calSansSemiBold, size: 34) ?? .systemFont(ofSize: 34)
            let inlineBase = UIFont(name: LanternFontName.calSansSemiBold, size: 17) ?? .systemFont(ofSize: 17)
            let large = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: largeBase)
            let inline = UIFontMetrics(forTextStyle: .headline).scaledFont(for: inlineBase)
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.largeTitleTextAttributes = [.font: large, .foregroundColor: ink]
            appearance.titleTextAttributes = [.font: inline, .foregroundColor: ink]
            bar.standardAppearance = appearance
            bar.scrollEdgeAppearance = appearance
            bar.compactAppearance = appearance
            bar.compactScrollEdgeAppearance = appearance
            bar.tintColor = ink
        }

        private func shouldPaint(_ label: UILabel) -> Bool {
            if label.font.pointSize >= 26 { return true }
            var ancestor: UIView? = label.superview
            while let current = ancestor {
                if current is UINavigationBar || current is UITabBar { return true }
                ancestor = current.superview
            }
            return false
        }

        private func isChromeGlyph(_ image: UIImageView) -> Bool {
            var ancestor: UIView? = image
            while let current = ancestor {
                if current is UITabBar { return true }
                let name = (current.accessibilityLabel ?? "").lowercased()
                if name.contains("search") || name == "feeds" || name == "starred" { return true }
                ancestor = current.superview
            }
            let name = ancestorName(image)
            if name.contains("star") || name.contains("archive") { return false }
            guard let window = image.window else { return false }
            let frame = image.convert(image.bounds, to: window)
            let small = frame.width < 44 && frame.height < 44 && frame.width > 4
            let searchCorner = frame.midX > window.bounds.width * 0.68 && frame.midY > window.bounds.height * 0.84
            return small && searchCorner
        }

        private func ancestorName(_ view: UIView) -> String {
            var ancestor: UIView? = view
            var names: [String] = []
            while let current = ancestor {
                if let label = current.accessibilityLabel, !label.isEmpty {
                    names.append(label.lowercased())
                }
                ancestor = current.superview
            }
            return names.joined(separator: " ")
        }
    }
}
