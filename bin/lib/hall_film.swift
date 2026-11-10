// hall_film: read a video with what every Mac already has. No ffmpeg, no Homebrew.
// bin/hall compiles this once with swiftc and keeps the binary in ~/.hall/cache.
//
//   hall_film probe FILE
//   hall_film still FILE SECONDS OUT.(jpg|png)
//   hall_film sheet FILE OUT_PREFIX COLS PER_SHEET WIDTH TITLE TIMES LABELS
//   hall_film shots FILE THRESHOLD
//   hall_film audio FILE OUT.wav
//   hall_film cutout IMAGE OUT.png
//
// It only reads what it's given and only writes the path it was handed. Each command
// prints one JSON object on stdout. Errors go to stderr with exit 2.
import AVFoundation
import CoreGraphics
import CoreImage
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

func die(_ message: String) -> Never {
  FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
  exit(2)
}

func emit(_ object: Any) {
  guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
    die("Couldn't write the result.")
  }
  FileHandle.standardOutput.write(data)
  FileHandle.standardOutput.write("\n".data(using: .utf8)!)
}

// A QuickTime file can point at media somewhere else, even on a server. Hall only
// reads what's in the file it was given.
func localAsset(_ url: URL) -> AVURLAsset {
  AVURLAsset(url: url, options: [AVURLAssetReferenceRestrictionsKey: AVAssetReferenceRestrictions.forbidAll.rawValue])
}

func openVideo(_ path: String) -> (AVURLAsset, AVAssetTrack) {
  let url = URL(fileURLWithPath: path)
  if !FileManager.default.isReadableFile(atPath: path) {
    die("Can't read \(path). Check the path, and if macOS asked about file access, allow it.")
  }
  let asset = localAsset(url)
  guard let track = asset.tracks(withMediaType: .video).first else {
    die("macOS can't find a video track in \(url.lastPathComponent). It reads .mov, .mp4 and .m4v. Export a copy in one of those from your editor.")
  }
  if !asset.isReadable {
    die("macOS can't decode \(url.lastPathComponent). Export a .mov or .mp4 copy from your editor.")
  }
  return (asset, track)
}

func displaySize(_ track: AVAssetTrack) -> CGSize {
  let size = track.naturalSize.applying(track.preferredTransform)
  return CGSize(width: abs(size.width), height: abs(size.height))
}

func writeImage(_ image: CGImage, to path: String) -> Bool {
  let isPNG = path.lowercased().hasSuffix(".png")
  let type = (isPNG ? UTType.png : UTType.jpeg).identifier as CFString
  guard let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, type, 1, nil) else {
    return false
  }
  let options: [CFString: Any] = isPNG ? [:] : [kCGImageDestinationLossyCompressionQuality: 0.9]
  CGImageDestinationAddImage(dest, image, options as CFDictionary)
  return CGImageDestinationFinalize(dest)
}

func probe(_ path: String) {
  let (asset, track) = openVideo(path)
  let size = displaySize(track)
  var codec = "unknown"
  if let first = track.formatDescriptions.first {
    let sub = CMFormatDescriptionGetMediaSubType(first as! CMFormatDescription)
    let chars = [24, 16, 8, 0].map { UInt8((sub >> $0) & 0xff) }
    codec = String(bytes: chars, encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? "unknown"
  }
  emit([
    "seconds": CMTimeGetSeconds(asset.duration),
    "width": Int(size.width),
    "height": Int(size.height),
    "fps": track.nominalFrameRate,
    "codec": codec,
    "audio_tracks": asset.tracks(withMediaType: .audio).count,
  ])
}

func still(_ path: String, _ seconds: Double, _ out: String) {
  let (asset, _) = openVideo(path)
  let duration = CMTimeGetSeconds(asset.duration)
  if seconds < 0 || seconds > duration {
    die("That time is outside the video. It runs \(Int(duration)) seconds.")
  }
  let generator = AVAssetImageGenerator(asset: asset)
  generator.appliesPreferredTrackTransform = true
  generator.requestedTimeToleranceBefore = .zero
  generator.requestedTimeToleranceAfter = .zero
  var actual = CMTime.zero
  let at = CMTime(seconds: seconds, preferredTimescale: 60000)
  guard let image = try? generator.copyCGImage(at: at, actualTime: &actual) else {
    die("macOS couldn't pull a frame at that time.")
  }
  if !writeImage(image, to: out) { die("Couldn't write \(out).") }
  emit(["path": out, "seconds": CMTimeGetSeconds(actual), "width": image.width, "height": image.height])
}

func drawText(_ context: CGContext, _ text: String, x: CGFloat, y: CGFloat, size: CGFloat, gray: CGFloat) {
  let font = CTFontCreateWithName("Helvetica-Bold" as CFString, size, nil)
  let color = CGColor(gray: gray, alpha: 1)
  let attributes: [NSAttributedString.Key: Any] = [
    NSAttributedString.Key(kCTFontAttributeName as String): font,
    NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
  ]
  let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
  context.textPosition = CGPoint(x: x, y: y)
  CTLineDraw(line, context)
}

func sheet(_ path: String, _ prefix: String, _ cols: Int, _ perSheet: Int, _ width: Int, _ title: String, _ times: [Double], _ labels: [String]) {
  let (asset, track) = openVideo(path)
  let shown = displaySize(track)
  let cellWidth = max(40, (width - (cols + 1) * 6) / cols)
  let aspect = shown.width > 0 ? shown.height / shown.width : 9.0 / 16.0
  let cellHeight = Int(CGFloat(cellWidth) * aspect)
  let labelHeight = 24
  let headerHeight = 40
  let generator = AVAssetImageGenerator(asset: asset)
  generator.appliesPreferredTrackTransform = true
  generator.maximumSize = CGSize(width: cellWidth * 2, height: cellHeight * 2)
  // A label says where the frame really came from, so the tolerance can stay
  // loose enough that a long file doesn't decode from a keyframe for every cell.
  generator.requestedTimeToleranceBefore = CMTime(seconds: 0.1, preferredTimescale: 600)
  generator.requestedTimeToleranceAfter = CMTime(seconds: 0.1, preferredTimescale: 600)

  var sheets: [String] = []
  var frames = 0
  var missing = 0
  let total = Int((Double(times.count) / Double(perSheet)).rounded(.up))
  for page in 0..<total {
    let start = page * perSheet
    let end = min(times.count, start + perSheet)
    let rows = Int((Double(end - start) / Double(cols)).rounded(.up))
    let canvasHeight = headerHeight + rows * (cellHeight + labelHeight + 6) + 6
    guard let context = CGContext(data: nil, width: width, height: canvasHeight, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
      die("Couldn't make the sheet.")
    }
    context.setFillColor(CGColor(gray: 0.07, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: canvasHeight))
    drawText(context, total > 1 ? "\(title)  (sheet \(page + 1) of \(total))" : title, x: 8, y: CGFloat(canvasHeight - 28), size: 20, gray: 0.95)
    for index in start..<end {
      let position = index - start
      let col = position % cols
      let row = position / cols
      let x = 6 + col * (cellWidth + 6)
      let top = canvasHeight - headerHeight - row * (cellHeight + labelHeight + 6)
      let rect = CGRect(x: x, y: top - cellHeight, width: cellWidth, height: cellHeight)
      var actual = CMTime.zero
      let at = CMTime(seconds: times[index], preferredTimescale: 60000)
      if let image = try? generator.copyCGImage(at: at, actualTime: &actual) {
        context.draw(image, in: rect)
        frames += 1
      } else {
        context.setFillColor(CGColor(gray: 0.2, alpha: 1))
        context.fill(rect)
        missing += 1
      }
      drawText(context, labels[index], x: CGFloat(x + 2), y: CGFloat(top - cellHeight - 19), size: 16, gray: 0.95)
    }
    guard let image = context.makeImage() else { die("Couldn't finish the sheet.") }
    let name = total > 1 ? "\(prefix)-\(page + 1).jpg" : "\(prefix).jpg"
    if !writeImage(image, to: name) { die("Couldn't write \(name).") }
    sheets.append(name)
  }
  if frames == 0 { die("macOS couldn't pull a single frame from this file. Export a .mov or .mp4 copy from your editor.") }
  emit(["sheets": sheets, "frames": frames, "missing": missing])
}

// A cut is one frame that jumps compared to the last one, and jumps far more
// than the frames around it have been moving. Two measures, because each misses
// cuts the other catches: colors overall (a camera move keeps these steady), and
// brightness in a grid (two shots graded alike only differ here). Dissolves and
// fades change a little each frame, so they don't count, and bin/hall says so.
func median(_ values: [Double]) -> Double {
  if values.isEmpty { return 0 }
  return values.sorted()[values.count / 2]
}

func shots(_ path: String, _ threshold: Double) {
  let (asset, track) = openVideo(path)
  guard let reader = try? AVAssetReader(asset: asset) else { die("macOS couldn't open this video to read it.") }
  let settings: [String: Any] = [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: 160,
    kCVPixelBufferHeightKey as String: 90,
  ]
  let output = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
  output.alwaysCopiesSampleData = false
  reader.add(output)
  if !reader.startReading() { die("macOS couldn't decode this video. Export a .mov or .mp4 copy from your editor.") }

  let bins = 16
  let gridCols = 16
  let gridRows = 9
  var previous = [Double](repeating: 0, count: bins * 3)
  var current = [Double](repeating: 0, count: bins * 3)
  var gridPrevious = [Double](repeating: 0, count: gridCols * gridRows)
  var grid = [Double](repeating: 0, count: gridCols * gridRows)
  var gridCount = [Double](repeating: 0, count: gridCols * gridRows)
  var hasPrevious = false
  var recent: [Double] = []
  var recentGrid: [Double] = []
  let debug = ProcessInfo.processInfo.environment["HALL_FILM_DEBUG"] != nil
  var cuts: [Double] = []
  var frameCount = 0
  var lastCutFrame = -1000
  var lastReport = Date()
  let duration = CMTimeGetSeconds(asset.duration)
  // Shortest shot it will believe, in frames. Guessed, then checked on real
  // edits: a single flash frame would otherwise read as two cuts in a row.
  let minimumShotFrames = 3
  let firstCutAfter = 0.1  // a fade up from the head isn't a shot of its own
  let gridShare = 0.4
  let gridRatio = 6.0

  while let sample = output.copyNextSampleBuffer() {
    guard let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
    let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    let width = CVPixelBufferGetWidth(buffer)
    let height = CVPixelBufferGetHeight(buffer)
    let row = CVPixelBufferGetBytesPerRow(buffer)
    for i in 0..<current.count { current[i] = 0 }
    for i in 0..<grid.count { grid[i] = 0; gridCount[i] = 0 }
    if let base = CVPixelBufferGetBaseAddress(buffer) {
      let bytes = base.assumingMemoryBound(to: UInt8.self)
      let stepX = max(1, width / 160)
      let stepY = max(1, height / 90)
      var y = 0
      while y < height {
        var x = 0
        let line = bytes + y * row
        while x < width {
          let pixel = line + x * 4
          current[Int(pixel[0]) * bins / 256] += 1
          current[bins + Int(pixel[1]) * bins / 256] += 1
          current[bins * 2 + Int(pixel[2]) * bins / 256] += 1
          let cell = min(gridRows - 1, y * gridRows / height) * gridCols + min(gridCols - 1, x * gridCols / width)
          grid[cell] += (Double(pixel[0]) * 0.114 + Double(pixel[1]) * 0.587 + Double(pixel[2]) * 0.299) / 255
          gridCount[cell] += 1
          x += stepX
        }
        y += stepY
      }
    }
    CVPixelBufferUnlockBaseAddress(buffer, .readOnly)
    let sum = current[0..<bins].reduce(0, +)
    if sum > 0 { for i in 0..<current.count { current[i] /= sum } }
    for i in 0..<grid.count where gridCount[i] > 0 { grid[i] /= gridCount[i] }
    if hasPrevious {
      var difference = 0.0
      for i in 0..<current.count { difference += abs(current[i] - previous[i]) }
      difference /= 6.0
      var gridDifference = 0.0
      for i in 0..<grid.count { gridDifference += abs(grid[i] - gridPrevious[i]) }
      gridDifference /= Double(grid.count)
      let typical = median(recent)
      let typicalGrid = median(recentGrid)
      let colorJump = difference > threshold && difference > typical * 4
      let gridJump = gridDifference > threshold * gridShare && gridDifference > typicalGrid * gridRatio
      if debug {
        FileHandle.standardError.write(String(format: "%.3f color %.3f/%.3f grid %.3f/%.3f %@\n", pts, difference, typical, gridDifference, typicalGrid, colorJump || gridJump ? "CUT" : "").data(using: .utf8)!)
      }
      if (colorJump || gridJump) && frameCount - lastCutFrame >= minimumShotFrames && pts >= firstCutAfter {
        cuts.append(pts)
        lastCutFrame = frameCount
      }
      recent.append(difference)
      if recent.count > 12 { recent.removeFirst() }
      recentGrid.append(gridDifference)
      if recentGrid.count > 12 { recentGrid.removeFirst() }
    }
    swap(&previous, &current)
    swap(&gridPrevious, &grid)
    hasPrevious = true
    frameCount += 1
    if Date().timeIntervalSince(lastReport) > 5 {
      lastReport = Date()
      let done = duration > 0 ? Int(pts / duration * 100) : 0
      FileHandle.standardError.write("  reading the cut, \(done)%\n".data(using: .utf8)!)
    }
  }
  if reader.status == .failed { die("macOS stopped partway through this video: \(reader.error?.localizedDescription ?? "unknown error"). Export a fresh copy from your editor.") }
  if frameCount == 0 { die("macOS couldn't decode any frames from this video.") }
  emit(["cuts": cuts, "frames": frameCount, "seconds": duration, "fps": track.nominalFrameRate])
}

// 16 kHz, mono, 16-bit WAV, which is what whisper.cpp reads. Every audio track is
// mixed into one.
func audio(_ path: String, _ out: String) {
  let url = URL(fileURLWithPath: path)
  if !FileManager.default.isReadableFile(atPath: path) { die("Can't read \(path).") }
  let asset = localAsset(url)
  let tracks = asset.tracks(withMediaType: .audio)
  if tracks.isEmpty { die("\(url.lastPathComponent) has no sound to read.") }
  guard let reader = try? AVAssetReader(asset: asset) else { die("macOS couldn't open the sound in this file.") }
  let settings: [String: Any] = [
    AVFormatIDKey: kAudioFormatLinearPCM,
    AVSampleRateKey: 16000,
    AVNumberOfChannelsKey: 1,
    AVLinearPCMBitDepthKey: 16,
    AVLinearPCMIsFloatKey: false,
    AVLinearPCMIsBigEndianKey: false,
    AVLinearPCMIsNonInterleaved: false,
  ]
  let output = AVAssetReaderAudioMixOutput(audioTracks: tracks, audioSettings: settings)
  reader.add(output)
  if !reader.startReading() { die("macOS couldn't decode the sound in this file. Export a .mov or .mp4 copy from your editor.") }
  guard FileManager.default.createFile(atPath: out, contents: Data(repeating: 0, count: 44)),
        let handle = FileHandle(forWritingAtPath: out) else { die("Couldn't write \(out).") }
  handle.seekToEndOfFile()
  var bytes: UInt32 = 0
  while let sample = output.copyNextSampleBuffer() {
    guard let block = CMSampleBufferGetDataBuffer(sample) else { continue }
    // Copied out, since a block's memory isn't always in one piece.
    let length = CMBlockBufferGetDataLength(block)
    if length == 0 { continue }
    var chunk = Data(count: length)
    let status = chunk.withUnsafeMutableBytes { CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: length, destination: $0.baseAddress!) }
    if status != kCMBlockBufferNoErr { die("macOS couldn't read part of the sound in this file.") }
    handle.write(chunk)
    bytes += UInt32(length)
  }
  if reader.status == .failed { die("macOS stopped partway through the sound in this file.") }
  if bytes == 0 { die("\(url.lastPathComponent) has an audio track with nothing in it.") }
  func le32(_ v: UInt32) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
  func le16(_ v: UInt16) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
  var header = Data("RIFF".utf8)
  header += le32(36 + bytes) + Data("WAVEfmt ".utf8) + le32(16) + le16(1) + le16(1)
  header += le32(16000) + le32(32000) + le16(2) + le16(16) + Data("data".utf8) + le32(bytes)
  handle.seek(toFileOffset: 0)
  handle.write(header)
  handle.closeFile()
  emit(["path": out, "seconds": Double(bytes) / 32000.0])
}

// Lifts the subject off the background with Apple's Vision, the way Photos does.
func cutout(_ path: String, _ out: String) {
  guard #available(macOS 14.0, *) else { die("Cutting out a subject needs macOS 14 or newer.") }
  if !FileManager.default.isReadableFile(atPath: path) { die("Can't read \(path).") }
  let url = URL(fileURLWithPath: path) as CFURL
  guard let source = CGImageSourceCreateWithURL(url, nil), CGImageSourceGetCount(source) > 0,
        let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldAllowFloat: false] as CFDictionary) else {
    die("macOS can't read this as a picture. Use a .jpg or .png.")
  }
  let orientation = (CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])?[kCGImagePropertyOrientation] as? UInt32 ?? 1
  let cgOrientation = CGImagePropertyOrientation(rawValue: orientation) ?? .up
  let handler = VNImageRequestHandler(cgImage: image, orientation: cgOrientation)
  let request = VNGenerateForegroundInstanceMaskRequest()
  do { try handler.perform([request]) } catch { die("Apple's Vision couldn't read this picture: \(error.localizedDescription)") }
  guard let result = request.results?.first else { die("Apple's Vision didn't find a clear subject in this picture.") }
  guard let buffer = try? result.generateMaskedImage(ofInstances: result.allInstances, from: handler, croppedToInstancesExtent: false) else {
    die("Apple's Vision couldn't cut this picture out.")
  }
  let context = CIContext()
  let rendered = CIImage(cvPixelBuffer: buffer)
  guard let cg = context.createCGImage(rendered, from: rendered.extent) else { die("Couldn't finish the cutout.") }
  if !writeImage(cg, to: out) { die("Couldn't write \(out).") }
  emit(["path": out, "width": cg.width, "height": cg.height, "subjects": result.allInstances.count])
}

let args = CommandLine.arguments
guard args.count >= 3 else { die("usage: hall_film probe|still|sheet|shots|audio|cutout FILE ...") }
switch args[1] {
case "probe":
  probe(args[2])
case "still" where args.count == 5:
  guard let seconds = Double(args[3]) else { die("That time isn't a number.") }
  still(args[2], seconds, args[4])
case "sheet" where args.count == 10:
  guard let cols = Int(args[4]), let per = Int(args[5]), let width = Int(args[6]), cols > 0, per > 0, width > 100 else {
    die("Bad sheet settings.")
  }
  let times = args[8].split(separator: ",").compactMap { Double($0) }
  let labels = args[9].split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
  if times.isEmpty || times.count != labels.count { die("Sheet times and labels don't match.") }
  sheet(args[2], args[3], cols, per, width, args[7], times, labels)
case "shots" where args.count == 4:
  guard let threshold = Double(args[3]) else { die("That threshold isn't a number.") }
  shots(args[2], threshold)
case "audio" where args.count == 4:
  audio(args[2], args[3])
case "cutout" where args.count == 4:
  cutout(args[2], args[3])
default:
  die("usage: hall_film probe|still|sheet|shots|audio|cutout FILE ...")
}
