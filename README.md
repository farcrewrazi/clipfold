# ClipFold

Compress a screen recording from Finder. ClipFold runs locally on Apple silicon Macs with macOS 13 or later. No upload, account or background helper.

## Install

Unzip ClipFold-1.0.2.zip, move ClipFold.app to Applications and open it once. The build is ad-hoc signed and has no Apple notarization. If macOS blocks a downloaded build, only proceed if you trust the source. You can also build locally.

## Compress a video

1. Right-click one MOV, MP4 or M4V in Finder and choose **Compress with ClipFold** near the bottom or inside **Services**. If missing, check **System Settings → Keyboard → Keyboard Shortcuts → Services**, use **Open With → ClipFold**, or drag the file onto the dotted area in ClipFold.
2. Choose a preset and click **Compress**.
3. Click **Show in Finder** to select the new MOV beside the original. Repeated exports get numbered names.

| Preset | Target for 300 MB | Suggested use |
| --- | ---: | --- |
| Light | 90 MB | Small text and fine details |
| Medium | 60 MB | Everyday screen recordings |
| Strong | 30 MB | Smallest target for sharing |

The encoder budgets the video bitrate from file size and duration, reserving room for audio and container overhead. HEVC is lossy. Dimensions and orientation are preserved, but fine text and motion can soften. Actual size depends on the content, the encoder and a minimum video bitrate of 120 kbps. Check the result before sharing. The recipient needs HEVC playback support.

Use single-video SDR files with zero or one audio track. Sound is encoded as stereo AAC. Extra tracks such as captions, transparency and metadata are not preserved. Audio-only MP3 files are unsupported. Keep the original. ClipFold discards exports that fail its dimension, duration or audio track count checks or are no smaller than the source.

## Build and test

Install Xcode Command Line Tools and Python 3. Run these commands from the repository on an Apple silicon Mac.

```sh
./test.sh
./build.sh
open dist/ClipFold.app
```

The test generates a 1280 × 720 moving pattern with a synthetic audio track in a temporary directory and exports all three presets. The build creates the signed app and a portable ZIP in dist. SwiftUI and AppKit handle the window and Finder service in Sources/main.swift. AVFoundation handles encoding in Sources/Encoder.swift.

To uninstall, quit ClipFold and move the app to Trash. Compressed videos remain in their folders.
