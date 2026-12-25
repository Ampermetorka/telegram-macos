import Foundation
import PlatformServices
import PlatformWindows
import XCTest

final class WindowsCallSoundTests: XCTestCase {
    private final class Loopback: WindowsCallSoundHost, WindowsCallSoundSource {
        let build: Int

        init(build: Int) { self.build = build }

        func open() throws -> WindowsCallSoundSource { self }
        func close() {}

        func read() -> [Float]? {
            Thread.sleep(forTimeInterval: 0.01)
            return [Float](repeating: 0.25, count: 960)
        }
    }

    private final class Microphone: WindowsMicrophoneHost, WindowsMicrophoneSource {
        let sampleRate = 16_000
        private let opened: XCTestExpectation, closed: XCTestExpectation

        init(opened: XCTestExpectation, closed: XCTestExpectation) { (self.opened, self.closed) = (opened, closed) }

        func open(endpoint: String?, ready: @escaping () -> Void) -> Result<WindowsMicrophoneSource, WindowsMicrophoneFailure> {
            XCTAssertNil(endpoint)
            opened.fulfill()
            return .success(self)
        }

        func read() -> WindowsMicrophoneReply { .nothing }
        func close() { closed.fulfill() }
    }

    func testWindowsWithoutProcessLoopbackIsNotSupported() {
        for (build, isSupported) in [(0, false), (17_763, false), (19_040, false), (19_041, true), (26_100, true)] {
            XCTAssertEqual(WindowsCallSound(host: Loopback(build: build), microphone: nil).isSupported, isSupported)
        }
    }

    func testTheMicrophoneOfTheHostIsOpenDuringTheCall() throws {
        let opened = expectation(description: "The microphone opens"), closed = expectation(description: "The microphone closes")
        let sound = WindowsCallSound(host: Loopback(build: 26_100), microphone: Microphone(opened: opened, closed: closed))
        let tap = try sound.makeTap(queue: DispatchQueue(label: "call"), includesMicrophone: { true }, handler: { _ in })
        try tap.start()
        wait(for: [opened], timeout: 20)
        tap.stop()
        wait(for: [closed], timeout: 20)
    }

    #if os(Windows)
    private final class QuietTone: PlatformPCMSource {
        private var played = 0

        func render(into bytes: inout [UInt8], count: Int) -> Int {
            for offset in stride(from: 0, to: count, by: 4) {
                let sample = UInt16(bitPattern: Int16((24 * sin(2 * Double.pi * 1_000 * Double(played) / 48_000)).rounded()))
                for channel in [0, 2] {
                    bytes[offset + channel] = UInt8(truncatingIfNeeded: sample)
                    bytes[offset + channel + 1] = UInt8(sample >> 8)
                }
                played += 1
            }
            return count
        }
    }

    private let queue = DispatchQueue(label: "call")

    private func output() throws -> PlatformPCMOutput {
        try XCTSkipUnless(WindowsCallSound().isSupported, "This Windows has no process loopback")
        guard let output = WindowsAudio().makeOutput(PlatformPCMFormat(sampleRate: 48_000, channels: 2), speed: 1, gain: 1, source: QuietTone()) else { throw XCTSkip("No sound device") }
        return output
    }

    private func level(_ samples: [Float], _ frequency: Double) -> Double {
        let angles = samples.indices.map { 2 * Double.pi * frequency * Double($0) / 48_000 }
        let real = zip(samples, angles).reduce(0) { $0 + Double($1.0) * cos($1.1) }, imaginary = zip(samples, angles).reduce(0) { $0 + Double($1.0) * sin($1.1) }
        return 2 * (real * real + imaginary * imaginary).squareRoot() / Double(max(1, samples.count))
    }

    func testATapStartsLiveRightAfterAnotherStops() throws {
        try output().close()
        let sound = WindowsCallSound()
        for _ in 0 ..< 20 {
            let heard = expectation(description: "The tap hears")
            heard.assertForOverFulfill = false
            let tap = try sound.makeTap(queue: queue, includesMicrophone: { false }, handler: { _ in heard.fulfill() })
            try tap.start()
            wait(for: [heard], timeout: 20)
            tap.stop()
        }
    }

    func testAQuietToneOfThisProcessIsHeardLiveByTwoTaps() throws {
        let output = try output(), sound = WindowsCallSound()
        var hearings: [[PlatformCallStream]] = [[], []]
        let secondsHeard = hearings.indices.map { expectation(description: "Tap \($0) hears a second") }
        secondsHeard.forEach { $0.assertForOverFulfill = false }
        let taps = try hearings.indices.map { index in
            try sound.makeTap(queue: queue, includesMicrophone: { true }, handler: { streams in
                hearings[index] += streams
                if hearings[index].reduce(0, { $0 + $1.frameCount }) >= 48_000 { secondsHeard[index].fulfill() }
            })
        }
        try taps.forEach { try $0.start() }
        XCTAssertTrue(output.start())
        wait(for: secondsHeard, timeout: 20)
        taps.forEach { $0.stop() }
        output.close()
        for streams in queue.sync(execute: { hearings }) {
            XCTAssertTrue(streams.allSatisfy { $0.isRemote && $0.channels == 2 })
            let left = streams.flatMap { stream in stride(from: 0, to: stream.samples.count, by: 2).map { stream.samples[$0] } }
            XCTAssertEqual(level(Array(left.suffix(24_000)), 1_000), 24 / 32_768, accuracy: 6 / 32_768)
            XCTAssertLessThan(level(Array(left.suffix(24_000)), 2_500), 2 / 32_768)
        }
    }
    #endif
}
