import XCTest

final class TicketUITests: VueloUITestCase {
    func testWalletToDetailToEdit() {
        launch("ready")
        expectText("2 Active flights")
        app.buttons.matching(identifier: "ticketCard").firstMatch.tap()
        expect(app.buttons["More"])
        app.buttons["More"].tap()
        app.buttons["Edit"].tap()
        expect(app.buttons["Save changes"])
        XCTAssertFalse(app.textFields["From code"].isEnabled, "a barcode value can be edited")
        app.buttons["Save changes"].tap()
        expect(app.buttons["More"])
    }

    func testAddManuallyShowsWhatIsMissing() {
        launch("ready")
        app.buttons["addButton"].tap()
        expect(app.buttons["Upload pass"])
        app.buttons["Add manually"].tap()
        app.buttons["Save ticket"].tap()
        expect(app.staticTexts["formError"])
    }

    /// The lock screen must not be left underneath a screen that was open over the wallet.
    func testLockingClosesAnOpenTicketForm() {
        launch("ready")
        app.buttons["addButton"].tap()
        expect(app.buttons["Upload pass"])
        XCUIDevice.shared.press(.home)
        app.activate()
        expectText("Welcome back")
        XCTAssertTrue(app.buttons["Upload pass"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["1"].isHittable)
        typePIN("123456")
        expectText("2 Active flights")
    }
}
