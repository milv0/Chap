import AppKit

// Chap 앱 아이콘(픽셀 물범) 생성기. 1024×1024 PNG 하나를 만든다.
// 실행: xcrun swift assets/icons/make-app-icon.swift [출력 경로]
// icns로 굽는 법은 같은 폴더의 README.md를 본다.
// 그림은 Sources/ChapCore/ChapMascot.swift의 격자, 색은 DESIGN.md의 마스코트 잉크와 같다.
// 흰 타일 위에 물범 하나, 그 아래 옅은 그림자 한 줄. 다시 뽑아도 같은 그림이 나온다.

// ChapMascot 격자 (앱과 같은 그림, 쉬는 자세).
let rows = [
    ".....oooo...............",
    "....owwwwoo.............",
    "...owwwwwwwo............",
    "..owwwwwwwwwoooo........",
    "..owewwewwwwwwwwoo......",
    "..owwwwwwwwwwwwwwwo.....",
    "..owwoowwwwwwwwwwwwo..oo",
    ".oswwwwwwwwwwwwwwwwwoowo",
    "oswswwwwwwwwwwwwwwwwwwo.",
    "ossoossswwwwwwwwsssssswo",
    ".oo..oosssssssssooooooo.",
    ".......ooooooooo........",
]
let spriteW = 24
let spriteH = 12

func color(_ hex: String, alpha: CGFloat = 1) -> NSColor {
    var v: UInt64 = 0
    Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&v)
    return NSColor(
        srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
        blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
}

let outline = color("#161A30")
let body = color("#FFFFFF")
let shade = color("#B0BED8")
let tile = color("#F7F8FC")
let groundShadow = color("#D5DCEA")

func ink(_ c: Character) -> NSColor? {
    switch c {
    case "o", "e": return outline
    case "w": return body
    case "s": return shade
    default: return nil
    }
}

// macOS 아이콘 격자: 1024 캔버스 안에 824 본체(사방 여백 100)와 아래로 지는 그림자.
let side: CGFloat = 1024
let bodyRect = NSRect(x: 100, y: 100, width: 824, height: 824)
let pixel: CGFloat = 32
/// 그림자 줄이 덮는 물범 열 (배 아래, 앞발 끝부터 꼬리 앞까지).
let shadowColumns = 4...20

/// 초타원(n = 5)으로 Apple 아이콘의 연속 곡률 모서리를 근사한다.
func squircle(_ r: NSRect, n: CGFloat = 5) -> NSBezierPath {
    let path = NSBezierPath()
    let steps = 720
    for i in 0...steps {
        let t = CGFloat(i) / CGFloat(steps) * 2 * .pi
        let c = cos(t)
        let s = sin(t)
        let x = r.midX + r.width / 2 * (c < 0 ? -1 : 1) * pow(abs(c), 2 / n)
        let y = r.midY + r.height / 2 * (s < 0 ? -1 : 1) * pow(abs(s), 2 / n)
        if i == 0 { path.move(to: NSPoint(x: x, y: y)) } else { path.line(to: NSPoint(x: x, y: y)) }
    }
    path.close()
    return path
}

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side), bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: side, height: side)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current?.imageInterpolation = .none

let tilePath = squircle(bodyRect)
NSGraphicsContext.saveGraphicsState()
let dropShadow = NSShadow()
dropShadow.shadowColor = color("#000000", alpha: 0.35)
dropShadow.shadowBlurRadius = 28
dropShadow.shadowOffset = NSSize(width: 0, height: -12)
dropShadow.set()
tile.setFill()
tilePath.fill()
NSGraphicsContext.restoreGraphicsState()

tilePath.addClip()
tile.setFill()
tilePath.fill()

// 물범 12줄 + 그림자 1줄 묶음을 본체 가운데에 둔다.
let originX = (side - CGFloat(spriteW) * pixel) / 2
let blockTop = (side + CGFloat(spriteH + 1) * pixel) / 2

func fill(x: Int, y: Int, _ nsColor: NSColor) {
    nsColor.setFill()
    NSBezierPath(
        rect: NSRect(
            x: originX + CGFloat(x) * pixel, y: blockTop - CGFloat(y + 1) * pixel,
            width: pixel, height: pixel)
    ).fill()
}

for x in shadowColumns { fill(x: x, y: spriteH, groundShadow) }
for (y, row) in rows.enumerated() {
    for (x, char) in row.enumerated() {
        if let nsColor = ink(char) { fill(x: x, y: y, nsColor) }
    }
}

NSGraphicsContext.restoreGraphicsState()
let output =
    CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath + "/app-icon-1024.png"
guard let png = rep.representation(using: .png, properties: [:]) else {
    print("could not encode PNG")
    exit(1)
}
do {
    try png.write(to: URL(fileURLWithPath: output))
} catch {
    print("could not write \(output): \(error.localizedDescription)")
    exit(1)
}
print("wrote", output)
