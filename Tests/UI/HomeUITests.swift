import XCTest

final class HomeUITests: VueloUITestCase {
    func testATappedPassOpensWhereItIs() {
        launch("locked", passes: "sample")
        typePIN("123456")
        expectText("DEPARTURES")

        // Close the pass that starts open, so nothing above the tapped one changes.
        let first = app.buttons["pass-VL715"]
        app.buttons["Close pass"].tap()
        let second = app.buttons["pass-CZ234"]
        let settled = NSPredicate { _, _ in first.frame.height < 100 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)], timeout: 5), .completed)
        let closed = second.frame
        second.tap()

        let grown = NSPredicate { _, _ in second.frame.height > 300 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: grown, object: nil)], timeout: 5), .completed)
        XCTAssertEqual(second.frame.minY, closed.minY, accuracy: 2)
    }

    func testAnAirportOnTheMapOpensItsWeather() {
        launch("locked", passes: "sample", flights: "sample")
        typePIN("123456")
        app.buttons["pass-VL715"].tap()
        app.buttons["Nerd stats"].tap()
        let departure = app.buttons["Weather at LHR"]
        expect(departure)
        attach("Map with weather")
        departure.tap()
        expectText("TAKE-OFF · LHR")
        expectText("Light rain")
        attach("Departure weather")
        app.swipeDown(velocity: .fast)
        let arrival = app.buttons["Weather at JFK"]
        expect(arrival)
        arrival.tap()
        expectText("LANDING · JFK")
        attach("Arrival weather")
    }

    private func attach(_ name: String) {
        // Let a sheet finish sliding before the picture is taken.
        _ = app.otherElements["settling"].waitForExistence(timeout: 1.5)
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    func testAddFlightOpensFromAnEmptyBoard() {
        launch("locked")
        typePIN("123456")
        app.buttons["Add your first pass"].tap()
        expectText("Upload your boarding pass")
        app.buttons["Scan pass"].tap()
        XCTAssertTrue(app.buttons["Scan barcode"].waitForExistence(timeout: 5))
    }
}
