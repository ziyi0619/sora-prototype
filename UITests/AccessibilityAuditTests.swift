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

    // One audit per key board state, seeking to just after its shot.
    func testWalking() throws { try audit("3.1-walking", ["-demo", "walking", "-seek", "1.3"]) }
    func testWordsInSheet() throws { try audit("3.3-words-in-sheet", ["-demo", "walking", "-seek", "7.7"]) }
    func testEndWalkAsks() throws { try audit("3.5-end-walk-asks", ["-demo", "walking", "-seek", "13.7"]) }
    func testMidnight() throws { try audit("3.7-midnight", ["-demo", "midnight", "-seek", "1.3"]) }
    func testHomeBefore() throws { try audit("2.0-home-before", ["-demo", "home", "-seek", "1.3"]) }
    func testPick() throws { try audit("2.1-pick", ["-demo", "start", "-seek", "3.7"]) }
    func testOneMinuteOut() throws { try audit("1.1-one-minute-out", ["-demo", "arrival", "-seek", "1.3"]) }
    func testHomeSafe() throws { try audit("1.3-home-safe", ["-demo", "arrival", "-seek", "5.1"]) }
    func testReport() throws { try audit("14.2-report", ["-demo", "report", "-seek", "3.3"]) }
    func testFakeCallRow() throws { try audit("16.1-fake-call-row", ["-demo", "dating", "-seek", "1.3"]) }
    func testAlertSent() throws { try audit("4.4-alert-sent", ["-demo", "help", "-seek", "6.7"]) }
    func testFaceIDFailed() throws { try audit("4.5b-face-id-failed", ["-demo", "helpfail", "-seek", "5.5"]) }
    func testCheckInDue() throws { try audit("5.2-check-in-due", ["-demo", "checkin", "-seek", "3.9"]) }
    func testMissedCall() throws { try audit("6.2b-missed-call", ["-demo", "missed", "-seek", "8.3"]) }
    func testMomInvite() throws { try audit("M2.1-mom-invite", ["-demo", "mom-start", "-seek", "1.3"]) }
    func testMomHelp() throws { try audit("M4.1-mom-help", ["-demo", "mom-help", "-seek", "1.3"]) }
    func testMomMeiIsHome() throws { try audit("M1.2-mei-is-home", ["-demo", "mom-arrival", "-seek", "5.1"]) }
    func testLockScreenDue() throws { try audit("7.3-lock-screen-due", ["-demo", "lockscreen", "-seek", "5.9"]) }
    func testIslandDue() throws { try audit("7.9-island-due", ["-demo", "island", "-seek", "8.5"]) }
    func testHome() throws { try audit("9.1-home", ["-demo", "ana", "-seek", "1.3"]) }
    func testAnaWalk() throws { try audit("9.2-ana-walk", ["-demo", "ana", "-seek", "4.1"]) }
    func testNoSignal() throws { try audit("10.3-no-signal", ["-demo", "commute", "-seek", "7.9"]) }
    func testRemoveLia() throws { try audit("11.3-remove-lia", ["-demo", "circle", "-seek", "8.1"]) }
    func testHowSharingWorks() throws { try audit("11.5-how-sharing-works", ["-demo", "circle", "-seek", "12.9"]) }
}
