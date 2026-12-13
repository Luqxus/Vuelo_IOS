import XCTest

final class HomeUITests: VueloUITestCase {
    func testATappedPassOpensWhereItIs() {
        launch("locked", passes: "sample")
        typePIN("123456")
        expectText("DEPARTURES")

        // Close the pass that starts open, so nothing above the tapped one changes.
        let first = app.buttons["pass-VL715"]
        first.tap()
        let second = app.buttons["pass-CZ234"]
        let settled = NSPredicate { _, _ in first.frame.height < 100 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)], timeout: 5), .completed)
        let closed = second.frame
        second.tap()

        let grown = NSPredicate { _, _ in second.frame.height > 300 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: grown, object: nil)], timeout: 5), .completed)
        XCTAssertEqual(second.frame.minY, closed.minY, accuracy: 2)
    }

    func testAddFlightOpensFromAnEmptyBoard() {
        launch("locked")
        typePIN("123456")
        app.buttons["Add your first pass"].tap()
        expectText("Upload your boarding pass")
        app.buttons["Scan pass"].tap()
        XCTAssertTrue(app.buttons["Upload a file instead"].waitForExistence(timeout: 5))
    }
}
