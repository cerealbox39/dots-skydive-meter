import XCTest
import Quota

final class QuotaTests: XCTestCase {
    func testWindows() {
        let result = Reading.weekly(["rateLimits":["primary":["windowDurationMins":300,"usedPercent":90.0],
            "secondary":["windowDurationMins":10080,"usedPercent":54.0,"resetsAt":123.0]]])
        XCTAssertEqual(result, Reading(left:46,reset:Date(timeIntervalSince1970:123)))
        XCTAssertNil(Reading.weekly(["windowDurationMins":300,"usedPercent":3.0]))
    }

    func testSession() {
        let event = #"{"type":"event_msg","payload":{"type":"token_count","rate_limits":{"primary":{"window_minutes":10080,"used_percent":105,"resets_at":888}}}}"#
        XCTAssertEqual(Reading.session(Data(event.utf8)), Reading(left:0,reset:Date(timeIntervalSince1970:888)))
        XCTAssertNil(Reading.session(Data(event.replacingOccurrences(of:"token_count",with:"message").utf8)))
    }

    func testBurn() {
        var history = History()
        let start = Date()
        history.record(60,at:start)
        history.record(60,at:start.addingTimeInterval(30))
        history.record(55,at:start.addingTimeInterval(60))
        XCTAssertEqual(history.minutes,11)
        history.record(100,at:start.addingTimeInterval(65))
        XCTAssertNil(history.minutes)
        XCTAssertEqual(history.drop,0)
    }
}
