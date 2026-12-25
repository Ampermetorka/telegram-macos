import Foundation
import PlatformServices

public final class LinuxCallSoundHost: DesktopCallSoundHost {
    private static let lock = NSLock()
    private static var last: UInt32 = 0
    private let served: () -> Bool
    private let listen: (UInt32) -> Int32
    fileprivate let read: (UInt32, inout [Float], UInt32) -> Int
    fileprivate let close: (UInt32) -> Void

    public init(served: @escaping () -> Bool, open: @escaping (UInt32) -> Int32, read: @escaping (UInt32, inout [Float], UInt32) -> Int, close: @escaping (UInt32) -> Void) {
        (self.served, self.listen, self.read, self.close) = (served, open, read, close)
    }

    public var isServed: Bool { served() }

    public func open() throws -> DesktopCallSoundSource {
        let id: UInt32 = Self.lock.withLock {
            Self.last &+= 1
            if Self.last == 0 { Self.last = 1 }
            return Self.last
        }
        let status = listen(id)
        guard status == 0 else {
            close(id)
            throw PlatformCallSoundError.coreAudio("listen to the sound of this app", status)
        }
        return LinuxCallSoundSource(id: id, host: self)
    }
}

private final class LinuxCallSoundSource: DesktopCallSoundSource {
    private static let waitMilliseconds: UInt32 = 100
    private let id: UInt32
    private let host: LinuxCallSoundHost
    private let lock = NSLock()
    private var samples = [Float](repeating: 0, count: DesktopCallSound.sampleRate / 10 * DesktopCallSound.channels)
    private var isClosed = false

    init(id: UInt32, host: LinuxCallSoundHost) {
        (self.id, self.host) = (id, host)
    }

    deinit { close() }

    func read() -> [Float]? {
        guard !lock.withLock({ isClosed }) else { return nil }
        let frames = host.read(id, &samples, Self.waitMilliseconds)
        guard frames >= 0 else { return nil }
        let count = min(frames * DesktopCallSound.channels, samples.count)
        return count > 0 ? Array(samples.prefix(count)) : []
    }

    func close() {
        let shouldClose: Bool = lock.withLock {
            guard !isClosed else { return false }
            isClosed = true
            return true
        }
        if shouldClose { host.close(id) }
    }
}
