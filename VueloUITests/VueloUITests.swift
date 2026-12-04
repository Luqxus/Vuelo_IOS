import XCTest

@MainActor
final class VueloUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting"]
        app.launch()
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testWalletToDetailToEdit() {
        XCTAssert(app.staticTexts["2 Active flights"].waitForExistence(timeout: 10))
        shot("1-wallet")
        app.buttons.matching(identifier: "ticketCard").firstMatch.tap()
        XCTAssert(app.buttons["More"].waitForExistence(timeout: 5))
        shot("2-detail")
        app.buttons["More"].tap()
        app.buttons["Edit"].tap()
        XCTAssert(app.buttons["Save changes"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.textFields["From code"].isEnabled, "a barcode value can be edited")
        shot("3-edit")
        app.buttons["Save changes"].tap()
        XCTAssert(app.buttons["More"].waitForExistence(timeout: 5))
    }

    func testAddManuallyShowsWhatIsMissing() {
        app.buttons["addButton"].tap()
        XCTAssert(app.buttons["Upload pass"].waitForExistence(timeout: 5))
        shot("4-upload")
        app.buttons["Add manually"].tap()
        app.buttons["Save ticket"].tap()
        XCTAssert(app.staticTexts["formError"].waitForExistence(timeout: 5))
        shot("5-form")
    }
}
