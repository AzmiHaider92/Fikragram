import AppKit
let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
NSColor(calibratedRed: 0.055, green: 0.058, blue: 0.065, alpha: 1).setFill()
NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
let yellow = NSColor(calibratedRed: 1, green: 0.86, blue: 0.35, alpha: 1)
yellow.setStroke()
let arc = NSBezierPath()
arc.lineWidth = 66
arc.lineCapStyle = .round
arc.appendArc(withCenter: NSPoint(x: 512, y: 570), radius: 205, startAngle: 180, endAngle: 360)
arc.stroke()
for degrees in [30.0, 60, 90, 120, 150] {
    let a = degrees * .pi / 180
    let ray = NSBezierPath()
    ray.lineWidth = 48
    ray.lineCapStyle = .round
    ray.move(to: NSPoint(x: 512 + cos(a) * 280, y: 505 + sin(a) * 230))
    ray.line(to: NSPoint(x: 512 + cos(a) * 350, y: 505 + sin(a) * 310))
    ray.stroke()
}
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
let directory = URL(fileURLWithPath: "Undim/Assets.xcassets/AppIcon.appiconset", isDirectory: true)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent("AppIcon.png"))
try Data("""
{"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}
""".utf8).write(to: directory.appendingPathComponent("Contents.json"))
