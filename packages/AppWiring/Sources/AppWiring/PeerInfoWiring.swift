import AppAnalytics
import AvatarEditorUI
import CallsUI
import ChatHistoryModel
import ChatListUI
import ChatUI
import Colors
import FeatureScreensUI
import Foundation
import GroupCallScreenUI
import InputDataUI
import LoomUI
import PeerInfoUI
import PeerMediaUI
import PlatformServices
import Postbox
import StarsUI
import StoriesUI
import StatisticsUI
import SwiftSignalKit
import TelegramContext
import TelegramCore
import TelegramEngineBackend
import TelegramHelpers
import TelegramLinks
import TelegramMedia
import TelegramUtils
import WebAppUI

extension PeerMediaPhotosPage: @retroactive PeerInfoMediaPhotosSearchable {}
extension GiftAlbumAssets: @retroactive PeerInfoGiftAlbums {}

extension StoryMediaSession: @retroactive PeerMediaMyStoriesPage, @retroactive PeerInfoStoryMediaController {
    public func setPeerInfoProfileTheme(_ colors: PeerInfoStoryMediaColors?) {
        setProfileTheme(colors.map {
            StoryMediaColors(text: storyMediaHex($0.textColor), grayText: storyMediaHex($0.grayTextColor), accent: storyMediaHex($0.accentColor), background: storyMediaHex($0.backgroundColor), selectedImage: $0.selectedImage)
        })
    }
}

public extension AppHooks {
    static func installProfile<Context: AppAccountContext>(_: Context.Type, extend: (inout PeerInfoUIHooks) -> Void = { _ in }) {
        var hooks = PeerInfoUIHooks()
        hooks.members = { context, source in
            guard let context = context as? any AppAccountContext else { return nil }
            let manager = context.peerChannelMemberCategoriesContextsManager
            let peerId = source.peerId
            return context.loomAppData.memberList(peerId: peerId, rows: source.rows,
                loadMore: { [weak source] in source?.loadMore() },
                refresh: { [weak source] in source?.refresh($0, run: $1) },
                remove: { [weak source] in source?.remove($0, peer: $1, request: $2, failed: $3) },
                ban: { manager.updateMemberBannedRights(peerId: peerId, memberId: $0, bannedRights: TelegramChatBannedRights(flags: [.banReadMessages], untilDate: Int32.max)) })
        }
        hooks.makeVoiceChat = openVoiceChat
        hooks.startPhoneCall = { context, peerId, isVideo in
            phoneCall(context: context, peerId: peerId, isVideo: isVideo) |> deliverOnMainQueue |> afterNext { applyUIPCallResult(context, $0) } |> map { _ in }
        }
        hooks.addBotAsMember = { context, bot, group, added, failed in
            let request = addBotAsMember(context: context, peer: bot, to: group)
            _ = pendingToast(request, for: context.window).start(error: failed, completed: { added(group.id) })
        }
        hooks.webAppLocationPermission = { webAppPermissionsState(context: $0, peerId: $1) |> map { $0?.location?.isAllowed } }
        hooks.toggleWebAppLocationPermission = { context, peerId in
            _ = updateWebAppPermissionsStateInteractively(context: context, peerId: peerId) { current in
                WebAppPermissionsState(location: WebAppPermissionsState.Location(isRequested: true, isAllowed: !(current?.location?.isAllowed ?? false)), emojiStatus: current?.emojiStatus)
            }.start()
        }
        hooks.makeMediaPhotosPage = { PeerMediaPhotosPage() }
        hooks.openForum = { ForumUI.open($0, addition: $1, context: $2) }
        hooks.selectVideoAvatar = { context, path, localize, signal, confirm in
            selectVideoAvatar(context: context, path: path, localize: localize, signal: { signal($0 |> map(profileVideoAvatarState)) }, confirm: confirm)
        }
        hooks.showAvatarConstructor = { context, photo, video in
            presentAvatarConstructor(context: context) { makeAvatarVideo($0, updatePhoto: photo, updateVideo: { video($0 |> map(profileVideoAvatarState)) }) }
        }
        hooks.isChatControllerForPeer = { controller, peerId, requireNoThread in
            guard let chat = ChatController<Context>.binding(controller) else { return false }
            return requireNoThread ? (chat.chatLocation.peerId == peerId && chat.chatLocation.threadId == nil) : chat.chatInteraction.peerId == peerId
        }
        hooks.triggerChatTranslation = { controller in
            guard let chat = ChatController<Context>.binding(controller), let to = chat.chatInteraction.presentation.translateState?.to else { return }
            chat.chatInteraction.translateTo(to)
        }
        hooks.openChatSearch = { ChatController<Context>.binding($0)?.chatInteraction.update { $0.updatedSearchMode(.init(inSearch: true)) } }
        hooks.showInlineAudioPlayerInChat = { navigation, controller in
            guard let chat = ChatController<Context>.binding(navigation.stack.first { ChatController<Context>.binding($0) != nil }) else { return false }
            chat.showInlineAudioPlayer(controller)
            return true
        }
        hooks.profileMedia = { context, peer, bot, archive in
            (context as? any AppAccountContext)?.loomAppData.profileMediaSources(peer: peer, bot: bot, archive: archive)
        }
        hooks.selectionRestriction = MessageActionsRestriction.text
        extend(&hooks)
        PeerInfoUIHooks.install(hooks)
        register(.peerInfoMakeInviteLinksManager, or: nil) { context, peerId in
            let store = context.loomAppData.inviteLinkStore(peerId, adminId: nil)
            return (store, store.state |> map { LoomSkinHost.token("profileFieldLayout", screen: "peerinfo.root") == 1 ? $0.totalCount : $0.effectiveCount })
        }
        installFragments()
    }

    private static func installFragments() {
        var loading = Set<PeerId>()
        register(.peerInfoOpenFragment, or: ()) { context, input in
            let peerId = input.0
            guard loading.insert(peerId).inserted else { return }
            let subject: FragmentItemInfoScreenSubject
            switch input.1 {
            case let .username(value, _): subject = .username(value)
            case let .phoneNumber(value): subject = .phoneNumber(value)
            }
            let item = FragmentItemInitialData(context: context, peerId: peerId, subject: subject) |> deliverOnMainQueue |> afterDisposed { loading.remove(peerId) }
            _ = (peerInfoActionWait()?(item) ?? pendingToast(item, for: context.window)).startStandalone(next: { data in
                switch input.1 {
                case let .username(value, isMain):
                    if !isMain, let data {
                        LoomScreens.present("wallet.collectible", context: context, state: data.screenState)
                    } else {
                        let link = ShareLinkObject(context, link: "https://t.me/\(value)")
                        LoomScreens.present("share.modal", context: link.context, state: ["collectible": data?.usernameDetails ?? .null], native: ["share": link], window: context.window)
                    }
                case let .phoneNumber(value):
                    if let data {
                        LoomScreens.present("fragment.collectible", context: context, state: data.screenState)
                    } else {
                        input.2(formatPhoneNumber(context: context, number: value))
                    }
                }
            })
        }
    }
}

public func openVoiceChat(context: any AccountContextProtocol, peerId: PeerId, current: CachedChannelData.ActiveCall?, callJoinPeerId: PeerId?) {
    guard let activeCall = current else {
        createVoiceChat(context: context, peerId: peerId, canBeScheduled: true)
        return
    }
    let join: (PeerId, Date?, Bool) -> Void = { joinAs, _, _ in
        _ = requestOrJoinGroupCall(context: context, peerId: peerId, joinAs: joinAs, initialCall: activeCall, initialInfo: nil, joinHash: nil, reference: nil).start()
    }
    if let callJoinPeerId {
        join(callJoinPeerId, nil, false)
    } else { selectGroupCallJoiner(context: context, peerId: peerId, completion: join, waiting: peerInfoActionWait(link: true)) }
}

func pushProfile<Context: AccountContextProtocol>(_ context: Context, _ peerId: PeerId, from screen: LoomScreenController? = nil, thread: ThreadInfo? = nil, stories: PeerExpiringStoryListContext? = nil, media: PeerMediaCollectionMode? = nil, album: Int32? = nil, reaction: MessageId? = nil, editing: Bool = false, origin: AnalyticsContext? = nil) {
    PeerInfoSession.push(navigation: screen?.navigationController ?? context.bindings.rootNavigation(), context: context, peerId: peerId, threadInfo: thread, stories: stories, source: reaction.map { .reaction($0) } ?? .none, mediaMode: media, albumId: album, initialState: editing ? .Edit : .Normal, analyticsContext: origin)
}

func peerMediaProfileColors(_ arguments: LoomScreenArguments) -> Signal<PeerMediaProfileColors?, NoError> {
    let colors: Signal<PeerInfoRowTheme?, NoError> = arguments.native("colors") ?? .single(nil)
    return colors |> map { $0.map { PeerMediaProfileColors(backgroundColor: $0.backgroundColor, textColor: $0.textColor, accentColor: $0.accentColor, borderColor: $0.borderColor, grayForeground: $0.grayForeground,
                                                           grayTextColor: $0.grayTextColor, selectedImage: $0.selectedImage, unselectedImage: $0.unselectedImage) } }
}

private func profileVideoAvatarState(_ state: VideoAvatarGeneratorState) -> PeerInfoVideoAvatarState {
    switch state {
    case let .start(thumb): return .start(thumb: thumb)
    case let .progress(progress): return .progress(progress)
    case let .complete(thumb, video, keyFrame): return .complete(thumb: thumb, video: video, keyFrame: keyFrame)
    case .error: return .error
    }
}

private func storyMediaHex(_ color: PlatformColor) -> String {
    let rgb = color.sRGB
    let r = Int((rgb.redComponent * 255).rounded()), g = Int((rgb.greenComponent * 255).rounded()), b = Int((rgb.blueComponent * 255).rounded()), a = Int((rgb.alphaComponent * 255).rounded())
    return String(format: "#%02x%02x%02x%02x", r, g, b, a)
}
