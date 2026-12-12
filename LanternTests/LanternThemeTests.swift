import UIKit
import XCTest
@testable import Lantern

final class LanternThemeTests: XCTestCase {
    func testLightPaletteMatchesModernMuseum() {
        let light = LanternPalette.light
        let white = LanternRGBA(hex: 0xFFFFFF)
        let navy = LanternRGBA(hex: 0x22356F)
        XCTAssertEqual(light.page.hex, 0xFFFFFF)
        XCTAssertEqual(light.inkTitle.hex, 0x22356F)
        XCTAssertEqual(light.inkBody.hex, 0x22356F)
        XCTAssertEqual(light.inkMuted, navy.mixed(with: white, amount: 0.25))
        XCTAssertEqual(light.inkMuted.hex, 0x596893)
        XCTAssertEqual(light.accent.hex, 0xC97B63)
        XCTAssertEqual(light.chipLabel.hex, 0xFFFFFF)
        XCTAssertEqual(light.fieldFill.hex, 0xEDEFF3)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(light.inkTitle, light.page), 7)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(light.inkMuted, light.page), 4.5)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(light.chipLabel, light.primaryButton), 4.5)
        XCTAssertLessThan(LanternContrast.ratio(light.accent, light.page), 4.5)
    }

    func testSeparatorIsPrimaryTextAtTenPercent() {
        for palette in [LanternPalette.light, LanternPalette.dark] {
            XCTAssertEqual(palette.separator.red, palette.inkTitle.red, accuracy: 0.0001)
            XCTAssertEqual(palette.separator.green, palette.inkTitle.green, accuracy: 0.0001)
            XCTAssertEqual(palette.separator.blue, palette.inkTitle.blue, accuracy: 0.0001)
            XCTAssertEqual(palette.separator.alpha, 0.10, accuracy: 0.0001)
        }
    }

    func testTerracottaIsOnlyTheUnreadDotAndStar() {
        for palette in [LanternPalette.light, LanternPalette.dark] {
            XCTAssertEqual(palette.unread, palette.accent)
            XCTAssertEqual(palette.star, palette.accent)
            XCTAssertEqual(palette.primaryButton, palette.inkTitle)
            XCTAssertEqual(palette.archive, palette.inkTitle)
            XCTAssertNotEqual(palette.primaryButton, palette.accent)
        }
        XCTAssertEqual(LanternPalette.light.primaryButton.hex, 0x22356F)
    }

    func testDarkPaletteIsDerivedAndReadable() {
        let light = LanternPalette.light
        let dark = LanternPalette.dark
        let cream = LanternRGBA(hex: 0xF9F5EB)
        let navy = LanternRGBA(hex: 0x22356F)
        XCTAssertEqual(dark.page.hex, 0x0E1428)
        XCTAssertEqual(dark.inkTitle.hex, 0xF9F5EB)
        XCTAssertEqual(dark.inkBody.hex, 0xF9F5EB)
        XCTAssertEqual(dark.inkMuted, cream.mixed(with: navy, amount: 0.45))
        XCTAssertEqual(dark.accent, LanternRGBA(hex: 0xC97B63).mixed(with: cream, amount: 0.20))
        XCTAssertEqual(dark.inkMuted.hex, 0x989FB3)
        XCTAssertEqual(dark.accent.hex, 0xD3937E)
        XCTAssertEqual(dark.chipLabel, dark.page)
        XCTAssertNotEqual(dark.inkTitle, light.page)
        XCTAssertNotEqual(dark.page, light.page)
        XCTAssertNotEqual(dark.accent, light.accent)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(dark.inkTitle, dark.page), 7)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(dark.inkMuted, dark.page), 4.5)
        XCTAssertGreaterThanOrEqual(LanternContrast.ratio(dark.chipLabel, dark.primaryButton), 4.5)
    }

    func testDynamicColorsFollowTheInterfaceStyle() {
        assertResolved(\.page, style: .light, equals: LanternPalette.light.page)
        assertResolved(\.page, style: .dark, equals: LanternPalette.dark.page)
        assertResolved(\.inkTitle, style: .light, equals: LanternPalette.light.inkTitle)
        assertResolved(\.inkTitle, style: .dark, equals: LanternPalette.dark.inkTitle)
        assertResolved(\.accent, style: .light, equals: LanternPalette.light.accent)
        assertResolved(\.accent, style: .dark, equals: LanternPalette.dark.accent)
        assertResolved(\.separator, style: .light, equals: LanternPalette.light.separator)
        assertResolved(\.separator, style: .dark, equals: LanternPalette.dark.separator)
    }

    func testBundledFontsRegister() {
        for name in LanternFontName.registered {
            XCTAssertNotNil(UIFont(name: name, size: 17), name)
        }
        for name in [
            "Inter-Regular", "Inter-Italic", "Inter-SemiBold", "Inter-Bold",
            "CalSans-Regular", "CalSans-Italic", "CalSans-Medium", "CalSans-Bold"
        ] {
            XCTAssertNil(UIFont(name: name, size: 17), name)
        }
    }

    func testFontLicensesAreSILOpenFont() throws {
        for name in LanternFontName.licenseFiles {
            let stem = (name as NSString).deletingPathExtension
            let url = try XCTUnwrap(Bundle.main.url(forResource: stem, withExtension: "txt"), name)
            let text = try String(contentsOf: url, encoding: .utf8)
            XCTAssertTrue(text.contains("SIL Open Font License"), name)
            XCTAssertTrue(text.contains("Version 1.1"), name)
        }
    }

    private func assertResolved(
        _ keyPath: KeyPath<LanternPalette, LanternRGBA>,
        style: UIUserInterfaceStyle,
        equals expected: LanternRGBA,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let color = LanternColor.uiColor(keyPath).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(color.getRed(&red, green: &green, blue: &blue, alpha: &alpha), file: file, line: line)
        XCTAssertEqual(Double(red), expected.red, accuracy: 0.004, file: file, line: line)
        XCTAssertEqual(Double(green), expected.green, accuracy: 0.004, file: file, line: line)
        XCTAssertEqual(Double(blue), expected.blue, accuracy: 0.004, file: file, line: line)
        XCTAssertEqual(Double(alpha), expected.alpha, accuracy: 0.004, file: file, line: line)
    }
}
