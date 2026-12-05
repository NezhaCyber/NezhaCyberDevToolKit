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
        button.image = StatusBarGlyph.idle()
        button.imagePosition = .imageLeading
        button.imageHugsTitle = true
        button.target = self
        button.action = #selector(handleStatusClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)
        button.toolTip = "Cache manager"

        let hosting = NSHostingController(rootView: PopoverRootView(model: model))
        hosting.view.setFrameSize(NSSize(width: 440, height: 620))
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: 440, height: 620)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        observeModel()
        applyStatusItem(presentation())
    }

    /// Keeps the status item in sync with scanning, configuration and results.
    private func observeModel() {
        model.$menuBarTitle
            .combineLatest(model.$config, model.$scanning, model.$scanProgress)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in self?.refreshStatusItem() }
            }
            .store(in: &cancellables)

        model.$targets
            .combineLatest(model.$lastScanAt)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in self?.refreshStatusItem() }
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
    }

    private func refreshStatusItem() {
        applyStatusItem(presentation())
    }

    private func presentation() -> StatusBarPresentation {
        StatusBarPresentation.make(
            showSize: model.config.showSizeInMenuBar,
            totalReclaimable: model.totalReclaimable,
            itemCount: model.cleanableCount,
            lastScanText: model.scanAgeText,
            scanning: model.scanning,
            scanProgress: model.scanProgress,
            language: model.language
        )
    }

    private func applyStatusItem(_ presentation: StatusBarPresentation) {
        guard let button = statusItem.button else { return }
        button.image = presentation.isScanning
            ? StatusBarGlyph.scanning(progress: presentation.progress)
            : StatusBarGlyph.idle()
        button.title = presentation.title.isEmpty ? "" : "  \(presentation.title)"
        button.toolTip = presentation.tooltip
        button.setAccessibilityLabel(presentation.accessibilityLabel)
    }

    func closePopover() {
        guard popover.isShown else { return }
        popover.performClose(nil)
    }

    /// Presentation hook used by the documentation screenshot runner.
    func showPopover() {
        guard !popover.isShown, let button = statusItem.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        DispatchQueue.main.async {
            self.popover.contentViewController?.view.window?.makeFirstResponder(nil)
        }
    }

    func pinPopoverForPresentation() {
        popover.behavior = .applicationDefined
    }

    func restorePopoverBehavior() {
        popover.behavior = model.config.pinPopover ? .applicationDefined : .transient
    }

    var statusItemScreenRect: NSRect? {
        guard let button = statusItem.button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    var popoverScreenFrame: NSRect? {
        popover.contentViewController?.view.window?.frame
    }

    func popoverWillShow(_ notification: Notification) {
        model.beginMonitoring()
    }

    func popoverDidClose(_ notification: Notification) {
        model.endMonitoring()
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
        showPopover()
    }

    private func showMenu() {
        let menu = NSMenu()
        let presentation = presentation()

        let header = NSMenuItem(title: presentation.menuHeader, action: nil, keyEquivalent: "")
        header.isEnabled = false
        let icon = StatusBarGlyph.idle()
        icon.size = NSSize(width: 16, height: 16)
        header.image = icon
        menu.addItem(header)

        let detail = NSMenuItem(title: presentation.menuDetail, action: nil, keyEquivalent: "")
        detail.isEnabled = false
        detail.attributedTitle = NSAttributedString(
            string: presentation.menuDetail,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        )
        menu.addItem(detail)
        menu.addItem(.separator())

        let rescan = NSMenuItem(title: model.t(.rescan), action: #selector(triggerRescan), keyEquivalent: "r")
        rescan.target = self
        menu.addItem(rescan)

        let agents = NSMenuItem(title: model.t(.aiTools), action: #selector(triggerAgents), keyEquivalent: "")
        agents.target = self
        menu.addItem(agents)

        let hardware = NSMenuItem(title: model.t(.hardware), action: #selector(triggerHardware), keyEquivalent: "")
        hardware.target = self
        menu.addItem(hardware)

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

    @objc private func triggerAgents() {
        closePopover()
        model.openAgents()
    }

    @objc private func triggerHardware() {
        closePopover()
        model.openHardware()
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
