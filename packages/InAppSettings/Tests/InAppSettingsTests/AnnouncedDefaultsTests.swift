import Foundation
import InAppSettings
import XCTest

final class AnnouncedDefaultsTests: XCTestCase {
    func testASettingIsAnnouncedToTheObserversOfTheSettings() {
        let showsIds = FastSettings.canViewPeerId, sending = FastSettings.sendingType
        var seen: [Bool] = []
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: UserDefaults.settings, queue: nil) { _ in
            seen.append(FastSettings.canViewPeerId)
        }
        FastSettings.canViewPeerId = !showsIds
        FastSettings.canViewPeerId = showsIds
        FastSettings.changeSendingType(sending)
        NotificationCenter.default.removeObserver(observer)
        XCTAssertEqual(seen, [!showsIds, showsIds, showsIds])
    }
}
