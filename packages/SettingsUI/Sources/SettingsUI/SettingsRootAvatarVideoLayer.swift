import Foundation
import LoomCore
import LoomUI
import PlatformServices
import Postbox
import TelegramContext
import TelegramCore
import TelegramMedia

final class SettingsRootAvatarVideoLayer: LoomHostedLayer, LoomLayerProvider {
    private let player: MediaPlayer
    private let surface = MediaPlayerSurface()
    private weak var host: PlatformHost?
    private var isPlaying = false
    let playsMedia = true
    let playbackVisibleAncestorID: String?
    var nativeContent: LoomHostLayer { surface.layer }

    init(context: any AccountContextProtocol, video: TelegramMediaImage.VideoRepresentation, visibleAncestorID: String) {
        playbackVisibleAncestorID = visibleAncestorID
        player = MediaPlayer(postbox: context.account.postbox, userLocation: .peer(context.peerId), userContentType: .avatar, reference: MediaResourceReference.standalone(resource: video.resource), streamable: true, video: true, preferSoftwareDecoding: false, enableSound: false, fetchAutomatically: true)
        player.actionAtEnd = .loop(nil)
        player.attachPlayerSurface(surface)
        if let timestamp = video.startTimestamp { player.seek(timestamp: timestamp) }
    }

    func attached(to host: LoomHost?) { self.host = host as? PlatformHost }

    func update(_ element: Element, size: CGSize, scale: CGFloat, space: LoomColorSpace, theme: LoomTheme) { surface.bounds = CGRect(origin: .zero, size: size) }

    func seekToStart() { player.seek(timestamp: 0) }

    func setPlayable(_ playable: Bool) {
        let shouldPlay = playable && host?.hostWindow?.isKeyWindow == true
        guard shouldPlay != isPlaying else { return }
        isPlaying = shouldPlay
        if shouldPlay { player.play() } else { player.pause() }
    }
}
