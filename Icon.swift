import AppKit

let icon = NSImage(size: NSSize(width: 1024,height: 1024))
icon.lockFocus()
let tile = NSBezierPath(roundedRect: NSRect(x: 100,y: 100,width: 824,height: 824),xRadius: 185,yRadius: 185)
NSGradient(starting: NSColor(red: 0.41,green: 0.42,blue: 1,alpha: 1),
           ending: NSColor(red: 0.17,green: 0.09,blue: 0.61,alpha: 1))!.draw(in: tile,angle: -65)
func polygon(_ points: [(Int,Int)], _ color: NSColor) {
    let path = NSBezierPath()
    for (index,pair) in points.enumerated() {
        let point = NSPoint(x: pair.0,y: pair.1)
        if index == 0 { path.move(to: point) } else { path.line(to: point) }
    }
    path.close()
    color.setFill()
    path.fill()
}
polygon([(420,370),(650,512),(420,654)],.white)
for sign in [-1,1] {
    polygon([(300,210),(724,210),(724,135),(300,135)].map { ($0.0,512+sign*($0.1+68)) },.white)
    polygon([(300,203),(450,203),(300,75)].map { ($0.0,512+sign*$0.1) },.cyan)
}
icon.unlockFocus()
let data = NSBitmapImageRep(data: icon.tiffRepresentation!)!.representation(using: .png,properties: [:])!
try data.write(to: URL(fileURLWithPath: ".build/icon.png"))
