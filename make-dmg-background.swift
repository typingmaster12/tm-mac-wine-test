// Generates the DMG background image: arrow between the app icon and the
// Applications shortcut, plus an install instruction line below. Icon
// positions here must match the --icon / --app-drop-link coordinates passed
// to create-dmg in make-release-dmg.sh.
import AppKit

let width = 600
let height = 550
let iconY = 190          // vertical center of the icon row (create-dmg Y, measured from top)
let appX = 150
let appsX = 450
let arrowCenterX = (appX + appsX) / 2

let size = NSSize(width: width, height: height)
let image = NSImage(size: size)
image.lockFocus()

NSColor(calibratedWhite: 0.96, alpha: 1.0).setFill()
NSRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)).fill()

// Flip Y: create-dmg / Finder icon Y is measured from the top of the window.
func flip(_ y: Int) -> CGFloat { CGFloat(height) - CGFloat(y) }

// Arrow, centered between the two icon slots, 50% of the original size.
let arrowY = flip(iconY)
let shaftHalfLen: CGFloat = 40
let shaftThickness: CGFloat = 7
let headLen: CGFloat = 30
let x0 = CGFloat(arrowCenterX) - shaftHalfLen
let x1 = CGFloat(arrowCenterX) + shaftHalfLen - headLen

let arrowColor = NSColor(calibratedRed: 0.235, green: 0.47, blue: 0.86, alpha: 1.0)
arrowColor.setFill()

let shaft = NSBezierPath(rect: NSRect(x: x0, y: arrowY - shaftThickness, width: x1 - x0, height: shaftThickness * 2))
shaft.fill()

let head = NSBezierPath()
head.move(to: NSPoint(x: x1, y: arrowY - headLen))
head.line(to: NSPoint(x: x1, y: arrowY + headLen))
head.line(to: NSPoint(x: x1 + headLen, y: arrowY))
head.close()
head.fill()

// Install instruction text, centered under the icon row.
let text = "Drag TypingMaster to Applications to install."
let paragraph = NSMutableParagraphStyle()
paragraph.alignment = .center
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 15, weight: .medium),
    .foregroundColor: NSColor(calibratedWhite: 0.25, alpha: 1.0),
    .paragraphStyle: paragraph
]
let textY = flip(390) // 100px more whitespace above the text than before
let textRect = NSRect(x: 0, y: textY - 10, width: CGFloat(width), height: 24)
(text as NSString).draw(in: textRect, withAttributes: attrs)

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("failed to render PNG")
}
try! png.write(to: URL(fileURLWithPath: "/tmp/dmg-bg-raw.png"))
print("wrote /tmp/dmg-bg-raw.png")
