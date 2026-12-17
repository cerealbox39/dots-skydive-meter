import XCTest
import Quota

final class FlightTests: XCTestCase {
    func testBurstDuringFlight() {
        var f = Flights()
        f.update(98,at: 0)
        f.update(95,at: 1)
        XCTAssertEqual(f.queue.map { $0.jumps.count },[4,1])
        let first = f.queue[0]
        XCTAssertEqual(first.jumps[1]-first.jumps[0],0.62,accuracy: 0.001)
        XCTAssertEqual(f.queue[1].arrival,first.departure)
        XCTAssertEqual(f.frame(at: first.lastLanding+0.2,width: 1600,height: 960)
            .filter { $0.asset.hasPrefix("dot") }.map { $0.asset },["dot0","dot1","dot2","dot3"])
        XCTAssertEqual(f.frame(at: 60,width: 1600,height: 960).filter { $0.asset.hasPrefix("dot") }.count,1)
        XCTAssertFalse(f.animating(at:60))
    }

    func testResetAndDepletion() {
        var f = Flights()
        f.update(3,at: 0,fresh: true)
        XCTAssertTrue(f.queue.isEmpty)
        f.update(0,at: 2)
        XCTAssertEqual(f.queue[0].jumps.count,3)
        XCTAssertEqual(f.frame(at: 30,width: 1600,height: 960).count,4)
        f.update(100,at: 31,fresh: true)
        XCTAssertTrue(f.frame(at: 32,width: 1600,height: 960).isEmpty)
        f.update(90,at: 34)
        f.update(100,at: 35,fresh: true)
        XCTAssertTrue(f.queue.isEmpty)
    }

    func testPauseAndResume() {
        var f = Flights()
        f.update(64,at: 0,fresh: true)
        f.update(63,at: 1)
        f.update(63,at: 25)
        XCTAssertEqual(f.queue[0].jumps.count,1)
        XCTAssertTrue(f.frame(at: 3.5,width: 1600,height: 960).contains { $0.asset == "wing" })
        XCTAssertFalse(f.frame(at: 3.5,width: 1600,height: 960,reduced:true).contains { $0.asset == "wing" })
        f.update(60,at: 90)
        XCTAssertEqual(f.queue[0].jumps[1],90)
        XCTAssertTrue(f.frame(at: 100,width: 1600,height: 960).isEmpty)
    }
}
