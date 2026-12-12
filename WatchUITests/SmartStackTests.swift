import XCTest

/// Opens the Smart Stack from the watch face, so the recorder can capture the iPhone's Live
/// Activity there (direction B, board B10). The recorder takes the pictures while this waits.
final class SmartStackTests: XCTestCase {
    func testOpenSmartStack() throws {
        // The watch is on its face already; pressing the crown would open the app grid instead.
        sleep(3)
        // Turning the Digital Crown from the watch face opens the Smart Stack. Try one way, then,
        // after the recorder's pictures, the other way.
        XCUIDevice.shared.rotateDigitalCrown(delta: -1.0)
        sleep(12)
        let first = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        first.name = "after crown -1"
        first.lifetime = .keepAlways
        add(first)
        XCUIDevice.shared.rotateDigitalCrown(delta: 2.0)
        sleep(12)
        let second = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        second.name = "after crown +2"
        second.lifetime = .keepAlways
        add(second)
    }
}
