import XCTest

/// The flight screens from end to end, without a server. The barcode is really read from a scanned pass.
final class AddFlightUITests: VueloUITestCase {
    func testAnUploadedPassIsCheckedSavedAndKept() throws {
        launch("locked", upload: try Self.boardingPass())
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")

        addSampleFlight()

        expectText("DEPARTURES")
        expectText("1 pass")
        XCTAssertTrue(app.buttons["pass-FA351"].waitForExistence(timeout: 10))

        launch(keepState: true)
        typePIN("123456")
        XCTAssertTrue(app.buttons["pass-FA351"].waitForExistence(timeout: 10), "The pass was not kept")
    }

    func testSavingWithoutTheTimesAsksForThem() throws {
        launch("locked", upload: try Self.boardingPass())
        typePIN("123456")
        app.buttons["Add your first pass"].tap()
        app.buttons["Upload pass"].tap()
        expectText("Pass read. Fill in what is marked in coral.")

        let save = app.buttons["Save flight"]
        for _ in 0..<4 where !save.isHittable { app.swipeUp() }
        save.tap()

        expectText("Enter the departure and arrival times, such as 09:15.")
    }

    func testAPictureWithoutABarcodeSaysNoPass() {
        launch("locked", upload: "blank")
        typePIN("123456")
        app.buttons["Add your first pass"].tap()
        app.buttons["Upload pass"].tap()

        XCTAssertTrue(app.buttons["Upload another file"].waitForExistence(timeout: 15))
    }
}
