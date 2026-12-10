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

    func testAppIconChoices() {
        XCTAssertNil(AppIconChoice.light.alternateIconName)
        XCTAssertEqual(AppIconChoice.dark.alternateIconName, "AppIconDark")
    }
}
