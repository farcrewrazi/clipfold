# ClipFold

Right-click a screen recording in Finder, choose a size, and save a smaller MOV beside the original. ClipFold uses Apple’s HEVC encoder and keeps the original pixel dimensions. Your videos stay on your Mac.

**[Download ClipFold 1.0.3 for Mac](https://github.com/farcrewrazi/clipfold/releases/download/v1.0.3/ClipFold-1.0.3.zip)** · Apple silicon (M1 or newer) · macOS 13 Ventura or later

<p>
  <img src="docs/images/drop.png" width="48%" alt="ClipFold’s dotted drop area and Choose Video button">
  <img src="docs/images/presets.png" width="48%" alt="Light, Medium and Strong estimates for a sample 300 MB recording">
</p>

## Install on a Mac

1. Download the ZIP above and double-click it to unpack **ClipFold.app**.
2. Drag the app into **Applications** and open it once. ClipFold refreshes the Finder service when it starts. You can then quit the app.
3. Right-click a single **MOV, MP4 or M4V** in Finder. Choose **Compress with ClipFold** near the bottom of the menu or under **Services**.

The download is ad-hoc signed and hasn’t been notarized by Apple. If macOS blocks it, review [Apple’s guidance for opening downloaded apps](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Only open software you trust. You can also [build from source](#install-from-source).

## Choose a size

Start with **Medium** for everyday recordings. For a coding demo with small text, try **Light** first.

| Preset | Target reduction | Estimate for 300 MB | Best for |
| --- | ---: | ---: | --- |
| Light | 55% | 135 MB | Fine text and detailed interfaces |
| Medium | 75% | 75 MB | Walkthroughs and demos |
| Strong | 88% | 36 MB | Sharing when size matters most |

Click **Compress**, then **Show in Finder**. For example, `Demo.mov` produces `Demo - Compressed.mov`. Further copies are numbered. ClipFold keeps your original and discards exports that aren’t smaller.

These sizes are estimates. HEVC is lossy, so motion and text may soften even at the same resolution. Check playback before sharing. The recipient needs an HEVC-compatible player.

## Can’t find the Finder command?

- Open ClipFold from Applications once, then close and reopen the right-click menu. Finder’s built-in **Compress “filename”** creates a ZIP.
- In **System Settings → Keyboard → Keyboard Shortcuts → Services**, look under **Files and Folders** and enable **Compress with ClipFold** if it’s unchecked.
- You can always use **Open With → ClipFold**, drag a video into the dotted area, or click **Choose Video**.

## Install from source

On an Apple silicon Mac, install Apple’s Command Line Tools with `xcode-select --install` if needed. Wait for installation to finish. The build uses Swift, Python 3 and macOS utilities.

```sh
git clone https://github.com/farcrewrazi/clipfold.git
cd clipfold
./install.sh
```

The installer builds and verifies the app, copies it to `~/Applications`, registers it with macOS and opens it. No administrator password is needed. Keep one installed copy. To update a clone, quit ClipFold, run `git pull --ff-only`, then run `./install.sh` again.

## Supported recordings

Use SDR movies with one video track and up to one audio track. Sound is encoded as stereo AAC. Captions, transparency and metadata aren’t preserved. Audio-only files such as MP3 aren’t supported.

## Development

- `./test.sh` generates a 2560 × 1440 animation with audio and checks all three presets in a temporary folder.
- `./build.sh` creates the app and ZIP in `dist/` without installing them.
- [Sources/main.swift](Sources/main.swift) handles SwiftUI, drag and drop, and Finder Services. [Sources/Encoder.swift](Sources/Encoder.swift) handles AVFoundation export and verification.
- Before distributing an update, quit the app and right-click a MOV in Finder. Confirm the command opens the selected file, then test an export. Copy the verified ZIP into `downloads/` and update the download link. Add a matching SHA-256 file from within that folder and release notes in `docs/releases`. Push a matching version tag such as `v1.0.3` to publish the ZIP and checksum.

To uninstall, quit ClipFold and move the installed app to Trash. Your movies stay where you saved them.
