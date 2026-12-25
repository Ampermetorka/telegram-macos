import LoomCore
import TelegramCore
import TelegramContext
import Postbox
import SwiftSignalKit
import InAppSettings
import InputDataUI
import TelegramMedia

struct ProfileMusicTrack: Equatable {
    let file: TelegramMediaFile
    let playing: Bool
}

private func profileMusicPlayer(_ controller: APController?, peerId: PeerId, accountId: AccountRecordId) -> APProfileSavedController? {
    guard let controller = controller as? APProfileSavedController, controller.peer.id == peerId, controller.account.id == accountId else { return nil }
    return controller
}

private func profileMusicPlayers(context: any AccountContextProtocol, peerId: PeerId) -> Signal<APProfileSavedController?, NoError> {
    let accountId = context.account.id
    return (APController.shared(context)?.inlineAudioController ?? .single(nil)) |> map { profileMusicPlayer($0, peerId: peerId, accountId: accountId) }
}

private extension APController {
    var profileMusicFile: TelegramMediaFile? {
        guard case let .savedMusic(reference, _)? = currentSong?.entry else { return nil }
        return reference.media
    }
}

func openProfileMusicPlayer(context: any AccountContextProtocol, peer: EnginePeer, music: ProfileSavedMusicContext, file: TelegramMediaFile) {
    let active = profileMusicPlayer(APController.current(context), peerId: peer.id, accountId: context.account.id)
    let player = active ?? APProfileSavedController(context: context, peer: peer, profileMusicContext: music, selectedFile: file, baseRate: FastSettings.playingMusicRate, volume: FastSettings.volumeRate)
    if active == nil {
        player.show()
        player.start()
    }
    guard APController.current(context) === player else { return }
    LoomScreens.present("audio.profileplayer", context: context, native: ["player": player, "profile": (peer, active?.profileMusicFile ?? file)])
}

func profileMusicPlayback(context: any AccountContextProtocol, peerId: PeerId) -> Signal<MediaPlayer?, NoError> {
    profileMusicPlayers(context: context, peerId: peerId) |> mapToSignal { $0?.playbackPlayer ?? .single(nil) }
}

private func profileMusicTrack(context: any AccountContextProtocol, peerId: PeerId) -> Signal<ProfileMusicTrack?, NoError> {
    profileMusicPlayers(context: context, peerId: peerId) |> deliverOnMainQueue |> mapToSignal { controller in
        guard let controller else { return .single(nil) }
        return controller.playbackPlayer |> deliverOnMainQueue |> mapToSignal { [weak controller] player in
            guard let player, let file = controller?.profileMusicFile else { return .single(nil) }
            return player.status |> map { ProfileMusicTrack(file: file, playing: $0.status == .playing && $0.generationTimestamp > 0) }
        }
    }
}

final class PeerInfoProfileMusic {
    private let playbackDisposable = MetaDisposable()
    private var playbackPeerId: PeerId?
    private weak var playbackContext: (any AccountContextProtocol)?
    private(set) var track: ProfileMusicTrack?
    var changed: (() -> Void)?

    deinit {
        playbackDisposable.dispose()
    }

    func bindPlayback(_ context: any AccountContextProtocol, peerId: PeerId) {
        guard playbackPeerId != peerId || playbackContext !== context else { return }
        playbackPeerId = peerId
        playbackContext = context
        track = nil
        playbackDisposable.set((profileMusicTrack(context: context, peerId: peerId)
            |> deliverOnMainQueue
            |> distinctUntilChanged).start(next: { [weak self] track in
                guard let self else { return }
                self.track = track
                self.changed?()
            }))
    }

    func facts(_ file: TelegramMediaFile) -> Value {
        var title: String?
        var performer: String?
        for attribute in (track?.file ?? file).attributes {
            if case let .Audio(_, _, audioTitle, audioPerformer, _) = attribute {
                title = audioTitle
                performer = audioPerformer
                break
            }
        }
        return .record(["title": title.map(Value.string) ?? .null, "performer": performer.map(Value.string) ?? .null, "playing": .bool(track?.playing == true)])
    }
}
