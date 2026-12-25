import XCTest
@testable import CallVideoCore
@testable import CallVideoLayer

private enum OldBackdrop {
    private static let side = 128
    private static let taps = 4
    private static let offsets = [-5.227545617192816, -3.3147990233346842, -1.4174297935376852, 0.47225076494548685, 2.364576440741639, 4.268941421369995, 6]
    private static let weights = [0.015167713616041436, 0.10117053983645591, 0.2894431725427234, 0.3570581167968804, 0.19014435646109845, 0.0435647539906345, 0.0034513467561660305]

    static func pixels(of picture: CallVideoBitmap) -> [UInt8] {
        let share = 1 / Double(taps * taps)
        let small = each { x, y, sum in
            for row in 0 ..< taps {
                for column in 0 ..< taps {
                    let across = (Double(x) + (Double(column) + 0.5) / Double(taps)) / Double(side), down = (Double(y) + (Double(row) + 0.5) / Double(taps)) / Double(side)
                    sample(picture.bytes, picture.width, picture.height, across * Double(picture.width), down * Double(picture.height), &sum, share)
                }
            }
        }
        let wide = each { x, y, sum in
            for (offset, weight) in zip(offsets, weights) { sample(small, side, side, Double(x) + offset, Double(y), &sum, weight * 0.65) }
        }
        let blurred = each { x, y, sum in
            for (offset, weight) in zip(offsets, weights) { sample(wide, side, side, Double(x), Double(y) + offset, &sum, weight * 0.65) }
        }
        return each { x, y, sum in
            let at = (y * side + x) * 4, color = (Double(blurred[at]) / 255, Double(blurred[at + 1]) / 255, Double(blurred[at + 2]) / 255)
            let high = max(color.0, color.1, color.2), low = min(color.0, color.1, color.2)
            let chroma = high > 0 ? min(1, (high - low) / high * 1.3) : 0
            func channel(_ value: Double) -> Double { min(1, high * 0.7 * (1 - chroma * (high > low ? (high - value) / (high - low) : 0)) + 0.2) * 255 }
            sum = (channel(color.0), channel(color.1), channel(color.2))
        }
    }

    private static func each(_ add: (Int, Int, inout (Double, Double, Double)) -> Void) -> [UInt8] {
        (0 ..< side * side).flatMap { index in
            var sum = (0.0, 0.0, 0.0)
            add(index % side, index / side, &sum)
            return [UInt8(sum.0.rounded()), UInt8(sum.1.rounded()), UInt8(sum.2.rounded()), 255]
        }
    }

    private static func sample(_ pixels: [UInt8], _ width: Int, _ height: Int, _ x: Double, _ y: Double, _ sum: inout (Double, Double, Double), _ weight: Double) {
        let left = (x - 0.5).rounded(.down), top = (y - 0.5).rounded(.down)
        let across = x - 0.5 - left, down = y - 0.5 - top
        for (row, rowShare) in [(top, 1 - down), (top + 1, down)] {
            for (column, columnShare) in [(left, 1 - across), (left + 1, across)] {
                let at = (min(height - 1, max(0, Int(row))) * width + min(width - 1, max(0, Int(column)))) * 4, share = rowShare * columnShare * weight
                sum = (sum.0 + Double(pixels[at]) * share, sum.1 + Double(pixels[at + 1]) * share, sum.2 + Double(pixels[at + 2]) * share)
            }
        }
    }
}

final class CallVideoBackdropTests: XCTestCase {
    private func check(_ width: Int, _ height: Int, _ color: (Int, Int) -> [UInt8]) {
        let bytes = (0 ..< width * height).flatMap { color($0 % width, $0 / width) }
        let picture = CallVideoBitmap(width: width, height: height, order: .bgra, bytes: bytes)
        XCTAssertTrue(CallVideoBackdrop.pixels(of: picture) == OldBackdrop.pixels(of: picture), "\(width)x\(height)")
    }

    func testNoiseHasTheBytesOfTheOldBackdrop() {
        for (width, height) in [(1, 1), (7, 2), (33, 31), (128, 128), (320, 180)] {
            check(width, height) { _, _ in (0 ..< 4).map { _ in UInt8.random(in: 0 ... 255) } }
        }
    }

    func testShadesAndEdgesHaveTheBytesOfTheOldBackdrop() {
        for (width, height) in [(1, 9), (90, 160), (641, 359)] {
            check(width, height) { x, y in
                let square: Int = (x / 9 + y / 7) % 2 * 200
                return [UInt8(x * 255 / width), UInt8(y * 255 / height), UInt8(square), 255]
            }
        }
    }

    func testFlatAreasHaveTheBytesOfTheOldBackdrop() {
        check(128, 128) { x, y in
            let cell: Int = y / 32 * 4 + x / 32
            let level = UInt8(cell * 20 % 240 + 10)
            return y < 96 ? [level, level, level, 255] : [level, 255 - level, 10, 255]
        }
    }
}
