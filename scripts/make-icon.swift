// Draws the app icon: swift scripts/make-icon.swift Resources/AppIcon-1024.png
import AppKit
// Modern macOS app icon: blue gradient squircle, white document card, "N" and a Markdown-style down arrow
let size: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
func c(_ h: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
// Apple grid: 824 x 824 body centred, continuous-corner radius ~ 185
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let squircle = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

// drop shadow under the body
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: c(0x000000, 0.28))
ctx.addPath(squircle); ctx.setFillColor(c(0x0A5CFF)); ctx.fillPath()
ctx.restoreGState()

// background gradient: electric blue (top) to deep blue (bottom)
ctx.saveGState()
ctx.addPath(squircle); ctx.clip()
let bg = CGGradient(colorsSpace: cs, colors: [c(0x3FA2FF), c(0x0A6CFF), c(0x0645D8)] as CFArray, locations: [0, 0.55, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 300, y: 924), end: CGPoint(x: 724, y: 100), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
// soft highlight at the top
let hl = CGGradient(colorsSpace: cs, colors: [c(0xFFFFFF, 0.22), c(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(hl, startCenter: CGPoint(x: 512, y: 980), startRadius: 0, endCenter: CGPoint(x: 512, y: 980), endRadius: 620, options: [])
ctx.restoreGState()

// document card with folded corner
let card = CGRect(x: 262, y: 196, width: 500, height: 632)
let fold: CGFloat = 130, r: CGFloat = 56
let doc = CGMutablePath()
doc.move(to: CGPoint(x: card.minX + r, y: card.minY))
doc.addLine(to: CGPoint(x: card.maxX - r, y: card.minY))
doc.addQuadCurve(to: CGPoint(x: card.maxX, y: card.minY + r), control: CGPoint(x: card.maxX, y: card.minY))
doc.addLine(to: CGPoint(x: card.maxX, y: card.maxY - fold))
doc.addLine(to: CGPoint(x: card.maxX - fold, y: card.maxY))
doc.addLine(to: CGPoint(x: card.minX + r, y: card.maxY))
doc.addQuadCurve(to: CGPoint(x: card.minX, y: card.maxY - r), control: CGPoint(x: card.minX, y: card.maxY))
doc.addLine(to: CGPoint(x: card.minX, y: card.minY + r))
doc.addQuadCurve(to: CGPoint(x: card.minX + r, y: card.minY), control: CGPoint(x: card.minX, y: card.minY))
doc.closeSubpath()
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: c(0x001A66, 0.35))
ctx.addPath(doc); ctx.setFillColor(c(0xFFFFFF)); ctx.fillPath()
ctx.restoreGState()
// folded corner flap
let flap = CGMutablePath()
flap.move(to: CGPoint(x: card.maxX - fold, y: card.maxY))
flap.addLine(to: CGPoint(x: card.maxX - fold, y: card.maxY - fold + 34))
flap.addQuadCurve(to: CGPoint(x: card.maxX - fold + 34, y: card.maxY - fold), control: CGPoint(x: card.maxX - fold, y: card.maxY - fold))
flap.addLine(to: CGPoint(x: card.maxX, y: card.maxY - fold))
flap.closeSubpath()
ctx.addPath(flap); ctx.setFillColor(c(0xCFE0FF)); ctx.fillPath()

// mark: "N" and a down arrow, in the brand blue
let blue = c(0x0A6CFF)
ctx.setFillColor(blue)
let baseY: CGFloat = 330, h: CGFloat = 250, w: CGFloat = 70   // stroke width
// N (for "Nice")
let mx: CGFloat = 318, mw: CGFloat = 230, dy: CGFloat = 104   // dy: height of the diagonal where it meets a bar
let m = CGMutablePath()
m.move(to: CGPoint(x: mx, y: baseY))
m.addLine(to: CGPoint(x: mx, y: baseY + h))
m.addLine(to: CGPoint(x: mx + w, y: baseY + h))
m.addLine(to: CGPoint(x: mx + mw - w, y: baseY + dy))
m.addLine(to: CGPoint(x: mx + mw - w, y: baseY + h))
m.addLine(to: CGPoint(x: mx + mw, y: baseY + h))
m.addLine(to: CGPoint(x: mx + mw, y: baseY))
m.addLine(to: CGPoint(x: mx + mw - w, y: baseY))
m.addLine(to: CGPoint(x: mx + w, y: baseY + h - dy))
m.addLine(to: CGPoint(x: mx + w, y: baseY))
m.closeSubpath()
ctx.addPath(m); ctx.fillPath()
// down arrow
let ax: CGFloat = 640, aw: CGFloat = 66, head: CGFloat = 128
let a = CGMutablePath()
a.move(to: CGPoint(x: ax - aw / 2, y: baseY + h))
a.addLine(to: CGPoint(x: ax + aw / 2, y: baseY + h))
a.addLine(to: CGPoint(x: ax + aw / 2, y: baseY + 104))
a.addLine(to: CGPoint(x: ax + head / 2 + 8, y: baseY + 104))
a.addLine(to: CGPoint(x: ax, y: baseY))
a.addLine(to: CGPoint(x: ax - head / 2 - 8, y: baseY + 104))
a.addLine(to: CGPoint(x: ax - aw / 2, y: baseY + 104))
a.closeSubpath()
ctx.addPath(a); ctx.fillPath()
// two light text lines under the mark
ctx.setFillColor(c(0xB9D3FF))
for (i, len) in [(0, 330.0), (1, 230.0)] {
    let y = baseY - 70 - CGFloat(i) * 52
    ctx.addPath(CGPath(roundedRect: CGRect(x: 318, y: y, width: len, height: 26), cornerWidth: 13, cornerHeight: 13, transform: nil))
    ctx.fillPath()
}
let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
