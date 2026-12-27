import AppKit
let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
NSColor(calibratedRed: 0.055, green: 0.058, blue: 0.065, alpha: 1).setFill()
NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
let yellow = NSColor(calibratedRed: 1, green: 0.86, blue: 0.35, alpha: 1)
yellow.setFill()
for bar in [NSRect(x: 300, y: 230, width: 120, height: 560), NSRect(x: 300, y: 670, width: 330, height: 120), NSRect(x: 300, y: 450, width: 270, height: 115)] {
    NSBezierPath(roundedRect: bar, xRadius: 34, yRadius: 34).fill()
}
// Four-point spark: "fikra" is an idea.
let c = NSPoint(x: 700, y: 330), long: CGFloat = 125, short: CGFloat = 30
let spark = NSBezierPath()
for i in 0..<8 {
    let a = CGFloat(i) * .pi / 4, r = i % 2 == 0 ? long : short
    let p = NSPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
    if i == 0 { spark.move(to: p) } else { spark.line(to: p) }
}
spark.close()
spark.fill()
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
let directory = URL(fileURLWithPath: "Fikragram/Assets.xcassets/AppIcon.appiconset", isDirectory: true)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent("AppIcon.png"))
try Data("""
{"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}
""".utf8).write(to: directory.appendingPathComponent("Contents.json"))
