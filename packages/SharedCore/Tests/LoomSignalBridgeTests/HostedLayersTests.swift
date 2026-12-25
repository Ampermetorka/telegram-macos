#if !os(macOS)
import Foundation
import LoomCompiler
import LoomCore
import LoomNavigation
import LoomUI
@testable import LoomSignalBridge
import XCTest

final class HostedLayersTests: XCTestCase {
    private final class Content: LoomLayerProvider {
        let root = SimpleLayer()
        weak var host: LoomHost?
        var nativeContent: LoomHostLayer { root }
        func attached(to host: LoomHost?) { self.host = host }
        func update(_ element: Element, size: CGSize, scale: CGFloat, space: LoomColorSpace, theme: LoomTheme) {}
    }

    private let content = Content()
    private let window = PortableWindow(size: CGSize(width: 400, height: 300))

    private func view(_ frame: CGRect) throws -> (LoomView, Element) {
        let document = try LoomCompiler.compile("VStack(spacing: 0) { Rect().frame(width: 10, height: 16) Media(\"emoji\").frame(width: 40, height: 20).id(\"sticker\") }")
        let view = LoomView(document: document, frame: frame, layers: { [content] _ in content }, trust: .app)
        window.origin = CGPoint(x: 100, y: 50)
        window.root.addSubview(view)
        view.updateNow()
        return (view, try XCTUnwrap(view.element(id: "sticker")))
    }

    func testAMountedLayerFillsItsSlot() {
        let slot = SimpleLayer(frame: CGRect(x: 30, y: 40, width: 100, height: 80)), sticker = SimpleLayer(frame: CGRect(x: 7, y: 9, width: 50, height: 50))
        sticker.anchorPoint = CGPoint(x: 0, y: 1)
        let container = Hosts.current.mountFilling(sticker, in: slot)
        XCTAssertTrue(container.superlayer === slot && sticker.superlayer === container)
        XCTAssertEqual(container.frame, CGRect(x: 0, y: 0, width: 100, height: 80))
        XCTAssertEqual(sticker.shownFrame, container.frame)
        XCTAssertNil(Hosts.current.mountFilling(SimpleLayer(), in: slot).superlayer)
    }

    func testTheRootOfAViewStaysWhenItsContentIsReplaced() {
        let root = SimpleLayer(), first = SimpleLayer(), second = SimpleLayer()
        XCTAssertTrue(Hosts.current.replace(root, with: first) === root)
        XCTAssertTrue(Hosts.current.replace(root, with: second) === root)
        XCTAssertNil(first.superlayer)
        XCTAssertEqual(root.sublayers?.count, 1)
        XCTAssertTrue(root.sublayers?.first === second)
    }

    func testASlotIsTheLayerThatTheViewShows() throws {
        XCTAssertFalse(Hosts.current.isMounted(content.root, in: content.host as? LoomHostView))
        let (view, element) = try view(CGRect(x: 60, y: 30, width: 200, height: 100))
        XCTAssertTrue(Hosts.current.isMounted(content.root, in: content.host as? LoomHostView))
        XCTAssertTrue(Hosts.current.slot(of: element, holding: content.root) === content.root)
        XCTAssertNil(Hosts.current.slot(of: element, holding: SimpleLayer()))
        XCTAssertNil(Hosts.current.slot(of: element, holding: nil))
        let shown = view.rect(of: element)
        XCTAssertEqual(shown.size, CGSize(width: 40, height: 20))
        XCTAssertGreaterThan(shown.minY, 0)
        XCTAssertEqual(Hosts.current.rect(shown.offsetBy(dx: 5, dy: -3), of: view, in: content.root), CGRect(x: 5, y: -3, width: 40, height: 20))
        view.hostedLayers = nil
        XCTAssertFalse(Hosts.current.isMounted(content.root, in: content.host as? LoomHostView))
    }

    func testTheFrameOnScreenFollowsTheWindowAndTheScale() throws {
        let (view, element) = try view(CGRect(x: 60, y: 30, width: 200, height: 100))
        let sticker = SimpleLayer(frame: CGRect(x: 0, y: 0, width: 10, height: 10)), shown = view.rect(of: element).offsetBy(dx: 160, dy: 80)
        XCTAssertNil(Hosts.current.frameOnScreen(sticker, in: view))
        _ = Hosts.current.mountFilling(sticker, in: content.root)
        XCTAssertEqual(Hosts.current.frameOnScreen(content.root, in: view), shown)
        XCTAssertEqual(Hosts.current.frameOnScreen(sticker, in: view), shown)
    }

    func testAPopupIsFilledWithItsPanel() {
        let body = LoomHostView(frame: CGRect(x: 0, y: 0, width: 30, height: 30)), popup = Hosts.current.popupWindow(CGRect(x: 10, y: 20, width: 300, height: 200))
        let panel = Hosts.current.menuPanel(body, backdrop: .veil, dark: false, glassTint: nil, cornerRadius: 20)
        panel.bodyRect = CGRect(x: 20, y: 20, width: 260, height: 160)
        popup.fill(with: panel, named: "reactions")
        XCTAssertTrue(panel.window === popup)
        XCTAssertEqual(panel.frame, CGRect(x: 0, y: 0, width: 300, height: 200))
        XCTAssertEqual(body.frame, panel.bodyRect)
    }
}
#endif
