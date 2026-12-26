import InputDataUI
import InputView
import InputTextView
import LoomCore
import LoomUI
import Foundation
import PlatformServices
import AppAnalytics
import Postbox
import TelegramCore
import SwiftSignalKit
import TelegramContext
import TelegramMediaImages
import TelegramMedia
import ChatModeTypes
import TelegramTheme
import TelegramUtils

public typealias StoryPlayback = (
    key: String, close: () -> Void,
    viewers: (PeerId, EngineStoryItem) -> EngineStoryViewListContext,
    message: (MessageId) -> Signal<Bool, GetMessagesError>,
    peer: (PeerId) -> Signal<(EnginePeer, String), NoError>,
    link: (PeerId, Int32) -> Signal<String?, NoError>,
    delete: (PeerId, Int32) -> Signal<Never, DeleteStoriesError>,
    pin: (PeerId, EngineStoryItem) -> Signal<Never, UpdateStoriesArePinnedError>,
    react: (PeerId, EngineStoryItem, MessageReaction.Reaction?) -> Void,
    stealth: () -> Void, archive: (PeerId, Bool) -> Void, opened: (MessageId) -> Void
)

public struct StoryCameraInsetTransform {
    public let id: Int64
    public var center: CGPoint
    public var widthFraction: CGFloat
    public var rotation: CGFloat

    public init(id: Int64, center: CGPoint, widthFraction: CGFloat, rotation: CGFloat) {
        self.id = id
        self.center = center
        self.widthFraction = widthFraction
        self.rotation = rotation
    }
}

public protocol StoryCameraInsetEdits: StoryCanvasEdits {
    func cameraInset(at point: CGPoint) -> StoryCameraInsetTransform?
    func placingCameraInset(_ transform: StoryCameraInsetTransform) -> any StoryCanvasEdits
}

public enum StoryCreationTool {
    case draw
    case text
    case stickers
    case link
    case preview(CGPoint)
}

public struct StoryCanvasSetup {
    public final class Output { public var edits: (any StoryCanvasEdits)? }
    public let output = Output()
    public let tool: StoryCreationTool
    public let sourceLocation: PlatformCoordinate?
    public let legacyLink: StoryCreationLink?
    public let previewFrame: (CGSize) -> CGRect
}

public protocol StoryEntertainmentHost: AnyObject {
    var entertainmentController: LoomScreenHost { get }
    var emojiController: LoomScreenHost? { get }
    func update(chatInteraction: AnyObject)
    func updateEmojiPanel(chatInteraction: AnyObject)
}

public protocol StoryEmojiPopoverHost: AnyObject {
    func show(for anchor: LoomPresentationHost, insert: @escaping (Updated_ChatTextInputState) -> Void)
}

public enum StorySelectedReaction: Equatable {
    case builtin(String)
    case custom(Int64)
}

public enum StoryRecordingStatus: Equatable {
    case paused(duration: Double)
    case recording(duration: Double)
}

public protocol StoryRecordingSession: AnyObject {
    var isAudio: Bool { get }
    var autohold: Bool { get }
    var analyticsContext: AnalyticsContext? { get }
    var analyticsRecordingJourney: AnalyticsRecordingJourney? { get }
    var contextBoundData: Signal<[MediaSenderContainer], NoError> { get }
    var micLevel: Signal<Float, NoError> { get }
    var status: Signal<StoryRecordingStatus, NoError> { get }
    var holdUpdates: Signal<Bool, NoError> { get }
    func setHold(_ value: Bool)
    func stop()
    func dispose()
    func closeRecorderModal()
}

public protocol StoryReactionsListHost: LoomNativeControl {
    func invokeFirst()
}

enum StoriesAppActions {
    static func showListStoryObserved(_ context: any AccountContextProtocol, _ listContext: StoryListContext, _ peerId: PeerId, _ initialId: StoryInitialIndex?, analyticsContext: AnalyticsContext) {
        var origin = Analytics.shared.captureContext(engine: context.engine, peerId: peerId, inherited: analyticsContext)
        if let initialId { origin = origin.restricting(peerId: initialId.peerId) }
        let presentation = origin.beginPresentation()
        defer { presentation.end() }
        StoryViewerLoomLibrary.showListStory(context: context, listContext: listContext, peerId: peerId, initialId: initialId, analyticsContext: origin)
    }
}

public struct StoriesHooks {
    public var storyMedia: ((any AccountContextProtocol, StoryMediaInput) -> StoryMediaData?)?
    public var storyPost: ((any AccountContextProtocol, StoryPostInput) -> (key: String, close: () -> Void)?)?
    public var storyViewers: ((any AccountContextProtocol, StoryViewerInput) -> (key: String, close: () -> Void)?)?
    public var resolveStory: ((any AccountContextProtocol, StoryId) -> Signal<StoryId?, NoError>)?
    public var storyViewer: ((any AccountContextProtocol, @escaping (@escaping (Value) -> Void) -> () -> Void, @escaping (String, String) -> Void) -> StoryPlayback?)?
    public var storyEditor: ((any AccountContextProtocol, @escaping (@escaping (Value) -> Void) -> () -> Void, @escaping ([Peer]) -> Void) -> (String, () -> Void)?)?
    public var storySearch: ((any AccountContextProtocol, SearchStoryListContext.Source, SearchStoryListContext?, @escaping StoryImageBindings) -> (key: String, list: SearchStoryListContext, close: () -> Void)?)?
    public var storyAlbum: ((any AccountContextProtocol, StoryAlbumInput) -> (key: String, close: () -> Void)?)?
    public var restoreStoryCanvas: ((Data) throws -> any StoryCanvasEdits)?
    public var makeStoryCanvas: (any AccountContextProtocol, LoomPixelImage, StoryCanvasSetup, @escaping (Value) -> Void) -> LoomScreenController? = { _, _, _, _ in nil }
    public var makeStoryCameraInset: ((LoomPixelImage, CGRect, CGSize) -> (any StoryCanvasEdits)?)?
    public var reverseGeocodeCityStreet: ((Double, Double) -> Signal<(city: String?, street: String?), NoError>)?
    public var fixUndefinedEmojies: (String, [MessageTextEntity]) -> (text: String, entities: [MessageTextEntity]) = { ($0, $1) }
    public var makeStoryEntertainment: (any AccountContextProtocol, CGSize, TelegramPresentationTheme, AnalyticsContext) -> (any StoryEntertainmentHost)? = { _, _, _, _ in nil }
    public var makeStoryEmojiPopover: (any AccountContextProtocol, TelegramPresentationTheme) -> (any StoryEmojiPopoverHost)? = { _, _ in nil }
    public var showStoryReactionsWindow: (any AccountContextProtocol, PeerId, [StorySelectedReaction], LoomHost, TelegramPresentationTheme, String, @escaping (TelegramMediaFile, CGRect?) -> Void, @escaping () -> Void) -> Void = { _, _, _, _, _, _, _, _ in }
    public var animatedEmojies: (any AccountContextProtocol, [String]) -> Signal<[String: StickerPackItem], NoError> = { _, _ in .single([:]) }
    public var startStoryRecording: (any AccountContextProtocol, AnalyticsContext, AnalyticsRecordingJourney, Bool, Bool, @escaping ([MediaSenderContainer]) -> Void, (([MediaSenderContainer], AnalyticsRecordingRequest?) -> Void)?, @escaping () -> Void) -> (any StoryRecordingSession)? = { _, _, _, _, _, _, _, _ in nil }
    public var makeStoryReactionsList: (any AccountContextProtocol, [ContextReaction], Int, Bool, TelegramPresentationTheme, @escaping (MessageReaction.Reaction, CGRect?) -> Void, ((LoomHost) -> Void)?) -> (PlatformWindow, any StoryReactionsListHost)? = { _, _, _, _, _, _, _ in nil }
    public var makeSeenPeerMenuItem: (String, Peer, any AccountContextProtocol, @escaping () -> Void) -> ContextMenuItem = { title, _, _, handler in ContextMenuItem(title, handler: handler) }
    public var openStoryChat: (any AccountContextProtocol, PeerId, MessageId?, ChatInitialAction?) -> Void = { _, _, _, _ in }
    public var bindPreviewSendValidation: (ModalPresentable, @escaping () -> Bool) -> Bool = { _, _ in false }
    public var attachPreviewJourney: (ModalPresentable, AnalyticsMediaJourney) -> Void = { _, journey in journey.discard() }
    public init() {}

    public private(set) static var shared = StoriesHooks()

    public static func install(_ hooks: StoriesHooks) {
        assert(Thread.isMainThread, "StoriesHooks.install must be called on the main thread")
        shared = hooks
    }
}
