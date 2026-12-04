import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarController: NSObject, NSPopoverDelegate {
    private let model: AppModel
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private var cancellables = Set<AnyCancellable>()
    private var isPinned = false

    init(model: AppModel) {
        self.model = model
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
    }

    func install() {
        guard let button = statusItem.button else { return }
        button.image = StatusIcon.make()
        button.imagePosition = .imageLeading
        button.target = self
        button.action = #selector(handleStatusClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        button.toolTip = "Cache manager"

        let hosting = NSHostingController(rootView: PopoverRootView(model: model))
        hosting.view.setFrameSize(NSSize(width: 440, height: 620))
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: 440, height: 620)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        model.$menuBarTitle
            .combineLatest(model.$config)
            .receive(on: RunLoop.main)
            .sink { [weak self] title, config in
                Task { @MainActor [weak self] in
                    self?.applyTitle(title, showSize: config.showSizeInMenuBar)
                }
            }
            .store(in: &cancellables)

        model.$config
            .map { $0.pinPopover }
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] pinned in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.isPinned = pinned
                    self.popover.behavior = pinned ? .applicationDefined : .transient
                }
            }
            .store(in: &cancellables)

        applyTitle(model.menuBarTitle, showSize: model.config.showSizeInMenuBar)
    }

    func closePopover() {
        guard popover.isShown else { return }
        popover.performClose(nil)
    }

    func popoverWillShow(_ notification: Notification) {
        model.beginMonitoring()
    }

    func popoverDidClose(_ notification: Notification) {
        model.endMonitoring()
    }

    private func applyTitle(_ title: String, showSize: Bool) {
        guard let button = statusItem.button else { return }
        button.title = showSize ? " \(title)" : ""
        let detail = model.totalDetail
        button.toolTip = "Cache manager — \(title) \(model.t(.totalReclaimable)) · \(ByteFormat.exact(model.totalReclaimable))"
        button.setAccessibilityLabel("Cache manager \(title). \(detail)")
    }

    @objc private func handleStatusClick() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        model.rescanIfNeeded()
        NSApp.activate(ignoringOtherApps: true)
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        DispatchQueue.main.async {
            self.popover.contentViewController?.view.window?.makeFirstResponder(nil)
        }
    }

    private func showMenu() {
        let menu = NSMenu()

        let rescan = NSMenuItem(title: model.t(.rescan), action: #selector(triggerRescan), keyEquivalent: "r")
        rescan.target = self
        menu.addItem(rescan)

        let activity = NSMenuItem(title: model.t(.systemActivity), action: #selector(triggerActivity), keyEquivalent: "")
        activity.target = self
        menu.addItem(activity)

        let settings = NSMenuItem(title: model.t(.settings), action: #selector(triggerSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let expand = NSMenuItem(title: model.t(.expand), action: #selector(triggerExpand), keyEquivalent: "")
        expand.target = self
        menu.addItem(expand)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: model.t(.quit), action: #selector(triggerQuit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        if let button = statusItem.button {
            menu.popUp(
                positioning: nil,
                at: NSPoint(x: 0, y: button.bounds.height + 4),
                in: button
            )
        }
    }

    @objc private func triggerRescan() {
        model.rescan()
    }

    @objc private func triggerActivity() {
        closePopover()
        model.openActivity()
    }

    @objc private func triggerSettings() {
        closePopover()
        model.openSettings()
    }

    @objc private func triggerExpand() {
        closePopover()
        model.openExpanded()
    }

    @objc private func triggerQuit() {
        NSApp.terminate(nil)
    }
}

enum StatusIcon {
    static func make() -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        guard let image = NSImage(systemSymbolName: "internaldrive", accessibilityDescription: "Cache manager")?
            .withSymbolConfiguration(configuration) else { return nil }
        image.isTemplate = true
        return image
    }
}
