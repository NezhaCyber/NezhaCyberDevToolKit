import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var menuBar: MenuBarController?
    private var settingsWindow: NSWindowController?
    private var expandedWindow: NSWindowController?
    private var activityWindow: NSWindowController?
    private var agentsWindow: NSWindowController?
    private var hardwareWindow: NSWindowController?
    private var settingsObserver: WindowCloseObserver?
    private var expandedObserver: WindowCloseObserver?
    private var activityObserver: WindowCloseObserver?
    private var agentsObserver: WindowCloseObserver?
    private var hardwareObserver: WindowCloseObserver?
    private var screenshotSession: ScreenshotSession?
    private var snapshotBackdrop: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let screenshotRequest = ScreenshotRequest.current()
        let model = AppModel()
        if let language = screenshotRequest?.language {
            model.languageOverride = language
        }
        let menuBar = MenuBarController(model: model)
        self.model = model
        self.menuBar = menuBar

        model.openSettingsAction = { [weak self] in self?.showSettings() }
        model.openExpandedAction = { [weak self] in self?.showExpanded() }
        model.openActivityAction = { [weak self] in self?.showActivity() }
        model.openAgentsAction = { [weak self] in self?.showAgents() }
        model.openHardwareAction = { [weak self] in self?.showHardware() }

        installMainMenu()
        menuBar.install()
        model.startProcessMonitoring()

        if let screenshotRequest {
            model.rescan()
            startScreenshotSession(screenshotRequest)
            return
        }

        model.rescan()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu(title: "NezhaCyberDevToolKit")
        appItem.submenu = appMenu
        appMenu.addItem(
            withTitle: NSLocalizedString("Quit NezhaCyberDevToolKit", comment: ""),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )

        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editItem.submenu = editMenu
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: Selector(("cut:")), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: Selector(("copy:")), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: Selector(("paste:")), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: Selector(("selectAll:")), keyEquivalent: "a")

        NSApp.mainMenu = mainMenu
    }

    private func showSettings() {
        menuBar?.closePopover()
        if let window = settingsWindow?.window {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            DispatchQueue.main.async { window.makeFirstResponder(nil) }
            return
        }

        let view = SettingsView(model: model!)
        let hosting = NSHostingController(rootView: view)
        let window = makeWindow(
            title: model!.t(.settingsTitle),
            size: NSSize(width: 680, height: 760),
            content: hosting,
            minSize: NSSize(width: 620, height: 620)
        )

        let observer = WindowCloseObserver { [weak self] in
            self?.settingsWindow = nil
            self?.settingsObserver = nil
            self?.restoreActivationPolicy()
        }
        window.delegate = observer
        settingsObserver = observer

        let controller = NSWindowController(window: window)
        settingsWindow = controller

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { window.makeFirstResponder(nil) }
    }

    private func showExpanded() {
        menuBar?.closePopover()
        if let window = expandedWindow?.window {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            DispatchQueue.main.async { window.makeFirstResponder(nil) }
            return
        }

        let view = PopoverRootView(model: model!, expanded: true)
        let hosting = NSHostingController(rootView: view)
        let window = makeWindow(
            title: model!.t(.overview),
            size: NSSize(width: 1040, height: 760),
            content: hosting,
            minSize: NSSize(width: 860, height: 600)
        )

        let observer = WindowCloseObserver { [weak self] in
            self?.model?.endMonitoring()
            self?.expandedWindow = nil
            self?.expandedObserver = nil
            self?.restoreActivationPolicy()
        }
        window.delegate = observer
        expandedObserver = observer

        let controller = NSWindowController(window: window)
        expandedWindow = controller

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        model?.beginMonitoring()
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { window.makeFirstResponder(nil) }
    }

    private func showActivity() {
        menuBar?.closePopover()
        if let window = activityWindow?.window {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }

        let view = SystemActivityView(model: model!)
        let hosting = NSHostingController(rootView: view)
        let window = makeWindow(
            title: model!.t(.systemActivity),
            size: NSSize(width: 780, height: 560),
            content: hosting,
            minSize: NSSize(width: 680, height: 460)
        )

        let observer = WindowCloseObserver { [weak self] in
            self?.model?.endMonitoring()
            self?.activityWindow = nil
            self?.activityObserver = nil
            self?.restoreActivationPolicy()
        }
        window.delegate = observer
        activityObserver = observer

        let controller = NSWindowController(window: window)
        activityWindow = controller

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        model?.beginMonitoring()
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { window.makeFirstResponder(nil) }
    }

    private func showHardware() {
        menuBar?.closePopover()
        if let window = hardwareWindow?.window {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }

        let view = HardwareView(model: model!)
        let hosting = NSHostingController(rootView: view)
        // The hardware panel is a scrolling inspector whose ideal height is
        // larger than the screen, so the hosting controller must not drive the
        // window size; `makeWindow` sets the documented size instead.
        hosting.sizingOptions = []
        let window = makeWindow(
            title: model!.t(.hardware),
            size: NSSize(width: 920, height: 880),
            content: hosting,
            minSize: NSSize(width: 800, height: 640)
        )

        let observer = WindowCloseObserver { [weak self] in
            self?.hardwareWindow = nil
            self?.hardwareObserver = nil
            self?.restoreActivationPolicy()
        }
        window.delegate = observer
        hardwareObserver = observer

        // The panel is tall; park it just under the menu bar so its full
        // height stays on screen instead of being centred and clipped.
        if let screen = NSScreen.main {
            let visible = screen.visibleFrame
            window.setFrameTopLeftPoint(NSPoint(
                x: visible.midX - window.frame.width / 2,
                y: visible.maxY - 48
            ))
        }

        let controller = NSWindowController(window: window)
        hardwareWindow = controller

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { window.makeFirstResponder(nil) }
    }

    private func showAgents() {
        menuBar?.closePopover()
        if let window = agentsWindow?.window {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            model?.refreshAgents()
            return
        }

        let view = AgentToolsView(model: model!)
        let hosting = NSHostingController(rootView: view)
        let window = makeWindow(
            title: model!.t(.aiTools),
            size: NSSize(width: 860, height: 760),
            content: hosting,
            minSize: NSSize(width: 720, height: 560)
        )

        let observer = WindowCloseObserver { [weak self] in
            self?.agentsWindow = nil
            self?.agentsObserver = nil
            self?.restoreActivationPolicy()
        }
        window.delegate = observer
        agentsObserver = observer

        let controller = NSWindowController(window: window)
        agentsWindow = controller

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        model?.refreshAgents()
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { window.makeFirstResponder(nil) }
    }

    private func makeWindow(
        title: String,
        size: NSSize,
        content: NSViewController,
        minSize: NSSize
    ) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = false
        window.isMovableByWindowBackground = false
        window.isReleasedWhenClosed = false
        window.minSize = minSize
        window.contentViewController = content
        window.setContentSize(size)
        window.center()
        return window
    }

    // MARK: - Documentation screenshots

    private func startScreenshotSession(_ request: ScreenshotRequest) {
        guard let model, let menuBar else { return }
        let session = ScreenshotSession(
            request: request,
            model: model,
            menuBar: menuBar,
            present: { [weak self] mode in self?.presentScreenshot(mode) },
            windowFrame: { [weak self] mode in self?.screenshotWindowFrame(mode) },
            close: { [weak self] in self?.closeScreenshotWindows() }
        )
        screenshotSession = session
        session.start()
    }

    private func presentScreenshot(_ mode: ScreenshotMode) {
        switch mode {
        case .statusBar:
            snapshotBackdrop?.orderOut(nil)
            menuBar?.pinPopoverForPresentation()
        case .popover:
            ensureSnapshotBackdrop()
            menuBar?.pinPopoverForPresentation()
            menuBar?.showPopover()
        case .agents:
            ensureSnapshotBackdrop()
            showAgents()
            floatScreenshotWindow(agentsWindow?.window)
        case .hardware:
            ensureSnapshotBackdrop()
            showHardware()
            floatScreenshotWindow(hardwareWindow?.window)
        case .activity:
            ensureSnapshotBackdrop()
            showActivity()
            floatScreenshotWindow(activityWindow?.window)
        case .settings:
            ensureSnapshotBackdrop()
            showSettings()
            floatScreenshotWindow(settingsWindow?.window)
        case .expanded:
            ensureSnapshotBackdrop()
            showExpanded()
            floatScreenshotWindow(expandedWindow?.window)
        case .session:
            break
        }
    }

    private func ensureSnapshotBackdrop() {
        guard snapshotBackdrop == nil, let screen = NSScreen.screens.first else { return }
        let window = ScreenshotBackdropWindow(screen: screen)
        snapshotBackdrop = window
        window.orderFrontRegardless()
    }

    private func floatScreenshotWindow(_ window: NSWindow?) {
        guard let window else { return }
        // One level above the screenshot backdrop, and join the active Space so
        // a standard titlebar window is never caught behind the backdrop.
        window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        window.collectionBehavior.insert(.canJoinAllSpaces)
        window.orderFrontRegardless()
    }

    private func screenshotWindowFrame(_ mode: ScreenshotMode) -> NSRect? {
        switch mode {
        case .popover: return menuBar?.popoverScreenFrame
        case .agents: return agentsWindow?.window?.frame
        case .hardware: return hardwareWindow?.window?.frame
        case .activity: return activityWindow?.window?.frame
        case .settings: return settingsWindow?.window?.frame
        case .expanded: return expandedWindow?.window?.frame
        case .statusBar, .session: return nil
        }
    }

    private func closeScreenshotWindows() {
        menuBar?.closePopover()
        settingsWindow?.close()
        agentsWindow?.close()
        hardwareWindow?.close()
        activityWindow?.close()
        expandedWindow?.close()
    }

    private func restoreActivationPolicy() {
        if settingsWindow == nil && expandedWindow == nil && activityWindow == nil && agentsWindow == nil && hardwareWindow == nil {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

final class WindowCloseObserver: NSObject, NSWindowDelegate {
    private let onClose: () -> Void

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
        super.init()
    }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }
}
