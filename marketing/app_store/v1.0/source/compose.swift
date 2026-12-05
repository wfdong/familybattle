import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

struct Panel: Decodable {
    let slug: String
    let headline: [String]
    let subtitle: String
    let note: String?
    let tint: String
    let accent: String
    let capture: String
    let layout: String
}
struct Format {
    let key: String
    let width: Int
    let height: Int
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let options = Array(CommandLine.arguments.dropFirst(2))
let contactOnly = options.contains("--contact-only")
let repo = options.first(where: { $0 != "--contact-only" }).map { URL(fileURLWithPath: $0, isDirectory: true) }
    ?? folder.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let design = folder.appendingPathComponent("source")
for weight in ["Regular", "SemiBold", "ExtraBold"] {
    let file = design.appendingPathComponent("fonts/NotoSans-\(weight).ttf")
    CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
}
let panels = try JSONDecoder().decode([Panel].self, from: Data(contentsOf: design.appendingPathComponent("campaign.json")))
let formats = [Format(key: "iphone", width: 1320, height: 2868),
               Format(key: "ipad", width: 2064, height: 2752),
               Format(key: "iphone_medium", width: 1206, height: 2622)]
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let navy = color("29364E")
let muted = color("47556D")
let paper = color("FFFDFA")

func color(_ hex: String, alpha: CGFloat = 1) -> CGColor {
    let rgb = Int(hex, radix: 16)!
    return CGColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                   blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}
func image(_ url: URL) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let output = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw NSError(domain: "Missing capture", code: 1, userInfo: [NSFilePathErrorKey: url.path])
    }
    return output
}
func write(_ ctx: CGContext, to url: URL) throws {
    let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(target, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(target) else {
        throw NSError(domain: "PNG output", code: 1, userInfo: [NSFilePathErrorKey: url.path])
    }
}
func canvas(_ width: Int, _ height: Int) -> CGContext {
    CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
}
func rounded(_ ctx: CGContext, _ frame: CGRect, _ radius: CGFloat, _ fill: CGColor) {
    ctx.setFillColor(fill)
    ctx.addPath(CGPath(roundedRect: frame, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.fillPath()
}
func text(_ ctx: CGContext, _ value: String, baseline: CGFloat, center: CGFloat,
          size: CGFloat, width: CGFloat, weight: String, tint: CGColor) {
    var current = size
    for _ in 0..<70 {
        let font = CTFontCreateWithName("NotoSans-\(weight)" as CFString, current, nil)
        let style = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: tint] as CFDictionary
        let str = CFAttributedStringCreate(nil, value as CFString, style)!
        let line = CTLineCreateWithAttributedString(str)
        let measured = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        if measured <= width {
            ctx.textPosition = CGPoint(x: center - measured / 2, y: baseline)
            CTLineDraw(line, ctx)
            return
        }
        current -= 1.5
    }
}
func fit(_ shot: CGImage, in frame: CGRect) -> CGRect {
    let scale = min(frame.width / CGFloat(shot.width), frame.height / CGFloat(shot.height))
    let size = CGSize(width: CGFloat(shot.width) * scale, height: CGFloat(shot.height) * scale)
    return CGRect(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2, width: size.width, height: size.height)
}
func drawCard(_ shot: CGImage, in target: CGRect, on ctx: CGContext, radius: CGFloat) {
    let body = fit(shot, in: target)
    let edge = body.insetBy(dx: -9, dy: -9)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -17), blur: 35, color: color("29364E", alpha: 0.19))
    rounded(ctx, edge, radius + 8, paper)
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: body, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(shot, in: body)
    ctx.restoreGState()
}
func crop(_ shot: CGImage, top: CGFloat, bottom: CGFloat) -> CGImage {
    let height = CGFloat(shot.height)
    let frame = CGRect(x: 0, y: (height * top).rounded(.down), width: CGFloat(shot.width),
                       height: (height * (bottom - top)).rounded(.down))
    return shot.cropping(to: frame)!
}
func shot(_ name: String, from input: URL) throws -> CGImage {
    try image(input.appendingPathComponent(name + ".png"))
}
func cutTiles(_ ids: [String], home: String, from input: URL, into frame: CGRect, on ctx: CGContext) throws {
    let base = try shot(home, from: input)
    let rectangles = try JSONDecoder().decode([String: [CGFloat]].self,
        from: Data(contentsOf: input.appendingPathComponent(home + "-cards.json")))
    let gap = frame.width * 0.035
    let wide = (frame.width - gap) / 2
    let rowCount = ids.count / 2
    let representative = rectangles[ids[0]]!
    let left = rectangles.values.map { $0[0] }.min()!
    let right = rectangles.values.map { $0[0] + $0[2] }.max()!
    // Godot can return logical coordinates while the screenshot uses physical pixels.
    let scale = CGFloat(base.width) / (left + right)
    let tall = min(wide * representative[3] / representative[2],
                   (frame.height - gap * CGFloat(rowCount - 1)) / CGFloat(rowCount))
    let gridTop = frame.midY + (tall * CGFloat(rowCount) + gap * CGFloat(rowCount - 1)) / 2
    for (index, id) in ids.enumerated() {
        let raw = rectangles[id]!
        let source = CGRect(x: raw[0] * scale, y: raw[1] * scale,
                            width: raw[2] * scale, height: raw[3] * scale).integral
        guard let tile = base.cropping(to: source), tile.width > 70, tile.height > 70 else {
            throw NSError(domain: "Wrong viewport coordinates", code: 1)
        }
        let slot = CGRect(x: frame.minX + CGFloat(index % 2) * (wide + gap),
                          y: gridTop - CGFloat(index / 2 + 1) * tall - CGFloat(index / 2) * gap,
                          width: wide, height: tall)
        drawCard(tile, in: slot, on: ctx, radius: 24)
    }
}
func writeContact(_ key: String, from directory: URL) throws {
    let cards = try panels.enumerated().map { index, panel in
        try image(directory.appendingPathComponent(String(format: "%02d", index + 1) + "-\(panel.slug).png"))
    }
    let cell: CGFloat = 350
    let gap: CGFloat = 23
    let cellHeight = (cell * CGFloat(cards[0].height) / CGFloat(cards[0].width)).rounded(.up)
    let contact = canvas(Int(4 * cell + 5 * gap), Int(2 * cellHeight + 3 * gap))
    contact.setFillColor(color("ECE8E1"))
    contact.fill(CGRect(x: 0, y: 0, width: CGFloat(contact.width), height: CGFloat(contact.height)))
    for (index, card) in cards.enumerated() {
        let x = gap + CGFloat(index % 4) * (cell + gap)
        let y = CGFloat(contact.height) - gap - CGFloat(index / 4 + 1) * cellHeight - CGFloat(index / 4) * gap
        contact.draw(card, in: fit(card, in: CGRect(x: x, y: y, width: cell, height: cellHeight)))
    }
    try write(contact, to: folder.appendingPathComponent("contact-\(key).png"))
}

if contactOnly {
    for key in ["iphone", "ipad"] {
        try writeContact(key, from: folder.appendingPathComponent(key))
    }
    exit(EXIT_SUCCESS)
}

let mascot = try image(repo.appendingPathComponent("family-battle/assets/illustrations/launch_mascots.png"))

for format in formats {
    let input = folder.appendingPathComponent("raw_captures/\(format.key)")
    let output = folder.appendingPathComponent(format.key)
    guard FileManager.default.fileExists(atPath: input.appendingPathComponent("home-free.png").path) else { continue }
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    let tablet = format.key == "ipad"
    let units = CGFloat(format.width) / (tablet ? 2064 : 1320)
    let width = CGFloat(format.width)
    let height = CGFloat(format.height)
    let chosen = format.key == "iphone_medium" ? Array(panels.prefix(1)) : panels
    for (index, panel) in chosen.enumerated() {
        let ctx = canvas(format.width, format.height)
        ctx.setFillColor(color(panel.tint))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setStrokeColor(color(panel.accent, alpha: 0.27))
        ctx.setLineWidth(4 * units)
        for radius in stride(from: width * 0.54, through: width * 0.92, by: width * 0.064) {
            ctx.strokeEllipse(in: CGRect(x: width * 0.96 - radius, y: height * 0.81 - radius,
                                        width: radius * 2, height: radius * 2))
        }
        let mist = CGRect(x: width * 0.08, y: -height * 0.36, width: width * 0.84, height: height * 0.72)
        ctx.setFillColor(color("FFFFFF", alpha: 0.26))
        ctx.fillEllipse(in: mist)

        let logoTop: CGFloat = tablet ? 174 : 190 * units
        let logoHeight: CGFloat = tablet ? 105 : 99 * units
        ctx.draw(mascot, in: fit(mascot, in: CGRect(x: width / 2 - logoHeight * 0.86,
                 y: height - logoTop, width: logoHeight * 1.72, height: logoHeight)))
        let headlineTop: CGFloat = tablet ? 280 : 311 * units
        let headlineSize: CGFloat = tablet ? 114 : 110 * units
        let headlineStep: CGFloat = tablet ? 118 : 117 * units
        for (row, line) in panel.headline.enumerated() {
            text(ctx, line, baseline: height - headlineTop - CGFloat(row) * headlineStep,
                 center: width / 2, size: headlineSize, width: width * 0.86, weight: "ExtraBold", tint: navy)
        }
        let subTop: CGFloat = tablet ? 478 : 500 * units
        text(ctx, panel.subtitle, baseline: height - subTop, center: width / 2,
             size: tablet ? 56 : 53 * units, width: width * 0.88, weight: "SemiBold", tint: navy)
        if let note = panel.note {
            text(ctx, note, baseline: height - (tablet ? 550 : 565 * units), center: width / 2,
                 size: tablet ? 39 : 37 * units, width: width * 0.89, weight: "SemiBold", tint: muted)
        }
        let top: CGFloat = tablet ? 620 : 635 * units
        let foot = (tablet ? 106 : 102) * units
        let stage = CGRect(x: width * (tablet ? 0.075 : 0.055), y: foot,
                           width: width * (tablet ? 0.85 : 0.89), height: height - top - foot)
        switch panel.layout {
        case "free":
            let free = ["tap_battle", "air_hockey", "tic_tac_toe", "fishing_battle"]
            let area = stage.insetBy(dx: width * 0.018, dy: stage.height * 0.073)
            try cutTiles(free, home: "home-free", from: input, into: area, on: ctx)
        case "full":
            let cup = try shot(panel.capture, from: input)
            let cups = crop(cup, top: tablet ? 0.01 : 0.07, bottom: 0.35)
            let middle = CGRect(x: stage.minX, y: stage.minY + stage.height * 0.39,
                                width: stage.width, height: stage.height * 0.54)
            drawCard(cups, in: middle, on: ctx, radius: 55 * units)
            let titles = CGRect(x: stage.minX, y: stage.minY + stage.height * 0.02,
                                width: stage.width, height: stage.height * 0.36)
            try cutTiles(["reaction_battle", "sumo_battle"], home: "home-full", from: input, into: titles, on: ctx)
        default:
            let raw = try shot(panel.capture, from: input)
            let media: CGImage
            switch panel.capture {
            case "home-free": media = crop(raw, top: 0.02, bottom: tablet ? 0.87 : 0.92)
            case "family-setup": media = crop(raw, top: 0.02, bottom: tablet ? 0.89 : 0.83)
            case "championship": media = crop(raw, top: 0.02, bottom: tablet ? 0.93 : 0.89)
            case "computer-difficulty": media = crop(raw, top: 0.02, bottom: tablet ? 0.77 : 0.70)
            default: media = raw
            }
            drawCard(media, in: stage, on: ctx, radius: 58 * units)
        }
        let file = output.appendingPathComponent(String(format: "%02d", index + 1) + "-\(panel.slug).png")
        try write(ctx, to: file)
        print(file.path)
    }
    if chosen.count == 8 {
        try writeContact(format.key, from: output)
    }
}
