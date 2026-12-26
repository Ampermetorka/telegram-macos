import Foundation
import InputDataUI
import Postbox
import SwiftSignalKit
import TelegramContext
import TelegramCore
import TelegramTheme
import LoomCore
import LoomUI

public protocol AppearanceDrawnPreview: AnyObject {
    func update(messages: [Message], bubbled: Bool, presentation: TelegramPresentationTheme)
    func height(width: Double) -> Double
    func makeControl() -> LoomNativeControl?
}

func settingsProfile(_ controller: LoomScreenHost) -> SettingsPeerInfoController? {
    let binding: AnyObject? = (controller as? LoomScreenController)?.hostObject("peerinfo.root")
    return binding as? SettingsPeerInfoController
}

public protocol SettingsPeerInfoController: AnyObject {
    var peerId: PeerId { get }
}

public struct SettingsHooks {
    public var makeDrawnChatPreview: (any AccountContextProtocol, Bool) -> AppearanceDrawnPreview? = { _, _ in nil }
    public var makeThemeChatPreview: (any AccountContextProtocol, Bool) -> AppearanceDrawnPreview? = { _, _ in nil }
    public var makeStatusOverlayEffect: (any AccountContextProtocol, String, _ width: Double, _ height: Double) -> LoomOverlayEffect? = { _, _, _, _ in nil }
    public var appUpdateState: () -> Signal<Value?, NoError>? = { nil }

    public init() {}

    public private(set) static var shared = placeholder

    public static func install(_ hooks: SettingsHooks) {
        assert(Thread.isMainThread, "SettingsHooks.install must be called on the main thread")
        shared = hooks
        AppActions.register(.featurePeerColors) { settingsPeerColorsLabelValue(peer: $1, context: $0) }
    }

    public static let placeholder = SettingsHooks()
}
