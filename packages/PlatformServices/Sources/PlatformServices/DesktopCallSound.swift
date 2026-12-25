import Dispatch
import Foundation

public protocol DesktopCallSoundSource: AnyObject {
    func read() -> [Float]?
    func close()
}

public protocol DesktopCallSoundHost: AnyObject {
    var isServed: Bool { get }
    func open() throws -> DesktopCallSoundSource
}

public final class DesktopCallSound: PlatformCallSound {
    public static let sampleRate = 48_000
    public static let channels = 2

    private let loopback: CallLoopback
    private let devices: PlatformCaptureDevices?

    public init(host: DesktopCallSoundHost, devices: PlatformCaptureDevices? = nil) {
        (loopback, self.devices) = (CallLoopback(host), devices)
    }

    public var isSupported: Bool { loopback.host.isServed }

    public func makeTap(queue: DispatchQueue, includesMicrophone: @escaping () -> Bool, handler: @escaping ([PlatformCallStream]) -> Void) throws -> PlatformCallTap {
        guard isSupported else { throw PlatformCallSoundError.unsupported }
        return CallTap(CallListener(loopback: loopback, microphone: devices.map(CallVoice.init), queue: queue, includesMicrophone: includesMicrophone, handler: handler))
    }
}

private final class CallTap: PlatformCallTap {
    let sampleRate = Double(DesktopCallSound.sampleRate)
    private let listener: CallListener

    init(_ listener: CallListener) { self.listener = listener }
    deinit { listener.stop() }

    func start() throws { try listener.start() }
    func stop() { listener.stop() }
}

private final class CallLoopback {
    private final class Member {
        let listener: CallListener
        var hasStarted = false
        var error: Error?

        init(_ listener: CallListener) { self.listener = listener }
    }

    private static let pauses = 0.2 ... 3.2

    let host: DesktopCallSoundHost
    private let condition = NSCondition()
    private var members: [Member] = []
    private var isOpen = false
    private var hasThread = false

    init(_ host: DesktopCallSoundHost) { self.host = host }

    func add(_ listener: CallListener) throws {
        let member = Member(listener)
        condition.lock()
        defer { condition.unlock() }
        members.append(member)
        member.hasStarted = isOpen
        condition.broadcast()
        if !hasThread {
            hasThread = true
            let thread = Thread { self.listen() }
            thread.name = "org.telegram.PlatformServices.call-sound"
            thread.qualityOfService = .userInteractive
            thread.start()
        }
        while !member.hasStarted, members.contains(where: { $0 === member }) { condition.wait() }
        if let error = member.error { throw error }
    }

    func remove(_ listener: CallListener) {
        condition.withLock {
            members.removeAll { $0.listener === listener }
            condition.broadcast()
        }
    }

    private func listen() {
        var pause = Self.pauses.lowerBound
        while isNeeded() {
            do {
                let source = try host.open()
                condition.withLock {
                    isOpen = true
                    members.forEach { $0.hasStarted = true }
                    condition.broadcast()
                }
                while staysOpen(), let sound = source.read() {
                    if !sound.isEmpty { pause = Self.pauses.lowerBound }
                    currentMembers().forEach { $0.listener.send(sound) }
                }
                condition.withLock { isOpen = false }
                currentMembers().forEach { $0.listener.closeMicrophone() }
                source.close()
            } catch {
                condition.withLock {
                    members.filter { !$0.hasStarted }.forEach { $0.error = error }
                    members.removeAll { $0.error != nil }
                    condition.broadcast()
                }
            }
            pauseIfLost(pause)
            pause = min(pause * 2, Self.pauses.upperBound)
        }
    }

    private func isNeeded() -> Bool {
        condition.withLock {
            hasThread = !members.isEmpty
            return hasThread
        }
    }

    private func staysOpen() -> Bool {
        condition.withLock {
            isOpen = !members.isEmpty
            return isOpen
        }
    }

    private func currentMembers() -> [Member] { condition.withLock { members } }

    private func pauseIfLost(_ seconds: Double) {
        let end = Date(timeIntervalSinceNow: seconds)
        condition.lock()
        defer { condition.unlock() }
        while !members.isEmpty, members.allSatisfy(\.hasStarted), condition.wait(until: end) {}
    }
}

private final class CallListener {
    private enum Phase {
        case idle, running, stopped
    }

    private static let maximumWaitingChunks = 500
    private static let longestUnansweredTime = 0.25
    private static let usedTapError: Int32 = 22

    private let loopback: CallLoopback
    private let microphone: CallVoice?
    private let queue: DispatchQueue
    private let includesMicrophone: () -> Bool
    private let handler: ([PlatformCallStream]) -> Void
    private let condition = NSCondition()
    private var phase = Phase.idle
    private var waitingChunks = 0
    private var answeredAt = 0.0
    private var handlerThread: Thread?

    init(loopback: CallLoopback, microphone: CallVoice?, queue: DispatchQueue, includesMicrophone: @escaping () -> Bool, handler: @escaping ([PlatformCallStream]) -> Void) {
        (self.loopback, self.microphone, self.queue, self.includesMicrophone, self.handler) = (loopback, microphone, queue, includesMicrophone, handler)
    }

    private var isRunning: Bool { condition.withLock { phase == .running } }

    func start() throws {
        let isFirst: Bool = condition.withLock {
            guard phase == .idle else { return false }
            phase = .running
            return true
        }
        guard isFirst else { throw PlatformCallSoundError.coreAudio("start a call tap that was already used", Self.usedTapError) }
        try loopback.add(self)
        if !isRunning { loopback.remove(self) }
    }

    func stop() {
        condition.lock()
        phase = .stopped
        while let thread = handlerThread, thread !== Thread.current { condition.wait() }
        condition.unlock()
        loopback.remove(self)
        closeMicrophone()
    }

    func closeMicrophone() { microphone?.setWanted(false) }

    func send(_ sound: [Float]) {
        let hasMicrophone = includesMicrophone(), frames = sound.count / DesktopCallSound.channels, now = ProcessInfo.processInfo.systemUptime
        let (hasRoom, voice): (Bool, [Float]?) = condition.withLock {
            guard phase == .running else { return (false, nil) }
            if now - answeredAt > Self.longestUnansweredTime { closeMicrophone() }
            answeredAt = now
            microphone?.setWanted(hasMicrophone)
            guard frames > 0 else { return (false, nil) }
            let voice = microphone?.take(frames)
            guard waitingChunks < Self.maximumWaitingChunks else { return (false, nil) }
            waitingChunks += 1
            return (true, voice)
        }
        guard hasRoom else { return }
        let remote = sound.prefix(frames * DesktopCallSound.channels).map { $0.isFinite ? $0 : 0 }
        queue.async { self.deliver(remote, voice) }
    }

    private func deliver(_ sound: [Float], _ voice: [Float]?) {
        let isWanted: Bool = condition.withLock {
            waitingChunks -= 1
            guard phase == .running else { return false }
            handlerThread = Thread.current
            return true
        }
        guard isWanted else { return }
        defer {
            condition.withLock {
                handlerThread = nil
                condition.broadcast()
            }
        }
        let hasMicrophone = includesMicrophone()
        guard isRunning else { return }
        var streams = [PlatformCallStream(samples: sound, channels: DesktopCallSound.channels, isRemote: true)]
        if hasMicrophone, let voice { streams.insert(PlatformCallStream(samples: voice, channels: 1, isRemote: false), at: 0) }
        handler(streams)
    }
}

private final class CallVoice {
    private static let maximumFramesInAdvance = DesktopCallSound.sampleRate / 10
    private static let framesBeforeOpeningAgain = DesktopCallSound.sampleRate / 2
    private static let sampleRates = 8_000 ... 192_000

    private let devices: PlatformCaptureDevices
    private let queue = DispatchQueue(label: "org.telegram.PlatformServices.call-microphone", qos: .userInteractive)
    private let lock = NSLock()
    private var isWanted = false
    private var isChanging = false
    private var microphone: PlatformMicrophone?
    private var resampler = AudioResampler(from: DesktopCallSound.sampleRate, to: DesktopCallSound.sampleRate)
    private var waiting: [Float] = []
    private var framesToRest = 0
    private var (mutes, mutesAtOpening) = (0, 0)

    init(_ devices: PlatformCaptureDevices) { self.devices = devices }

    func setWanted(_ wanted: Bool) {
        lock.withLock {
            if isWanted, !wanted { (mutes, framesToRest) = (mutes + 1, 0) }
            isWanted = wanted
        }
        changeIfNeeded()
    }

    func take(_ frames: Int) -> [Float]? {
        lock.withLock {
            framesToRest = max(0, framesToRest - frames)
            guard microphone != nil, mutes == mutesAtOpening else { return nil }
            let taken = waiting.prefix(frames)
            waiting = Array(waiting.dropFirst(frames).suffix(Self.maximumFramesInAdvance))
            return taken + [Float](repeating: 0, count: frames - taken.count)
        }
    }

    private func changeIfNeeded() {
        let isNeeded: Bool = lock.withLock {
            guard !isChanging, microphone == nil ? isWanted && framesToRest == 0 : mutes != mutesAtOpening else { return false }
            isChanging = true
            return true
        }
        if isNeeded { queue.async { self.change() } }
    }

    private func change() {
        let (current, isWanted, mutes) = lock.withLock { (microphone, self.isWanted, self.mutes) }
        current?.stop()
        let opened = current == nil && isWanted ? open() : nil
        lock.withLock {
            (microphone, waiting, mutesAtOpening, isChanging) = (opened, [], mutes, false)
            if isWanted, current == nil, opened == nil { framesToRest = Self.framesBeforeOpeningAgain }
        }
        changeIfNeeded()
    }

    private func open() -> PlatformMicrophone? {
        guard let opened = try? devices.startMicrophone(uniqueID: nil, on: queue, { [weak self] in self?.hear($0) }) else { return nil }
        guard Self.sampleRates.contains(opened.sampleRate) else {
            opened.stop()
            return nil
        }
        resampler = AudioResampler(from: opened.sampleRate, to: DesktopCallSound.sampleRate)
        return opened
    }

    private func hear(_ event: PlatformMicrophoneEvent) {
        switch event {
        case let .sound(bytes):
            var sound: [SIMD2<Float>] = []
            resampler.write(stride(from: 0, to: bytes.count & ~1, by: 2).map {
                SIMD2(repeating: Float(Int16(bitPattern: UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8)) / 32_768)
            }, into: &sound)
            lock.withLock { waiting = Array((waiting + sound.map(\.x)).suffix(DesktopCallSound.sampleRate)) }
        case .routeChanged: break
        case .lost: lock.withLock { (microphone, framesToRest) = (nil, Self.framesBeforeOpeningAgain) }
        }
    }
}
