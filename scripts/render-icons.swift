import AppKit
// Renders the row icons as 128 px PNGs. Usage: swift scripts/render-icons.swift workflow/icons
// SF Symbols for actions, and single-color logos for remote host systems (scripts/logos, Simple Icons, CC0).
// Neutral gray reads on light and dark themes. Red marks the only destructive action, orange a session that waits.
let out = CommandLine.arguments[1]
let logos = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().appendingPathComponent("logos").path
let gray = NSColor(srgbRed: 0.56, green: 0.56, blue: 0.58, alpha: 1)
let size: CGFloat = 128

enum Source { case symbol(String), svg(String) }
let icons: [(String, Source, NSColor, CGFloat)] = [
  ("this-mac", .symbol("laptopcomputer"), gray, 0.8), ("remote-host", .symbol("desktopcomputer"), gray, 0.8),
  ("os-macos", .symbol("apple.logo"), gray, 0.62), ("os-linux", .svg("linux"), gray, 0.62),
  ("os-windows", .svg("windows"), gray, 0.56),
  ("session", .symbol("terminal"), gray, 0.8), ("session-waiting", .symbol("terminal"), .systemOrange, 0.8), ("create", .symbol("plus.circle"), gray, 0.8),
  ("rename", .symbol("pencil"), gray, 0.8), ("run", .symbol("play.circle"), gray, 0.8),
  ("claude", .symbol("sparkles"), gray, 0.8), ("close", .symbol("trash"), .systemRed, 0.8),
  ("keep", .symbol("arrow.uturn.backward.circle"), gray, 0.8),
  ("warning", .symbol("exclamationmark.triangle"), .systemOrange, 0.8)]

func image(_ source: Source, _ color: NSColor) -> NSImage? {
  switch source {
  case .symbol(let name):
    let config = NSImage.SymbolConfiguration(pointSize: 84, weight: .regular).applying(.init(paletteColors: [color]))
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
  case .svg(let name):
    // The SVG has no fill, so it draws black. Tint it by filling over its own shape.
    guard let svg = NSImage(contentsOfFile: "\(logos)/\(name).svg") else { return nil }
    let big = NSSize(width: 256, height: 256)
    return NSImage(size: big, flipped: false) { rect in
      svg.draw(in: rect); color.set(); rect.fill(using: .sourceAtop); return true
    }
  }
}

for (name, source, color, fill) in icons {
  guard let img = image(source, color) else { print("missing \(name)"); continue }
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let s = img.size, k = min((size * fill) / s.width, (size * fill) / s.height)
  img.draw(in: NSRect(x: (size - s.width * k) / 2, y: (size - s.height * k) / 2, width: s.width * k, height: s.height * k))
  NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}
print("ok")
