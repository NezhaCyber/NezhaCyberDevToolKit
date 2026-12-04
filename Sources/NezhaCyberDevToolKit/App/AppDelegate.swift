import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var menuBar: MenuBarController?
    private var settingsWindow: NSWindowController?
    private var expandedWindow: NSWindowController?
    private var activityWindow: NSWindowController?
    private var settingsObserver: WindowCloseObserver?
    private var expandedObserver: WindowCloseObserver?
    private var activityObserver: WindowCloseObserver?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let model = AppModel()
        let menuBar = MenuBarController(model: model)
        self.model = model
        self.menuBar = menuBar

        model.openSettingsAction = { [weak self] in self?.showSettings() }
        model.openExpandedAction = { [weak self] in self?.showExpanded() }
        model.openActivityAction = { [weak self] in self?.showActivity() }

        installMainMenu()
        menuBar.install()
        model.startProcessMonitoring()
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
            size: NSSize(width: 780, height: 680),
            content: hosting,
            minSize: NSSize(width: 680, height: 560)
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

    private func makeWindow(
        title: String,
        size: NSSize,
        content: NSViewController,
        minSize: NSSize
    ) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = minSize
        window.contentViewController = content
        window.setContentSize(size)
        window.center()
        return window
    }

    private func restoreActivationPolicy() {
        if settingsWindow == nil && expandedWindow == nil && activityWindow == nil {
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
