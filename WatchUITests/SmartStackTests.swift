import XCTest

/// Opens the Smart Stack from the watch face, so the recorder can capture the iPhone's Live
/// Activity there (direction B, board B10). The recorder takes the pictures while this waits.
final class SmartStackTests: XCTestCase {
    func testOpenSmartStack() throws {
        XCUIDevice.shared.press(.home)
        sleep(3)
        // Turning the Digital Crown up from the watch face opens the Smart Stack.
        XCUIDevice.shared.rotateDigitalCrown(delta: 1.0)
        sleep(12)
        let up = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        up.name = "after crown +1"
        up.lifetime = .keepAlways
        add(up)
        // If that went the wrong way, try the other way.
        XCUIDevice.shared.rotateDigitalCrown(delta: -2.0)
        sleep(12)
        let down = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        down.name = "after crown -2"
        down.lifetime = .keepAlways
        add(down)
    }
}
