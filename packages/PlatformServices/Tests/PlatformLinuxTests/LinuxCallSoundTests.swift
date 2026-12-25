import Foundation
import PlatformLinux
import PlatformServices
import XCTest

final class LinuxCallSoundTests: XCTestCase {
    func testTheHostMapsStatusCodesAllocatesDistinctIDsAndClosesIdempotently() throws {
        var served = false
        var openStatus: Int32 = 0
        var openedIDs: [UInt32] = []
        var closedIDs: [UInt32] = []
        var reads: [[Float]?] = [[0.25, -0.5, 0.75, -0.25], [], nil]

        let host = LinuxCallSoundHost(
            served: { served },
            open: { id in
                openedIDs.append(id)
                return openStatus
            },
            read: { _, buffer, _ in
                guard !reads.isEmpty, let next = reads.removeFirst() else { return -1 }
                for (index, sample) in next.enumerated() { buffer[index] = sample }
                return next.count / 2
            },
            close: { closedIDs.append($0) }
        )

        XCTAssertFalse(host.isServed)
        served = true
        XCTAssertTrue(host.isServed)

        openStatus = 1
        XCTAssertThrowsError(try host.open()) {
            XCTAssertEqual($0 as? PlatformCallSoundError, .coreAudio("listen to the sound of this app", 1))
        }
        XCTAssertEqual(closedIDs, openedIDs)

        openStatus = 0
        let first = try host.open()
        let second = try host.open()
        XCTAssertEqual(openedIDs.count, 3)
        XCTAssertEqual(Set(openedIDs).count, 3)
        XCTAssertEqual(first.read(), [0.25, -0.5, 0.75, -0.25])
        XCTAssertEqual(first.read(), [])
        XCTAssertNil(first.read())
        first.close()
        first.close()
        XCTAssertNil(first.read())
        second.close()
        XCTAssertEqual(closedIDs.count, 3)
    }
}
