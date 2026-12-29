import AVFoundation

enum Level: Int, CaseIterable {
    case light = 55, medium = 75, strong = 88
    var title: String { self == .light ? "Light" : self == .medium ? "Medium" : "Strong" }
    var fraction: Double { Double(100 - rawValue) / 100 }
}

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

extension URL {
    var bytes: Int { (try? resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0 }
}

// All reader and writer callbacks run on one serial queue.
final class Encoder {
    let queue = DispatchQueue(label: "ClipFold.encode", qos: .userInitiated)
    private var stop: (() -> Void)?
    func cancel() { queue.async { self.stop?() } }

    func run(_ source: URL, _ level: Level, progress: @escaping (Double) -> Void,
             done: @escaping (Result<URL, Error>) -> Void) {
        queue.async {
            let temp = source.deletingLastPathComponent().appendingPathComponent(".\(UUID()).mov")
            do {
                let asset = AVURLAsset(url: source)
                let seconds = asset.duration.seconds
                let videos = asset.tracks(withMediaType: .video)
                guard let video = videos.first, seconds.isFinite, seconds > 0 else {
                    throw Problem("Choose a readable movie with a video track.")
                }
                let audio = asset.tracks(withMediaType: .audio)
                guard videos.count == 1, audio.count <= 1, !video.hasMediaCharacteristic(.containsHDRVideo) else {
                    throw Problem("Choose an SDR movie with one video track and at most one audio track.")
                }
                let reader = try AVAssetReader(asset: asset)
                let writer = try AVAssetWriter(outputURL: temp, fileType: .mov)
                var streams: [(AVAssetReaderTrackOutput, AVAssetWriterInput)] = []
                func connect(_ track: AVAssetTrack, _ decode: [String:Any], _ encode: [String:Any]) throws {
                    let output = AVAssetReaderTrackOutput(track: track, outputSettings: decode)
                    output.alwaysCopiesSampleData = false
                    let input = AVAssetWriterInput(mediaType: track.mediaType, outputSettings: encode)
                    if track.mediaType == .video { input.transform = track.preferredTransform }
                    guard reader.canAdd(output), writer.canAdd(input) else { throw Problem("Unsupported track format.") }
                    reader.add(output)
                    writer.add(input)
                    streams.append((output, input))
                }
                let size = video.naturalSize
                let budget = Double(source.bytes) * 8 * level.fraction * 0.98 / seconds
                let rate = max(120_000, budget - (audio.isEmpty ? 0 : 96_000))
                try connect(video, [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange],
                            [AVVideoCodecKey: AVVideoCodecType.hevc, AVVideoWidthKey: size.width,
                             AVVideoHeightKey: size.height, AVVideoCompressionPropertiesKey: [
                                AVVideoAverageBitRateKey: Int(rate),
                                AVVideoAllowFrameReorderingKey: true,
                                AVVideoMaxKeyFrameIntervalDurationKey: 5]])
                if let sound = audio.first {
                    try connect(sound, [AVFormatIDKey: kAudioFormatLinearPCM],
                                [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000,
                                 AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 96000])
                }
                guard reader.startReading(), writer.startWriting() else {
                    throw reader.error ?? writer.error ?? Problem("Could not start compression.")
                }
                writer.startSession(atSourceTime: .zero)
                var pending = streams.count
                var ended = false
                func finish(_ result: Result<URL,Error>) {
                    guard !ended else { return }
                    ended = true
                    self.stop = nil
                    if reader.status == .reading { reader.cancelReading() }
                    if writer.status == .writing { writer.cancelWriting() }
                    try? FileManager.default.removeItem(at: temp)
                    done(result)
                }
                self.stop = { finish(.failure(CancellationError())) }
                for (output, input) in streams {
                    var drained = false
                    input.requestMediaDataWhenReady(on: self.queue) {
                        guard !ended, !drained else { return }
                        while input.isReadyForMoreMediaData {
                            guard let sample = output.copyNextSampleBuffer() else {
                                if reader.status == .failed {
                                    finish(.failure(reader.error ?? Problem("Could not read movie.")))
                                    return
                                }
                                drained = true
                                input.markAsFinished()
                                pending -= 1
                                if pending == 0 {
                                    writer.finishWriting {
                                        self.queue.async {
                                            guard writer.status == .completed else {
                                                finish(.failure(writer.error ?? Problem("Export failed.")))
                                                return
                                            }
                                            do {
                                                let check = AVURLAsset(url: temp)
                                                guard check.tracks(withMediaType: .video).first?.naturalSize == size,
                                                      check.tracks(withMediaType: .audio).count == audio.count,
                                                      abs(check.duration.seconds - seconds) < 0.25 else {
                                                    throw Problem("The export failed verification.")
                                                }
                                                guard temp.bytes > 0, temp.bytes < source.bytes else {
                                                    throw Problem("This copy wasn’t smaller. Try a stronger setting.")
                                                }
                                                let base = source.deletingPathExtension().path + " - Compressed"
                                                var index = 1
                                                while true {
                                                    let suffix = index == 1 ? "" : " \(index)"
                                                    let dest = URL(fileURLWithPath: base + suffix + ".mov")
                                                    do {
                                                        try FileManager.default.moveItem(at: temp, to: dest)
                                                        finish(.success(dest))
                                                        return
                                                    } catch CocoaError.fileWriteFileExists { index += 1 }
                                                }
                                            } catch { finish(.failure(error)) }
                                        }
                                    }
                                }
                                return
                            }
                            guard input.append(sample) else {
                                finish(.failure(writer.error ?? Problem("Could not encode this format.")))
                                return
                            }
                            if input.mediaType == .video {
                                progress(min(0.99, sample.presentationTimeStamp.seconds / seconds))
                            }
                        }
                        if writer.status == .failed { finish(.failure(writer.error ?? Problem("Encoding failed."))) }
                    }
                }
            } catch {
                try? FileManager.default.removeItem(at: temp)
                done(.failure(error))
            }
        }
    }
}
