#!/usr/bin/env swift
import AppKit

// Original vector artwork, rasterized locally. No downloaded assets.
let size = 1024
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
let background = NSBezierPath(roundedRect: NSRect(x: 48, y: 48, width: 928, height: 928), xRadius: 205, yRadius: 205)
NSColor(calibratedRed: 0.07, green: 0.11, blue: 0.15, alpha: 1).setFill()
background.fill()
let back = NSBezierPath(roundedRect: NSRect(x: 200, y: 295, width: 624, height: 400), xRadius: 55, yRadius: 55)
NSColor(calibratedRed: 0.19, green: 0.61, blue: 0.58, alpha: 1).setFill()
back.fill()
let tab = NSBezierPath(roundedRect: NSRect(x: 200, y: 610, width: 270, height: 140), xRadius: 36, yRadius: 36)
tab.fill()
let front = NSBezierPath(roundedRect: NSRect(x: 200, y: 270, width: 624, height: 350), xRadius: 55, yRadius: 55)
NSColor(calibratedRed: 0.30, green: 0.88, blue: 0.74, alpha: 1).setFill()
front.fill()
let cursor = NSBezierPath()
cursor.move(to: NSPoint(x: 510, y: 550))
cursor.line(to: NSPoint(x: 510, y: 330))
cursor.line(to: NSPoint(x: 570, y: 390))
cursor.line(to: NSPoint(x: 620, y: 290))
cursor.line(to: NSPoint(x: 672, y: 316))
cursor.line(to: NSPoint(x: 620, y: 416))
cursor.line(to: NSPoint(x: 706, y: 422))
cursor.close()
NSColor(calibratedRed: 0.07, green: 0.13, blue: 0.17, alpha: 1).setFill()
cursor.fill()
NSGraphicsContext.restoreGraphicsState()
let destination = CommandLine.arguments.dropFirst().first ?? "build/AppIcon.png"
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: destination))
