import XCTest

final class RoadMuseUITests: XCTestCase {
    @MainActor func testEditSaveAndRelaunch() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["编辑精选主题，超跑时钟"].waitForExistence(timeout: 10))
        app.buttons["编辑精选主题，超跑时钟"].tap()
        XCTAssertTrue(app.buttons["CarPlay"].waitForExistence(timeout: 5))
        app.buttons["CarPlay"].tap()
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
}
