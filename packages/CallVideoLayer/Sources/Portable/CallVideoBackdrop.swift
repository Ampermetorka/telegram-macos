import CallVideoCore
import Foundation

enum CallVideoBackdrop {
    static let side = 128
    static let opacity: Float = 0.2
    private static let taps = 4
    private static let offsets = [-5.227545617192816, -3.3147990233346842, -1.4174297935376852, 0.47225076494548685, 2.364576440741639, 4.268941421369995, 6]
    private static let weights = [0.015167713616041436, 0.10117053983645591, 0.2894431725427234, 0.3570581167968804, 0.19014435646109845, 0.0435647539906345, 0.0034513467561660305]
    private static let dimming = 0.65
    private static let brightness = 0.7
    private static let saturation = 1.3
    private static let overlay = 0.2
    private static let blurStops = (0 ..< side).flatMap { place in
        zip(offsets, weights).map { offset, weight in
            let at = Double(place) + offset - 0.5, first = at.rounded(.down), share = at - first
            return (first: near(Int(first), side), second: near(Int(first) + 1, side), firstShare: (1 - share) * 0.5 * (weight * dimming), secondShare: share * 0.5 * (weight * dimming))
        }
    }

    static func pixels(of picture: CallVideoBitmap) -> [UInt8] {
        let small = downscaled(picture.bytes, picture.width, picture.height)
        return toned(blurred(blurred(small, across: true), across: false))
    }

    private static func near(_ index: Int, _ length: Int) -> Int { min(length - 1, max(0, index)) }

    private static func rounded(_ value: Double) -> Int {
        let whole = Int(value)
        return value - Double(whole) >= 0.5 ? whole + 1 : whole
    }

    private static func stops(_ length: Int) -> [[(index: Int, weight: UInt32)]] {
        (0 ..< side).map { place in
            (0 ..< taps).flatMap { tap in
                let at = (place * taps * 2 + tap * 2 + 1) * length - side * taps
                let first = at >> 10, share = UInt32(at & 1023)
                return [(near(first, length), 1024 - share), (near(first + 1, length), share)]
            }
        }
    }

    private static func downscaled(_ pixels: [UInt8], _ width: Int, _ height: Int) -> [SIMD4<Double>] {
        let columns = stops(width)
        return stops(height).flatMap { rows in
            var sums = [UInt32](repeating: 0, count: width * 4)
            for (row, weight) in rows {
                let base = row * width * 4
                for index in 0 ..< width * 4 { sums[index] &+= UInt32(pixels[base + index]) &* weight }
            }
            return columns.map { taps in
                var color = SIMD4<UInt32>(repeating: 1 << 23)
                for (column, weight) in taps {
                    let at = column * 4
                    color &+= SIMD4(sums[at], sums[at + 1], sums[at + 2], 0) &* weight
                }
                return SIMD4<Double>(color &>> 24)
            }
        }
    }

    private static func blurred(_ pixels: [SIMD4<Double>], across: Bool) -> [SIMD4<Double>] {
        let stops = blurStops, step = across ? 1 : side, lineStep = across ? side : 1
        var result = pixels
        for line in 0 ..< side {
            let near = max(0, line - 1) * lineStep, far = line * lineStep
            for place in 0 ..< side {
                var sum = SIMD4<Double>.zero
                for index in place * offsets.count ..< (place + 1) * offsets.count {
                    let stop = stops[index], first = stop.first &* step, second = stop.second &* step
                    let topRight = pixels[near &+ second] * stop.secondShare, bottomLeft = pixels[far &+ first] * stop.firstShare
                    sum += pixels[near &+ first] * stop.firstShare
                    sum += across ? topRight : bottomLeft
                    sum += across ? bottomLeft : topRight
                    sum += pixels[far &+ second] * stop.secondShare
                }
                result[far + place * step] = SIMD4(Double(rounded(sum.x)), Double(rounded(sum.y)), Double(rounded(sum.z)), 0)
            }
        }
        return result
    }

    private static func toned(_ pixels: [SIMD4<Double>]) -> [UInt8] {
        var result = [UInt8](repeating: 255, count: pixels.count * 4)
        for (index, pixel) in pixels.enumerated() {
            let color = pixel / 255
            let high = max(color.x, color.y, color.z), low = min(color.x, color.y, color.z)
            let chroma = high > 0 ? min(1, (high - low) / high * saturation) : 0
            let distance = high > low ? (high - color) / (high - low) : .zero
            let shown = (high * brightness * (1 - chroma * distance) + overlay) * 255
            result[index * 4] = UInt8(rounded(shown.x))
            result[index * 4 + 1] = UInt8(rounded(shown.y))
            result[index * 4 + 2] = UInt8(rounded(shown.z))
        }
        return result
    }
}
