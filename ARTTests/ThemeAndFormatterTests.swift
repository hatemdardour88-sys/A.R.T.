@testable import ART
import XCTest

final class ThemeAndFormatterTests: XCTestCase {
    func testTimeFormatter() {
        XCTAssertEqual(TimeFormatter.string(from: 0), "0:00")
        XCTAssertEqual(TimeFormatter.string(from: 65), "1:05")
        XCTAssertEqual(TimeFormatter.string(from: 3661), "1:01:01")
        XCTAssertEqual(TimeFormatter.string(from: -5), "0:00")
    }

    func testRepeatModeCycle() {
        XCTAssertEqual(RepeatMode.off.next, .all)
        XCTAssertEqual(RepeatMode.all.next, .one)
        XCTAssertEqual(RepeatMode.one.next, .off)
    }

    func testAppearanceModeColorSchemes() {
        XCTAssertNil(AppearanceMode.system.colorScheme)
        XCTAssertEqual(AppearanceMode.light.colorScheme, .light)
        XCTAssertEqual(AppearanceMode.dark.colorScheme, .dark)
    }

    func testColorThemeIconNames() {
        XCTAssertEqual(ARTColorTheme.defaultTheme.iconBaseName, "AppIcon")
        XCTAssertEqual(ARTColorTheme.red.iconBaseName, "AppIconRed")
        XCTAssertEqual(ARTColorTheme.blue.iconBaseName, "AppIconBlue")
        XCTAssertEqual(ARTColorTheme.green.iconBaseName, "AppIconGreen")
        XCTAssertEqual(ARTColorTheme.orange.iconBaseName, "AppIconOrange")
    }

    func testColorThemesPreserveLightAndDarkSurfaces() {
        let defaultLight = ARTPalette.forTheme(.defaultTheme, colorScheme: .light)
        let redLight = ARTPalette.forTheme(.red, colorScheme: .light)
        let defaultDark = ARTPalette.forTheme(.defaultTheme, colorScheme: .dark)
        let blueDark = ARTPalette.forTheme(.blue, colorScheme: .dark)

        XCTAssertEqual(defaultLight.background.hexString, redLight.background.hexString)
        XCTAssertEqual(defaultDark.background.hexString, blueDark.background.hexString)
        XCTAssertNotEqual(defaultLight.caramelAccent.hexString, redLight.caramelAccent.hexString)
        XCTAssertNotEqual(defaultDark.caramelAccent.hexString, blueDark.caramelAccent.hexString)
    }
}
