import Darwin
import Foundation
import CoreGraphics
import ImageIO

struct Shot: Decodable {
    var file: String
    var cropX: Double?
    var cropY: Double?
    var anchorX: Double
    var anchorY: Double
    var inset: Double
    var hold: Double?
}

struct Project: Decodable {
    var width: Int
    var height: Int
    var fps: Int
    var seconds: Double
    var shots: [Shot]
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let args = CommandLine.arguments
guard (4...5).contains(args.count) else {
    fail("Usage: render project.json output.mp4 /absolute/path/to/ffmpeg [prepared-audio]")
}
let configURL = URL(fileURLWithPath: args[1])
guard args[3].hasPrefix("/"), FileManager.default.isExecutableFile(atPath: args[3]) else {
    fail("Supply the absolute path to an executable FFmpeg.")
}
guard !FileManager.default.fileExists(atPath: args[2]) else {
    fail("Output already exists. Choose a new path: \(args[2])")
}
let project = try JSONDecoder().decode(Project.self, from: Data(contentsOf: configURL))
let w = project.width, h = project.height, fps = project.fps
let shots = project.shots
guard w > 0, h > 0, w % 2 == 0, h % 2 == 0, fps > 0, project.seconds > 0, shots.count >= 2 else {
    fail("Use positive even dimensions, a positive frame rate and duration, and at least two photos.")
}
let totalFrames = Int((project.seconds * Double(fps)).rounded())
let clipDuration = Double(totalFrames) / Double(fps)
for shot in shots {
    let edge = shot.inset/2
    guard (0.02...0.9).contains(shot.inset),
          shot.anchorX >= edge, shot.anchorX <= 1-edge,
          shot.anchorY >= edge, shot.anchorY <= 1-edge,
          (shot.hold ?? 0.15) >= 0 else {
        fail("Inset and anchor must fit the receiving frame: \(shot.file)")
    }
}
let color = CGColorSpace(name:CGColorSpace.sRGB)!
let flags = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
func canvas() -> CGContext {
    let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:color,bitmapInfo:flags)!
    ctx.interpolationQuality = .high
    return ctx
}

let plates = shots.map { shot -> CGImage in
    let url = URL(fileURLWithPath: shot.file, relativeTo: configURL.deletingLastPathComponent()).standardizedFileURL
    guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),
          let image = CGImageSourceCreateThumbnailAtIndex(source,0,[
            kCGImageSourceCreateThumbnailFromImageAlways:true,
            kCGImageSourceCreateThumbnailWithTransform:true,
            kCGImageSourceThumbnailMaxPixelSize:max(w,h)*2
          ] as CFDictionary) else {
        fail("Unable to read photo: \(url.path)")
    }
    let ctx = canvas()
    let scale = max(Double(w)/Double(image.width), Double(h)/Double(image.height))
    let iw = Double(image.width)*scale, ih = Double(image.height)*scale
    let dx = min(0,max(Double(w)-iw, Double(w)*0.5-iw*(shot.cropX ?? 0.5)))
    ctx.draw(image,in:CGRect(x:dx,y:min(0,max(Double(h)-ih,Double(h)*0.5-ih*(1-(shot.cropY ?? 0.5)))),width:iw,height:ih))
    return ctx.makeImage()!
}

let encoder = Process()
let pipe = Pipe()
encoder.executableURL = URL(fileURLWithPath:args[3])
encoder.standardInput = pipe
let audio = args.count == 5
let inputs = audio ? ["-i",args[4],"-map","0:v:0","-map","1:a:0","-c:a","aac","-b:a","320k"] : []
encoder.arguments = [
    "-hide_banner","-loglevel","error","-n",
    "-f","rawvideo","-pixel_format","bgra","-video_size","\(w)x\(h)","-framerate","\(fps)","-i","pipe:0"
] + inputs + [
    "-t","\(clipDuration)","-c:v","libx264","-preset","veryfast","-crf","18","-pix_fmt","yuv420p",
    "-vf","scale=out_color_matrix=bt709","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",
    "-movflags","+faststart",args[2]
]

let output = canvas()
func smooth(_ value: Double) -> Double {
    let t = min(1,max(0,value))
    return t*t*(3-2*t)
}
func insetRect(_ shot: Shot) -> CGRect {
    let size = shot.inset
    return CGRect(x:shot.anchorX-size/2,y:1-shot.anchorY-size/2,width:size,height:size)
}
func pixels(_ rect: CGRect) -> CGRect {
    CGRect(x:rect.minX*Double(w),y:rect.minY*Double(h),width:rect.width*Double(w),height:rect.height*Double(h))
}
func carry(_ frame: CGRect, _ inner: CGRect) -> CGRect {
    CGRect(x:frame.minX+inner.minX*frame.width,y:frame.minY+inner.minY*frame.height,
           width:frame.width*inner.width,height:frame.height*inner.height)
}
let featherWidth = 384, featherHeight = 672
let feather = Data((0..<(featherWidth*featherHeight)).map { i -> UInt8 in
    let x = Double(i%featherWidth), y = Double(i/featherWidth)
    let ex = min(x,Double(featherWidth-1)-x)/Double(featherWidth)
    let ey = min(y,Double(featherHeight-1)-y)/Double(featherHeight)
    return UInt8((255*smooth(min(ex,ey*1.35)/0.045)).rounded())
})
let edgeMask = CGImage(width:featherWidth,height:featherHeight,bitsPerComponent:8,bitsPerPixel:8,
    bytesPerRow:featherWidth,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:[],
    provider:CGDataProvider(data:feather as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
func drawFeathered(_ image: CGImage, in rect: CGRect, opacity: Double = 1) {
    output.saveGState()
    output.clip(to:rect,mask:edgeMask)
    output.setAlpha(opacity)
    output.draw(image,in:rect)
    output.restoreGState()
}
let lensChange = shots.indices.map { -log(shots[($0+1)%shots.count].inset) }
let totalTravel = lensChange.reduce(0,+)
var breakpoints = [0.0]
for distance in lensChange { breakpoints.append(breakpoints.last!+distance/totalTravel) }

let holdSeconds = shots.map { $0.hold ?? 0.15 }
for i in shots.indices {
    if (breakpoints[i+1]-breakpoints[i])*clipDuration-holdSeconds[i] < 1/Double(fps) {
        fail("Photo \(i+1) has insufficient travel time. Increase duration or reduce its hold.")
    }
}
signal(SIGPIPE, SIG_IGN)
try encoder.run()

func distanceAt(_ elapsed: Double, duration: Double, hold: Double) -> Double {
    let travel = duration-hold
    let t = min(1,max(0,(elapsed-hold)/travel))
    let accelerate = 0.18, brake = 0.14
    let normalization = 1-(accelerate+brake)/2
    func rampDistance(_ v: Double) -> Double {
        v*v*v*(1-v/2)
    }
    if t < accelerate {
        return accelerate*rampDistance(t/accelerate)/normalization
    }
    if t > 1-brake {
        return 1-brake*rampDistance((1-t)/brake)/normalization
    }
    return (t-accelerate/2)/normalization
}

var i = 0
for frameNumber in 0..<totalFrames {
    autoreleasepool {
        let time = Double(frameNumber)/Double(totalFrames)
        while i+1 < shots.count && time >= breakpoints[i+1] { i += 1 }
        let previous = (i+shots.count-1)%shots.count
        let next = (i+1)%shots.count
        let elapsed = (time-breakpoints[i])*clipDuration
        let duration = (breakpoints[i+1]-breakpoints[i])*clipDuration
        let phase = distanceAt(elapsed,duration:duration,hold:holdSeconds[i])
        let targetWindow = insetRect(shots[next])
        let oldWindow = insetRect(shots[i])
        let scale = exp(-lensChange[i]*phase)
        let cameraScale = scale/targetWindow.width
        let pivotX = targetWindow.minX/(1-targetWindow.width)
        let pivotY = targetWindow.minY/(1-targetWindow.height)

        // A fixed pivot keeps the inset center on a straight line.
        let bgX = (1-cameraScale)*pivotX
        let bgY = (1-cameraScale)*pivotY
        let bg = CGRect(x:bgX,y:bgY,width:cameraScale,height:cameraScale)
        let active = carry(bg,targetWindow)
        output.draw(plates[next],in:pixels(bg))

        // At a handoff the current photo already has a single inset.
        // Uncover the photo beneath that inset early during the next pull-back.
        let softened = smooth(phase/0.30)
        if softened < 1 {
            output.saveGState()
            output.setAlpha(1-softened)
            output.draw(plates[i],in:pixels(active))
            output.restoreGState()
        }
        if softened > 0 {
            drawFeathered(plates[i],in:pixels(active))
        }
        let outgoing = 1-smooth((phase-0.13)/0.32)
        if outgoing > 0 {
            drawFeathered(plates[previous],in:pixels(carry(active,oldWindow)),opacity:outgoing)
        }
        do {
            try pipe.fileHandleForWriting.write(contentsOf: Data(bytesNoCopy:output.data!,count:w*h*4,deallocator:.none))
        } catch {
            encoder.waitUntilExit()
            fail("FFmpeg failed during export (exit \(encoder.terminationStatus)). Check its error above.")
        }
    }
}
try pipe.fileHandleForWriting.close()
encoder.waitUntilExit()
exit(encoder.terminationStatus)
