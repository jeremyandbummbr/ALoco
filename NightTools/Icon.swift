import AppKit
// The same silhouette is used on the map and the home screen.
let icon = NSImage(size: NSSize(width:1024,height:1024))
icon.lockFocus()
let night = NSColor(srgbRed:0.025,green:0.072,blue:0.16,alpha:1)
NSGradient(starting:NSColor(srgbRed:0.05,green:0.27,blue:0.39,alpha:1),ending:night)!.draw(in:NSRect(x:0,y:0,width:1024,height:1024),angle:-75)
let glow = NSColor(srgbRed:0.35,green:0.96,blue:0.85,alpha:1)
func disc(_ x:Int,_ y:Int,_ r:Int,_ color:NSColor){
 color.setFill()
 NSBezierPath(ovalIn:NSRect(x:x-r,y:y-r,width:r*2,height:r*2)).fill()
}
for r in [460,390,330] {
 let ring=NSBezierPath(ovalIn:NSRect(x:512-r,y:512-r,width:r*2,height:r*2))
 glow.withAlphaComponent(0.16).setStroke()
 ring.lineWidth=3
 ring.stroke()
}
let shape=NSBezierPath()
shape.move(to:.init(x:512,y:133))
shape.curve(to:.init(x:184,y:790),controlPoint1:.init(x:230,y:373),controlPoint2:.init(x:178,y:385))
shape.line(to:.init(x:345,y:704))
shape.curve(to:.init(x:679,y:704),controlPoint1:.init(x:461,y:762),controlPoint2:.init(x:563,y:762))
shape.line(to:.init(x:840,y:790))
shape.curve(to:.init(x:512,y:133),controlPoint1:.init(x:846,y:385),controlPoint2:.init(x:794,y:373))
shape.close()
NSGradient(starting:.white,ending:glow)!.draw(in:shape,angle:-90)
for x in [380,644] {
 disc(x,529,130,night)
 disc(x,529,67,glow)
 disc(x,529,40,night)
 disc(x+17,550,15,.white)
}
let beak=NSBezierPath()
beak.move(to:.init(x:467,y:413))
beak.line(to:.init(x:557,y:413))
beak.line(to:.init(x:512,y:337))
beak.close()
night.setFill()
beak.fill()
icon.unlockFocus()
let bitmap=NSBitmapImageRep(data:icon.tiffRepresentation!)!
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
