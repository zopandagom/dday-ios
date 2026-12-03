// 시뮬레이터 캡처 PNG 의 알파 채널을 없앤다 (App Store 스크린샷은 알파가 없어야 한다).
// 부르는 곳: Tools/Screenshots/capture.sh. 참조: docs/PRODUCT.md §3 "태그 출시".
//
// 사용: xcrun swift Tools/Screenshots/flatten.swift <입력.png> <출력.png>
//   ImageIO 로 읽어 알파 없는 8bit 컨텍스트(noneSkipLast, 원본 색 공간 — 없으면 sRGB)에 그리고 PNG 로 쓴다.
//   시뮬레이터 캡처는 왼쪽 위 3×3 화소가 불투명한 검은색으로 찍힌다(iOS 27.0 iPhone 17 Pro Max 시뮬레이터에서 본 값).
//   그 칸을 바로 옆 (3,3) 화소 색으로 덮는다. 나머지 화소는 그대로다.
//   크기는 바꾸지 않는다. 실패하면 stderr 에 한 줄을 쓰고 1 로 끝난다.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("flatten: \(message)\n".utf8))
  exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else { fail("사용: flatten.swift <입력.png> <출력.png>") }
let inputURL = URL(fileURLWithPath: arguments[1])
let outputURL = URL(fileURLWithPath: arguments[2])

guard
  let source = CGImageSourceCreateWithURL(inputURL as CFURL, nil),
  let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
else { fail("이미지를 읽지 못했습니다: \(inputURL.path)") }

let colorSpace: CGColorSpace
if let original = image.colorSpace, original.model == .rgb {
  colorSpace = original
} else if let sRGB = CGColorSpace(name: CGColorSpace.sRGB) {
  colorSpace = sRGB
} else {
  fail("색 공간을 만들지 못했습니다")
}

guard
  let context = CGContext(
    data: nil,
    width: image.width,
    height: image.height,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
  )
else { fail("그리기 컨텍스트를 만들지 못했습니다") }

// 왼쪽 위에서 (3,3) 화소 하나를 1×1 컨텍스트에 그려 배경색을 얻는다 (CG 좌표는 아래가 원점).
guard
  let sample = CGContext(
    data: nil,
    width: 1,
    height: 1,
    bitsPerComponent: 8,
    bytesPerRow: 4,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
  )
else { fail("색을 읽을 컨텍스트를 만들지 못했습니다") }
let samplePoint = 3
sample.draw(image, in: CGRect(
  x: -samplePoint,
  y: -(image.height - 1 - samplePoint),
  width: image.width,
  height: image.height
))
guard let samplePixel = sample.data?.assumingMemoryBound(to: UInt8.self) else { fail("배경색을 읽지 못했습니다") }
let background = (0 ..< 3).map { CGFloat(samplePixel[$0]) / 255 }
guard let fillColor = CGColor(colorSpace: colorSpace, components: background + [1]) else {
  fail("배경색을 만들지 못했습니다")
}

context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
context.setFillColor(fillColor)
context.fill(CGRect(x: 0, y: image.height - samplePoint, width: samplePoint, height: samplePoint))

guard
  let flattened = context.makeImage(),
  let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, UTType.png.identifier as CFString, 1, nil)
else { fail("출력을 준비하지 못했습니다: \(outputURL.path)") }

CGImageDestinationAddImage(destination, flattened, nil)
guard CGImageDestinationFinalize(destination) else { fail("PNG 를 쓰지 못했습니다: \(outputURL.path)") }
