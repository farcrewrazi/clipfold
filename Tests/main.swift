import AVFoundation

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let movie = folder.appendingPathComponent("With audio.mov")
let silent = folder.appendingPathComponent("Demo.mov")
let writer = try AVAssetWriter(outputURL: silent, fileType: .mov)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.jpeg, AVVideoWidthKey: 1280, AVVideoHeightKey: 720])
let adapter = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: 1280, kCVPixelBufferHeightKey as String: 720])
writer.add(input)
if !writer.startWriting() { print(writer.error as Any); exit(1) }
writer.startSession(atSourceTime: .zero)
for i in 0..<120 {
    while !input.isReadyForMoreMediaData { usleep(1000) }
    var pixel: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adapter.pixelBufferPool!, &pixel)
    let buffer = pixel!
    CVPixelBufferLockBaseAddress(buffer, [])
    let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: 1280, height: 720,
        bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    context.setFillColor(gray: 1, alpha: 1)
    context.fill(CGRect(x: 0,y: 0,width: 1280,height: 720))
    context.setFillColor(gray: 0, alpha: 1)
    for row in 0..<30 {
        context.fill(CGRect(x: (row*31+i*3)%800,y: row*24,width: 400,height: 12))
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    precondition(adapter.append(buffer, withPresentationTime: CMTime(value: Int64(i), timescale: 30)))
}
input.markAsFinished()
let encoder = Encoder()
var levels = Level.allCases
func next() {
    if levels.isEmpty {
        try! FileManager.default.removeItem(at: folder)
        exit(0)
    }
    let level = levels.removeFirst()
    encoder.run(movie, level, progress: { _ in }) { result in
        do {
            let url = try result.get()
            print(level, movie.bytes, url.bytes, url.lastPathComponent)
            precondition(AVURLAsset(url: url).tracks(withMediaType: .video).first!.naturalSize == CGSize(width: 1280,height: 720))
            next()
        } catch { print(error); exit(1) }
    }
}
writer.finishWriting {
    let audio = folder.appendingPathComponent("sound.wav")
    let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
    do {
        let file = try! AVAudioFile(forWriting: audio, settings: format.settings)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 192000)!
        buffer.frameLength = 192000
        for i in 0..<192000 { buffer.floatChannelData![0][i] = Float(sin(Double(i)*0.05)*0.1) }
        try! file.write(from: buffer)
    }
    let composition = AVMutableComposition()
    for url in [silent,audio] {
        let asset = AVURLAsset(url: url)
        let track = asset.tracks.first!
        try! composition.addMutableTrack(withMediaType: track.mediaType, preferredTrackID: kCMPersistentTrackID_Invalid)!.insertTimeRange(track.timeRange, of: track, at: .zero)
    }
    let export = AVAssetExportSession(asset: composition,presetName: AVAssetExportPresetPassthrough)!
    export.outputURL = movie
    export.outputFileType = .mov
    export.exportAsynchronously {
        precondition(!AVURLAsset(url: movie).tracks(withMediaType: .audio).isEmpty)
        next()
    }
}
dispatchMain()
