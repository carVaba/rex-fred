import AppKit
// Renders the SF Symbols row icons. Usage: swift scripts/render-icons.swift workflow/icons
// Render SF Symbols as 128 px PNGs for Alfred rows. Neutral gray reads on light and dark themes.
let out = CommandLine.arguments[1]
let gray = NSColor(srgbRed: 0.56, green: 0.56, blue: 0.58, alpha: 1)
let icons: [(String, String, NSColor)] = [
  ("this-mac", "laptopcomputer", gray), ("remote-host", "desktopcomputer", gray),
  ("session", "terminal", gray), ("create", "plus.circle", gray),
  ("rename", "pencil", gray), ("run", "play.circle", gray), ("claude", "sparkles", gray),
  ("close", "trash", .systemRed), ("keep", "arrow.uturn.backward.circle", gray),
  ("warning", "exclamationmark.triangle", .systemOrange)]
for (name, symbol, color) in icons {
  let size: CGFloat = 128
  let config = NSImage.SymbolConfiguration(pointSize: 84, weight: .regular).applying(.init(paletteColors: [color]))
  guard let sym = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(config) else { print("missing \(symbol)"); continue }
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let s = sym.size, k = min((size * 0.8) / s.width, (size * 0.8) / s.height)
  let r = NSRect(x: (size - s.width * k) / 2, y: (size - s.height * k) / 2, width: s.width * k, height: s.height * k)
  sym.draw(in: r); NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}
print("ok")
