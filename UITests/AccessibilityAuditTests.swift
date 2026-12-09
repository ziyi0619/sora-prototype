import XCTest

/// Runs Apple's accessibility audit on each key screen. Every issue is printed on a line that
/// starts with "AUDIT", which CI collects into accessibility/audit.txt.
@MainActor
final class AccessibilityAuditTests: XCTestCase {
    private func audit(_ name: String, _ arguments: [String]) throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        // Let the sheet settle and the map draw.
        _ = app.wait(for: .runningForeground, timeout: 10)
        Thread.sleep(forTimeInterval: 4)

        var issues: [String] = []
        // The audit sometimes runs out of time on a busy runner; try once more before failing.
        for attempt in 1...2 {
            do {
                issues = []
                try runAudit(app, name, &issues)
                break
            } catch let error as NSError where error.code == -56 && attempt == 1 {
                print("AUDIT \(name) | retry | audit ran out of time, trying again")
                Thread.sleep(forTimeInterval: 3)
            }
        }
        print("AUDIT \(name) | total | \(issues.count) issue(s)")
        let attachment = XCTAttachment(string: issues.isEmpty ? "No issues" : issues.joined(separator: "\n"))
        attachment.name = "audit-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.terminate()
        XCTAssertTrue(issues.isEmpty, "\(issues.count) accessibility issue(s) on \(name)")
    }

    private func runAudit(_ app: XCUIApplication, _ name: String, _ issues: inout [String]) throws {
        var found: [String] = []
        defer { issues = found }
        try app.performAccessibilityAudit(for: .all) { issue in
            let label = issue.element?.label ?? ""
            let frame = issue.element.map { el in
                let f = el.frame
                return String(format: "x %.0f y %.0f w %.0f h %.0f", f.minX, f.minY, f.width, f.height)
            } ?? "no frame"
            let element = issue.element.map { "element type \($0.elementType.rawValue), label \"\($0.label)\", \(frame)" } ?? "no element"
            // MapKit's own "Legal" link is Apple's control; its size isn't ours to change.
            if label == "Legal" && issue.auditType.contains(.hitRegion) {
                print("AUDIT \(name) | ignored | MapKit's Legal link is smaller than 44 pt | \(element)")
                return true
            }
            let line = "AUDIT \(name) | \(Self.typeName(issue.auditType)) | \(issue.compactDescription) | \(element) | \(issue.detailedDescription)"
            found.append(line)
            print(line)
            return true // keep going; the assertion reports the count
        }
    }

    private static func typeName(_ type: XCUIAccessibilityAuditType) -> String {
        let names: [(XCUIAccessibilityAuditType, String)] = [
            (.contrast, "contrast"),
            (.elementDetection, "element detection"),
            (.hitRegion, "hit region"),
            (.sufficientElementDescription, "element description"),
            (.dynamicType, "dynamic type"),
            (.textClipped, "text clipped"),
            (.trait, "trait"),
        ]
        let found = names.filter { type.contains($0.0) }.map { $0.1 }
        return found.isEmpty ? "type \(type.rawValue)" : found.joined(separator: ", ")
    }

    func testWalkerWalking() throws { try audit("walker-walking", ["-demo", "walker", "-seek", "2.6"]) }
    func testWalkerCheckInDue() throws { try audit("walker-check-in-due", ["-demo", "walker", "-seek", "9.7"]) }
    func testWalkerMissed() throws { try audit("walker-missed", ["-demo", "walker", "-seek", "18.8"]) }
    func testWalkerHomeSafe() throws { try audit("walker-home-safe", ["-demo", "walker", "-seek", "42.4"]) }
    func testHelpDelivered() throws { try audit("help-delivered", ["-demo", "help", "-seek", "8.6"]) }
    func testHelpCouldntSend() throws { try audit("help-couldnt-send", ["-demo", "helpfail", "-seek", "7.6"]) }
    func testMissedTwoMinutes() throws { try audit("missed-two-minutes", ["-demo", "missed", "-seek", "14.6"]) }
    func testMomLockScreen() throws { try audit("mom-lock-screen", ["-demo", "mom", "-seek", "3.8"]) }
    func testMomMeiIsHome() throws { try audit("mom-mei-is-home", ["-demo", "mom", "-seek", "22"]) }
    func testFriendWatchingAna() throws { try audit("friend-watching-ana", ["-demo", "friend", "-seek", "1.5"]) }
}
