import XCTest

final class RoadMuseUITests: XCTestCase {
    @MainActor func testEditSaveAndRelaunch() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["featured-template"].waitForExistence(timeout: 10))
        keepScreenshot(app, name: "Catalog")
        app.buttons["featured-template"].tap()
        XCTAssertTrue(app.buttons["CarPlay"].waitForExistence(timeout: 5))
        app.buttons["CarPlay"].tap()
        XCTAssertTrue(app.staticTexts["车载组件页 · 模拟背景移除"].exists)
        app.buttons["玻璃"].tap()
        XCTAssertTrue(app.staticTexts["主屏幕 · 模拟系统透明外观"].exists)
        keepScreenshot(app, name: "Editor-Glass")
        app.buttons["着色"].tap()
        XCTAssertTrue(app.staticTexts["主屏幕 · 模拟系统统一着色"].exists)
        app.buttons["保存并使用"].tap()
        XCTAssertTrue(app.buttons["编辑作品"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        app.buttons["我的作品"].tap()
        XCTAssertTrue(app.buttons["编辑作品"].waitForExistence(timeout: 5))
        app.buttons["提示音"].tap()
        app.buttons["断开"].tap()
        XCTAssertTrue(app.buttons["试听车门落锁"].exists)
        app.buttons["到家"].tap()
        XCTAssertTrue(app.buttons["试听点火开关"].exists)
    }

    @MainActor func testStyleAndPurposeFilters() {
        let app = XCUIApplication()
        app.launch()
        let sweet = app.buttons["theme-sweet"]
        XCTAssertTrue(sweet.waitForExistence(timeout: 8))
        sweet.tap()
        XCTAssertTrue(app.buttons["template-berry"].exists)
        XCTAssertTrue(app.buttons["template-cloud"].exists)
        XCTAssertFalse(app.buttons["template-pulse"].exists)

        app.buttons["purpose-filter"].tap()
        app.buttons["日历"].tap()
        XCTAssertTrue(app.buttons["template-berry"].exists)
        XCTAssertFalse(app.buttons["template-cloud"].exists)

        app.buttons["模板玻璃预览"].tap()
        XCTAssertEqual(app.buttons["模板玻璃预览"].value as? String, "玻璃")
        app.buttons["template-berry"].tap()
        XCTAssertTrue(app.buttons["日历"].exists)
        app.buttons["倒数"].tap()
        app.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "目标日期").firstMatch.exists)
    }

    @MainActor private func keepScreenshot(_ app: XCUIApplication, name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
