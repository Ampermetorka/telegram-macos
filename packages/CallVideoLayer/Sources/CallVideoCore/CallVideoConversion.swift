import Foundation

public struct CallVideoBitmap: Equatable {
    public enum Order: Equatable { case bgra, rgba }

    public let width: Int
    public let height: Int
    public let order: Order
    public let bytes: [UInt8]
}

public extension CallVideoFrame {
    func bitmap(_ pixels: Pixels, size: CallVideoPictureSize? = nil, order: CallVideoBitmap.Order = .bgra) -> CallVideoBitmap? {
        guard var planes = CallVideoPlanes(self, pixels), let turn = CallVideoTurn(rotationAngle, mirrorDirection) else { return nil }
        if let size {
            guard (1 ... planes.width).contains(size.width), (1 ... planes.height).contains(size.height) else { return nil }
            planes = planes.reduced(toWidth: size.width, height: size.height)
        }
        return planes.bitmap(order, turn)
    }
}

struct CallVideoPlanes {
    let width: Int
    let height: Int
    let y: [UInt8]
    let strideY: Int
    let u: [UInt8]
    let strideU: Int
    let v: [UInt8]
    let strideV: Int

    init?(_ frame: CallVideoFrame, _ pixels: CallVideoFrame.Pixels) {
        guard frame.fitsSoftwareRenderer, case let .biPlanar(size, chroma) = frame.pixelLayout, let layout = CallVideoFrame.I420Layout(width: size.width, height: size.height), layout.chroma == chroma,
              layout.acceptsI420(y: (pixels.y.count, pixels.strideY), u: (pixels.u.count, pixels.strideU), v: (pixels.v.count, pixels.strideV)) else { return nil }
        (width, height, y, strideY, u, strideU, v, strideV) = (size.width, size.height, pixels.y, pixels.strideY, pixels.u, pixels.strideU, pixels.v, pixels.strideV)
    }

    private init(width: Int, height: Int, y: [UInt8], u: [UInt8], v: [UInt8]) {
        (self.width, self.height, self.y, strideY) = (width, height, y, width)
        let chroma = width - width / 2
        (self.u, strideU, self.v, strideV) = (u, chroma, v, chroma)
    }

    func reduced(toWidth newWidth: Int, height newHeight: Int) -> CallVideoPlanes {
        guard newWidth != width || newHeight != height else { return self }
        let chroma = (width: width - width / 2, height: height - height / 2), newChroma = (width: newWidth - newWidth / 2, height: newHeight - newHeight / 2)
        return CallVideoPlanes(width: newWidth, height: newHeight,
                               y: Self.reduce(y, strideY, width, height, newWidth, newHeight),
                               u: Self.reduce(u, strideU, chroma.width, chroma.height, newChroma.width, newChroma.height),
                               v: Self.reduce(v, strideV, chroma.width, chroma.height, newChroma.width, newChroma.height))
    }

    private static func reduce(_ plane: [UInt8], _ stride: Int, _ width: Int, _ height: Int, _ newWidth: Int, _ newHeight: Int) -> [UInt8] {
        let columns = (0 ... newWidth).map { $0 * width / newWidth }
        var result = [UInt8](repeating: 0, count: newWidth * newHeight)
        for line in 0 ..< newHeight {
            let top = line * height / newHeight, bottom = (line + 1) * height / newHeight
            var sums = [UInt32](repeating: 0, count: width)
            for row in top ..< bottom {
                let base = row * stride
                for x in 0 ..< width { sums[x] &+= UInt32(plane[base + x]) }
            }
            for column in 0 ..< newWidth {
                let count = UInt32((bottom - top) * (columns[column + 1] - columns[column]))
                var sum = count / 2
                for x in columns[column] ..< columns[column + 1] { sum += sums[x] }
                result[line * newWidth + column] = UInt8(sum / count)
            }
        }
        return result
    }

    func bitmap(_ order: CallVideoBitmap.Order, _ turn: CallVideoTurn) -> CallVideoBitmap {
        let (start, across, down) = turn.path(width, height)
        let uShare: SIMD4<Int32> = order == .bgra ? SIMD4(927_990, -180_355, 0, 0) : SIMD4(0, -180_355, 927_990, 0)
        let vShare: SIMD4<Int32> = order == .bgra ? SIMD4(0, -374_342, 735_576, 0) : SIMD4(735_576, -374_342, 0, 0)
        let opaque = SIMD4<Int32>(0, 0, 0, 255 << 20) &+ (1 << 19)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        var tints = [SIMD4<Int16>](repeating: .zero, count: width - width / 2)
        for row in 0 ..< height {
            if row.isMultiple(of: 2) {
                let uBase = row / 2 * strideU, vBase = row / 2 * strideV
                for x in 0 ..< tints.count {
                    let u = Int32(self.u[uBase + x]) * 2 - 255, v = Int32(self.v[vBase + x]) * 2 - 255
                    tints[x] = SIMD4(truncatingIfNeeded: (opaque &+ uShare &* u &+ vShare &* v) &>> 20)
                }
            }
            let base = row * strideY
            var target = (start + row * down) * 4
            for x in 0 ..< width {
                let color = tints[x / 2] &+ Int16(y[base + x])
                let pixel = SIMD4<UInt8>(truncatingIfNeeded: color.clamped(lowerBound: .zero, upperBound: SIMD4(repeating: 255)))
                precondition(target >= 0 && target <= bytes.count - 4)
                bytes[target] = pixel.x
                bytes[target + 1] = pixel.y
                bytes[target + 2] = pixel.z
                bytes[target + 3] = pixel.w
                target += across * 4
            }
        }
        return CallVideoBitmap(width: turn.isQuarter ? height : width, height: turn.isQuarter ? width : height, order: order, bytes: bytes)
    }
}

struct CallVideoTurn {
    let isQuarter: Bool
    private let isBackwards: Bool
    private let isUpwards: Bool

    init?(_ angle: Float, _ mirror: CallVideoFrame.MirrorDirection) {
        let turns: (Bool, Bool, Bool)
        switch angle {
        case 0: turns = (false, false, false)
        case Float.pi / 2: turns = (true, false, true)
        case Float.pi: turns = (false, true, true)
        case Float.pi * 3 / 2: turns = (true, true, false)
        default: return nil
        }
        (isQuarter, isBackwards, isUpwards) = (turns.0, turns.1 != mirror.contains(.horizontal), turns.2 != mirror.contains(.vertical))
    }

    func path(_ width: Int, _ height: Int) -> (start: Int, across: Int, down: Int) {
        let across = isQuarter ? height : 1, down = isQuarter ? 1 : width
        return ((isBackwards ? (width - 1) * across : 0) + (isUpwards ? (height - 1) * down : 0), isBackwards ? -across : across, isUpwards ? -down : down)
    }
}
