import ClientNative
import Foundation
import PlatformServices
#if os(Linux)
import PlatformLinux
#endif

public enum StartCallSound {
    public static func make() -> PlatformCallSound? {
        #if os(Linux)
        let host = LinuxCallSoundHost(
            served: client_call_sound_served,
            open: client_call_sound_open,
            read: { id, samples, waitMilliseconds in
                client_call_sound_copy(id, &samples, samples.count, waitMilliseconds)
            },
            close: client_call_sound_close
        )
        let microphone = LinuxNativeMicrophone(
            open: client_microphone_open,
            take: { id, samples in client_microphone_take(id, &samples, samples.count) },
            close: client_microphone_close
        )
        return DesktopCallSound(host: host, devices: LinuxCaptureDevices(microphone: LinuxCaptureDevices.hostMicrophone ?? microphone))
        #else
        return nil
        #endif
    }
}
