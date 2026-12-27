import XCTest

final class ShufflePlaybackUITests: XCTestCase {
    @MainActor
    func testShuffleToggleAndRealQueueWithLocalTracks() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-SabiqueShuffleUITest"]
        app.launch()
        defer { app.terminate() }

        let shuffle = app.buttons["shufflePlaybackButton"]
        let play = app.buttons["medleyPlayPauseButton"]
        let next = app.buttons["medleyNextButton"]
        XCTAssertTrue(shuffle.waitForExistence(timeout: 20))
        XCTAssertFalse(shuffle.isSelected)
        shuffle.tap()
        XCTAssertTrue(shuffle.isSelected)
        play.tap()
        XCTAssertTrue(next.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        let names = ["Alpha", "Bravo", "Charlie"]
        var heard: [String] = []
        for index in 0..<4 {
            if index > 0 { next.tap() }
            let title = try XCTUnwrap(play.value as? String)
            XCTAssertTrue(names.contains(title))
            XCTAssertNotEqual(heard.last, title)
            heard.append(title)
        }
        XCTAssertEqual(Set(heard.prefix(3)), Set(names))
        XCTAssertEqual(heard.first, heard.last)
        shuffle.tap()
        XCTAssertFalse(shuffle.isSelected)
        XCTAssertEqual(play.value as? String, heard.last)
        let savedIndex = try XCTUnwrap(names.firstIndex(of: heard[3]))
        next.tap()
        XCTAssertEqual(play.value as? String, names[(savedIndex + 1) % 3])
    }
}
