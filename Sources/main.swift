import SwiftUI
import UniformTypeIdentifiers

func formatted(_ bytes: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
}

final class Controller: NSObject, NSApplicationDelegate, ObservableObject, NSWindowDelegate {
    @Published var file: URL?
    @Published var output: URL?
    @Published var level = Level.medium
    @Published var progress: Double?
    @Published var message = ""
    let encoder = Encoder()
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        let menu = NSMenu()
        let app = NSMenu()
        let root = NSMenuItem()
        menu.addItem(root)
        root.submenu = app
        app.addItem(withTitle: "Quit ClipFold", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = menu
        window = NSWindow(contentRect: .zero, styleMask: [.titled,.closable,.miniaturizable], backing: .buffered, defer: false)
        window.title = "ClipFold"
        window.delegate = self
        window.isReleasedWhenClosed = false
        let host = NSHostingController(rootView: Panel(model: self))
        host.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
        window.contentViewController = host
        window.setContentSize(host.view.fittingSize)
        window.center()
        show()
    }

    func show() {
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func application(_ sender: NSApplication, open urls: [URL]) { select(urls) }
    @objc(compress:userData:error:) func compress(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        let files = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        if files.isEmpty, let paths = pasteboard.propertyList(forType: .init("NSFilenamesPboardType")) as? [String] {
            select(paths.map { URL(fileURLWithPath: $0) })
        } else {
            select(files)
        }
    }
    func select(_ urls: [URL]) {
        show()
        guard progress == nil else { NSSound.beep(); return }
        output = nil
        file = nil
        guard urls.count == 1, let url = urls.first, ["mov","mp4","m4v"].contains(url.pathExtension.lowercased()) else {
            message = "Choose one MOV, MP4 or M4V video."
            return
        }
        message = ""
        file = url
    }
    func choose() {
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.quickTimeMovie,.mpeg4Movie,.init(filenameExtension: "m4v")!]
        picker.beginSheetModal(for: window) { if $0 == .OK { self.select(picker.urls) } }
    }
    func start() {
        guard let file else { return }
        progress = 0
        message = ""
        encoder.run(file, level, progress: { value in
            DispatchQueue.main.async { self.progress = value }
        }) { result in
            DispatchQueue.main.async {
                self.progress = nil
                switch result {
                case .success(let url): self.output = url
                case .failure(let error): if !(error is CancellationError) { self.message = error.localizedDescription }
                }
            }
        }
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { progress == nil }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if progress != nil { encoder.cancel(); return .terminateCancel }
        return .terminateNow
    }
}

struct VideoDropZone: View {
    @ObservedObject var model: Controller
    @State private var targeted = false

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 20, style: .continuous)
        VStack(spacing: 0) {
            Image(systemName: targeted ? "arrow.down" : "rectangle.compress.vertical")
                .font(.system(size: 29, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(LinearGradient(colors: [.init(red: 0.54, green: 0.56, blue: 1), .indigo],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 17))
                .shadow(color: .indigo.opacity(0.24), radius: 8, y: 4)
            Text(targeted ? "Drop to open" : "Drop a video here")
                .font(.system(size: 21, weight: .semibold)).padding(.top, 16)
            Text("MOV, MP4 or M4V").foregroundStyle(.secondary).padding(.top, 5)
            Button("Choose Video…", action: model.choose)
                .buttonStyle(.borderedProminent).tint(.indigo)
                .controlSize(.large).keyboardShortcut(.defaultAction).padding(.top, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.indigo.opacity(targeted ? 0.15 : 0.045), in: outline)
        .overlay(outline.strokeBorder(Color.indigo.opacity(targeted ? 1 : 0.65),
                                      style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0.1, 6])))
        .contentShape(Rectangle())
        .dropDestination(for: URL.self) { urls, _ in
            model.select(urls)
            return model.file != nil
        } isTargeted: { targeted = $0 }
    }
}

struct Panel: View {
    @ObservedObject var model: Controller
    var body: some View {
        Group {
            if model.file == nil {
                VStack(spacing: 12) {
                    VideoDropZone(model: model)
                    if model.message.isEmpty {
                        Label("Processed on this Mac", systemImage: "lock.fill")
                            .font(.callout).foregroundStyle(.secondary)
                    } else {
                        Text(model.message).foregroundStyle(.red)
                    }
                }.padding(18)
            } else {
                details.padding(24)
            }
        }.frame(width: 460, height: 330)
    }

    private var details: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: model.output == nil ? "rectangle.compress.vertical" : "checkmark.circle.fill")
                    .font(.system(size: 25, weight: .medium)).foregroundStyle(.white)
                    .frame(width: 52,height: 52).background(Color.indigo.gradient, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading,spacing: 5) {
                    Text(model.output?.lastPathComponent ?? model.file?.lastPathComponent ?? "")
                        .font(.title3.bold()).lineLimit(1).truncationMode(.middle)
                    if let file = model.file {
                        Text(formatted(file.bytes) + "  →  " + (model.output.map { formatted($0.bytes) } ?? "MOV · HEVC"))
                    }
                }
                Spacer()
            }
            if let url = model.output, let file = model.file {
                Text("\(Int((1 - Double(url.bytes) / Double(max(file.bytes,1))) * 100))% smaller").font(.largeTitle.bold())
                Text("Saved beside the original.").foregroundStyle(.secondary)
                HStack {
                    Button("Another Video…", action: model.choose)
                    Spacer()
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }.keyboardShortcut(.defaultAction)
                }
            } else if let value = model.progress {
                ProgressView(value: value).tint(.indigo)
                HStack {
                    Text("Compressing…  \(Int(value*100))%").monospacedDigit()
                    Spacer()
                    Button("Cancel") { model.encoder.cancel() }
                }
            } else if let file = model.file {
                HStack(spacing: 10) {
                    ForEach(Level.allCases, id: \.rawValue) { level in
                        let selected = level == model.level
                        Button { model.level = level } label: {
                            VStack(spacing: 6) {
                                Text(level.title).font(.headline)
                                Text("≈ " + formatted(Int(Double(file.bytes)*level.fraction))).font(.callout)
                                Text("\(level.rawValue)% smaller").font(.caption).foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity).padding(.vertical,14)
                            .background(Color.indigo.opacity(selected ? 0.12 : 0.025))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Color.indigo : Color.secondary.opacity(0.3), lineWidth: selected ? 2 : 1))
                        }.buttonStyle(.plain)
                    }
                }
                Text("Same resolution. Actual size varies. Light keeps more detail.").font(.callout).foregroundStyle(.secondary)
                HStack {
                    Button("Change Video…", action: model.choose)
                    Spacer()
                    Button("Compress", action: model.start).keyboardShortcut(.defaultAction)
                }
            }
            if !model.message.isEmpty { Text(model.message).foregroundStyle(.red).fixedSize(horizontal: false,vertical: true) }
        }
    }
}

let application = NSApplication.shared
let controller = Controller()
application.delegate = controller
application.setActivationPolicy(.regular)
application.run()
