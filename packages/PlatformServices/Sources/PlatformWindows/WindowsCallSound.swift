import Foundation
import PlatformServices
#if os(Windows)
import PlatformWindowsAudioNative
#endif

public typealias WindowsCallSound = DesktopCallSound
public typealias WindowsCallSoundSource = DesktopCallSoundSource

public protocol WindowsCallSoundHost: DesktopCallSoundHost {
    var build: Int { get }
}

public extension WindowsCallSoundHost {
    var isServed: Bool { build >= 19_041 }
}

public extension DesktopCallSound {
    convenience init(host: WindowsCallSoundHost, microphone: WindowsMicrophoneHost?) {
        self.init(host: host, devices: microphone.map { WindowsCaptureDevices(microphone: $0) })
    }

    convenience init(microphone: WindowsMicrophoneHost? = nil) {
        #if os(Windows)
        self.init(host: SystemWindowsCallSoundHost(), microphone: microphone)
        #else
        self.init(host: UnavailableWindowsCallSoundHost(), microphone: microphone)
        #endif
    }
}

#if os(Windows)
private final class SystemWindowsCallSoundHost: WindowsCallSoundHost {
    var build: Int { ProcessInfo.processInfo.operatingSystemVersion.patchVersion }

    func open() throws -> WindowsCallSoundSource {
        var error: Int32 = 0
        guard let sound = platform_windows_call_sound_open(&error) else { throw PlatformCallSoundError.coreAudio("listen to the sound of this app", error) }
        return SystemWindowsCallSoundSource(sound)
    }
}

private final class SystemWindowsCallSoundSource: WindowsCallSoundSource {
    private static let waitMilliseconds: Int32 = 100
    private var samples = [Float](repeating: 0, count: WindowsCallSound.sampleRate / 10 * WindowsCallSound.channels)
    private var sound: OpaquePointer?

    init(_ sound: OpaquePointer) { self.sound = sound }

    func read() -> [Float]? {
        let frames = platform_windows_call_sound_read(sound, &samples, Int32(samples.count), Self.waitMilliseconds)
        return frames < 0 ? nil : Array(samples.prefix(Int(frames) * WindowsCallSound.channels))
    }

    func close() {
        platform_windows_call_sound_close(sound)
        sound = nil
    }
}
#else
private final class UnavailableWindowsCallSoundHost: WindowsCallSoundHost {
    let build = 0
    func open() throws -> WindowsCallSoundSource { throw PlatformCallSoundError.unsupported }
}
#endif
