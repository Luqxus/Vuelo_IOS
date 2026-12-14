import XCTest

final class SettingsUITests: VueloUITestCase {
    private func openHome() {
        launch("locked")
        typePIN("123456")
        app.buttons["Settings"].tap()
    }

    func testOpeningTheScreensAndLoggingOut() {
        openHome()
        app.buttons.containing(.staticText, identifier: "Change PIN").firstMatch.tap()
        expect(app.staticTexts["Enter your new PIN"])
        typePIN("654321")
        expect(app.staticTexts["Confirm your new PIN"])
        typePIN("654321")

        app.buttons.containing(.staticText, identifier: "Account").firstMatch.tap()
        expect(app.textFields["Full name"])
        // Settings' own close button is behind this one.
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last?.tap()

        app.buttons["Log out"].firstMatch.tap()
        expect(app.staticTexts["Log out of Vuelo?"])
        // The system dialog lists its button twice.
        app.buttons["confirmLogOut"].firstMatch.tap()
        expect(app.buttons["Continue with email"])
    }

    func testChoosingALanguageChangesTheAppAndIsKept() {
        openHome()
        app.buttons.containing(.staticText, identifier: "Language").firstMatch.tap()
        app.buttons["Español"].tap()
        expect(app.staticTexts["Idioma del sistema"])
        app.swipeDown(velocity: .fast)
        expect(app.staticTexts["Ajustes"])

        app.terminate()
        launch("locked", keepState: true)
        expect(app.staticTexts["Hola de nuevo"])
        typePIN("123456")
        expect(app.staticTexts["TU PANEL ESTÁ VACÍO"])
    }

    func testTheBellSaysThereAreNoNotifications() {
        launch("locked")
        typePIN("123456")
        app.buttons["Notifications"].tap()
        expect(app.staticTexts["No notifications yet"])
    }
}
