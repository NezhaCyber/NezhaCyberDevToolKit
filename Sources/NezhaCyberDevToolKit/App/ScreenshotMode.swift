import AppKit
import Foundation

/// Documentation screenshot support.
///
/// `scripts/screenshots.sh` launches the app (through a short-lived request
/// file, because `open(1)` drops `--args` for this bundle), waits for the app
/// to render a surface, captures the screen, then releases the app. The
/// manifest written next to the ready marker describes where each surface
/// lives in screen points so the shell can crop it deterministically.
enum ScreenshotMode: String, CaseIterable {
    case statusBar = "statusbar"
    case popover
    case agents
    case hardware
    case activity
    case settings
    case expanded
    case session
}

struct ScreenshotRequest {
    var mode: ScreenshotMode
    var directory: URL
    var language: ResolvedLanguage?

    static let flag = "--screenshot"
    /// `open(1)` drops `--args` for this bundle, so the documentation harness
    /// drops a short-lived request next to the screenshot output instead.
    static let triggerPath = "/tmp/nezha-screenshot-request.json"

    private struct Trigger: Codable {
        var mode: String
        var directory: String
        var language: String?
    }

    static func current(arguments: [String] = CommandLine.arguments) -> ScreenshotRequest? {
        parse(arguments) ?? consumeTrigger()
    }

    static func consumeTrigger() -> ScreenshotRequest? {
        guard let data = FileManager.default.contents(atPath: triggerPath) else { return nil }
        try? FileManager.default.removeItem(atPath: triggerPath)
        guard let trigger = try? JSONDecoder().decode(Trigger.self, from: data),
              let mode = ScreenshotMode(rawValue: trigger.mode)
        else { return nil }
        return ScreenshotRequest(
            mode: mode,
            directory: URL(fileURLWithPath: trigger.directory, isDirectory: true),
            language: trigger.language.flatMap(ResolvedLanguage.init(rawValue:))
        )
    }

    static func parse(_ arguments: [String]) -> ScreenshotRequest? {
        guard let flagIndex = arguments.firstIndex(of: flag),
              arguments.indices.contains(flagIndex + 1),
              let mode = ScreenshotMode(rawValue: arguments[flagIndex + 1])
        else { return nil }

        let directory = value(after: "--screenshot-dir", in: arguments)
            .map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
                .appendingPathComponent("nezha-screenshots", isDirectory: true)

        var language: ResolvedLanguage?
        if let raw = value(after: "--screenshot-language", in: arguments) {
            language = ResolvedLanguage(rawValue: raw)
        }

        return ScreenshotRequest(mode: mode, directory: directory, language: language)
    }

    private static func value(after option: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: option),
              arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }
}

struct ScreenshotManifest: Codable {
    struct Rect: Codable {
        var x: Double
        var y: Double
        var width: Double
        var height: Double
    }

    var mode: String
    var scale: Double
    var screenWidth: Double
    var screenHeight: Double
    var statusItem: Rect?
    var window: Rect?
}

@MainActor
final class ScreenshotSession {
    private let request: ScreenshotRequest
    private let model: AppModel
    private let menuBar: MenuBarController
    private let present: (ScreenshotMode) -> Void
    private let windowFrame: (ScreenshotMode) -> NSRect?
    private let close: () -> Void
    private var task: Task<Void, Never>?

    init(
        request: ScreenshotRequest,
        model: AppModel,
        menuBar: MenuBarController,
        present: @escaping (ScreenshotMode) -> Void,
        windowFrame: @escaping (ScreenshotMode) -> NSRect?,
        close: @escaping () -> Void
    ) {
        self.request = request
        self.model = model
        self.menuBar = menuBar
        self.present = present
        self.windowFrame = windowFrame
        self.close = close
    }

    func start() {
        task = Task { [weak self] in
            guard let self else { return }
            await self.run()
        }
    }

    private func run() async {
        try? FileManager.default.createDirectory(
            at: request.directory,
            withIntermediateDirectories: true
        )

        // Let the first scan finish so screenshots show real results.
        let deadline = Date().addingTimeInterval(120)
        while model.scanning && Date() < deadline {
            try? await Task.sleep(nanoseconds: 200_000_000)
        }

        let modes: [ScreenshotMode] = request.mode == .session
            ? [.statusBar, .popover, .agents, .hardware, .activity, .settings]
            : [request.mode]

        for mode in modes {
            present(mode)
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            let manifest = makeManifest(for: mode)
            write(manifest, for: mode)
            await waitForCompletion(of: mode)
            close()
            try? await Task.sleep(nanoseconds: 400_000_000)
        }

        try? Data("done".utf8).write(to: request.directory.appendingPathComponent("session.done"))
        NSApp.terminate(nil)
    }

    private func waitForCompletion(of mode: ScreenshotMode) async {
        let done = request.directory.appendingPathComponent("\(mode.rawValue).done")
        let deadline = Date().addingTimeInterval(30)
        while !FileManager.default.fileExists(atPath: done.path) && Date() < deadline {
            try? await Task.sleep(nanoseconds: 150_000_000)
        }
    }

    private func makeManifest(for mode: ScreenshotMode) -> ScreenshotManifest {
        let screen = NSScreen.screens.first ?? NSScreen.main
        let frame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let window: NSRect?
        switch mode {
        case .statusBar:
            window = nil
        case .popover:
            window = menuBar.popoverScreenFrame
        default:
            window = windowFrame(mode)
        }
        return ScreenshotManifest(
            mode: mode.rawValue,
            scale: Double(screen?.backingScaleFactor ?? 2),
            screenWidth: Double(frame.width),
            screenHeight: Double(frame.height),
            statusItem: menuBar.statusItemScreenRect.map { rect in
                ScreenshotManifest.Rect(
                    x: Double(rect.minX - frame.minX),
                    y: Double(frame.maxY - rect.maxY),
                    width: Double(rect.width),
                    height: Double(rect.height)
                )
            },
            window: window.map { rect in
                ScreenshotManifest.Rect(
                    x: Double(rect.minX - frame.minX),
                    y: Double(frame.maxY - rect.maxY),
                    width: Double(rect.width),
                    height: Double(rect.height)
                )
            }
        )
    }

    private func write(_ manifest: ScreenshotManifest, for mode: ScreenshotMode) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(manifest) {
            try? data.write(to: request.directory.appendingPathComponent("\(mode.rawValue).json"))
        }
        try? Data("ready".utf8).write(to: request.directory.appendingPathComponent("\(mode.rawValue).ready"))
    }
}


/// Neutral backdrop used behind the popover and utility windows so product
/// screenshots are not composed over whatever the desktop happens to show.
final class ScreenshotBackdropWindow: NSWindow {
    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        isOpaque = true
        backgroundColor = NSColor(srgbRed: 0.05, green: 0.08, blue: 0.12, alpha: 1)
        level = .floating
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        contentView = ScreenshotBackdropView(frame: NSRect(origin: .zero, size: screen.frame.size))
        setFrame(screen.frame, display: true)
    }
}

final class ScreenshotBackdropView: NSView {
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let bounds = self.bounds
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let colors: [NSColor] = isDark
            ? [
                NSColor(srgbRed: 0.078, green: 0.145, blue: 0.223, alpha: 1),
                NSColor(srgbRed: 0.035, green: 0.063, blue: 0.102, alpha: 1),
                NSColor(srgbRed: 0.016, green: 0.024, blue: 0.039, alpha: 1)
            ]
            : [
                NSColor(srgbRed: 0.953, green: 0.969, blue: 0.988, alpha: 1),
                NSColor(srgbRed: 0.878, green: 0.906, blue: 0.941, alpha: 1),
                NSColor(srgbRed: 0.796, green: 0.843, blue: 0.894, alpha: 1)
            ]
        NSGradient(colors: colors)?.draw(in: bounds, angle: -90)

        (isDark ? NSColor.white.withAlphaComponent(0.028) : NSColor.black.withAlphaComponent(0.035)).setStroke()
        let grid = NSBezierPath()
        grid.lineWidth = 1
        let step: CGFloat = 44
        var x = bounds.minX
        while x < bounds.maxX {
            grid.move(to: NSPoint(x: x, y: bounds.minY))
            grid.line(to: NSPoint(x: x, y: bounds.maxY))
            x += step
        }
        var y = bounds.minY
        while y < bounds.maxY {
            grid.move(to: NSPoint(x: bounds.minX, y: y))
            grid.line(to: NSPoint(x: bounds.maxX, y: y))
            y += step
        }
        grid.stroke()
    }
}
