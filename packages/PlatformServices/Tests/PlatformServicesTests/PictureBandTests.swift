import Foundation
@testable import PlatformServices
import XCTest

final class PictureBandTests: XCTestCase {
    private let pictures = Platform.headless().pictures
    private let width = 320, height = 240

    private func photo(opaque: Bool) throws -> PlatformPicture {
        var data = Data(capacity: width * height * 4)
        for y in 0 ..< height {
            for x in 0 ..< width {
                let alpha = opaque ? 255 : 40 + (x + 2 * y) % 216, noise = (x &* 7919 ^ y &* 104_729) >> 3 & 15
                for value in [x * 240 / width + noise, y * 240 / height + noise, (x + y) % 241 + noise] { data.append(UInt8(value * alpha / 255)) }
                data.append(UInt8(alpha))
            }
        }
        return pictures.picture(try XCTUnwrap(PlatformImage(width: width, height: height, pixels: PlatformPixels(premultipliedRGBA: data, colorSpace: .sRGB))))
    }

    private var steps: [(String, (PlatformPicture) -> PlatformPicture)] {
        let colors: [Float] = [0, 0.1, 0, 1, 0.9, 0.1, 0, 1, 0, 0.8, 0.1, 1, 1, 0.9, 0, 1, 0, 0, 0.7, 1, 0.8, 0, 1, 1, 0.1, 1, 0.9, 1, 1, 1, 0.9, 1]
        let cube = Data(colors.flatMap { color in (0 ..< 4).map { UInt8(truncatingIfNeeded: color.bitPattern >> (8 * $0)) } })
        var adjustments = PlatformPictureAdjustments()
        (adjustments.shadows, adjustments.exposure, adjustments.warmth, adjustments.vignette) = (0.4, 0.3, -0.2, 0.7)
        let values = adjustments
        return [
            ("adjustments", { $0.applying(.adjustments(values)) }),
            ("light", { $0.applying(.highlightShadow(highlights: 0.4, shadows: 0.5)).applying(.temperature(neutral: 6500, target: 5000)) }),
            ("cube", { $0.applying(.colorCube(cube, dimension: 2)) }),
            ("grain", { $0.applying(.vignetteAndGrain(vignette: 0.6, grain: 0.3)) }),
            ("reduced", { $0.transformed(by: AffineTransform(scale: 0.8)).applying(.vignetteAndGrain(vignette: 0.6, grain: 0)) }),
            ("blurred twice", { $0.applying(.blur(sigma: 1)).applying(.dissolve($0.applying(.blur(sigma: 2)), amount: 0.5)) })
        ]
    }

    private func drawn(_ picture: PlatformPicture, _ frame: CGRect, _ renderer: PlatformPictureRenderer) throws -> Data {
        try XCTUnwrap(renderer.image(picture, in: frame)?.pixels).premultipliedRGBA
    }

    func testTwoBlursInOnePictureStayApart() throws {
        let source = try photo(opaque: true), renderer = pictures.renderer(managesColor: true)
        let soft = source.applying(.blur(sigma: 2)), both = source.applying(.blur(sigma: 1)).applying(.dissolve(soft, amount: 1))
        XCTAssertTrue(try drawn(both, source.extent, renderer) == drawn(soft, source.extent, renderer))
    }

    func testAWholePictureIsTheSameAsItsStrips() throws {
        for opaque in [true, false] {
            let source = try photo(opaque: opaque), renderer = pictures.renderer(managesColor: opaque)
            for (name, step) in steps {
                let picture = step(source), extent = picture.extent
                let strips = try stride(from: extent.maxY, to: extent.minY, by: -60).map { top in
                    try drawn(picture, CGRect(x: extent.minX, y: max(extent.minY, top - 60), width: extent.width, height: min(60, top - extent.minY)), renderer)
                }
                XCTAssertTrue(try drawn(picture, extent, renderer) == strips.reduce(into: Data()) { $0.append($1) }, "\(name), opaque \(opaque)")
            }
        }
    }
}
