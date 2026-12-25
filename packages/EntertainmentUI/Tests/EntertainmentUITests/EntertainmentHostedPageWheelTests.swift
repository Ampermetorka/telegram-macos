#if !os(macOS)
import Foundation
import LoomCore
import LoomNavigation
import LoomUI
import XCTest
@testable import EntertainmentUI

final class EntertainmentHostedPageWheelTests: XCTestCase {
    private final class Wheel: LoomInputEvent {
        let eventKind = LoomEventKind.scroll
        let eventPhase, eventMomentum: LoomEventPhase
        let scrollingDeltaX, scrollingDeltaY: CGFloat
        weak var eventWindow: LoomHostWindow?
        var eventModifiers: LoomModifierFlags { [] }
        var rawScrollDelta: (x: Double, y: Double, count: Int) { (0, 0, 0) }
        var timestamp: TimeInterval { 0 }
        var locationInWindow: CGPoint { .zero }
        var eventNumber: Int { 0 }
        var clickCount: Int { 0 }
        var deltaX: CGFloat { scrollingDeltaX }
        var deltaY: CGFloat { scrollingDeltaY }
        var hasPreciseScrollingDeltas: Bool { true }
        var isDirectionInvertedFromDevice: Bool { false }
        var magnification: CGFloat { 0 }
        var rotation: Float { 0 }
        var keyCode: UInt16 { 0 }
        var isARepeat: Bool { false }
        var characters: String? { nil }
        var charactersIgnoringModifiers: String? { nil }

        init(_ x: CGFloat, _ y: CGFloat, _ phase: LoomEventPhase = [], momentum: LoomEventPhase = []) {
            (scrollingDeltaX, scrollingDeltaY, eventPhase, eventMomentum) = (x, y, phase, momentum)
        }
    }

    private final class Outside: LoomHostView {
        var received: [LoomEventPhase] = []
        override func scrollWheel(with event: LoomInputEvent) { received.append(event.eventPhase) }
    }

    func testAxisLockKeepsHorizontalEventsOutOfTheHost() {
        let child = LoomView(document: Document(nodes: [Node(kind: .text, props: [Prop(.text, .constant(.string("Page")))])]), frame: CGRect(x: 0, y: 0, width: 350, height: 510))
        let outside = Outside(frame: child.frame), page = EntertainmentHostedPageControl(hosting: child, scroll: child)
        outside.addSubview(child)
        for event in [Wheel(20, 2, .began), Wheel(1, 20, .changed), Wheel(0, 0, .ended)] { child.scrollWheel(with: event) }
        XCTAssertTrue(outside.received.isEmpty)
        for event in [Wheel(2, 20, .began), Wheel(20, 1, .changed), Wheel(0, 0, .cancelled)] { child.scrollWheel(with: event) }
        XCTAssertEqual(outside.received, [.began, .changed, .cancelled])
        for event in [Wheel(20, 2, momentum: .began), Wheel(1, 20, momentum: .changed), Wheel(0, 0, momentum: .ended)] { child.scrollWheel(with: event) }
        XCTAssertEqual(outside.received.count, 3)
        child.scrollWheel(with: Wheel(20, 1))
        child.scrollWheel(with: Wheel(1, 20))
        XCTAssertEqual(outside.received, [.began, .changed, .cancelled, []])
        withExtendedLifetime(page) {}
    }
}
#endif
