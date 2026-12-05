import AppKit

@main
@MainActor
struct NezhaCyberDevToolKitMain {
    static func main() {
        // `--smc-fan-probe` is the helper the Hardware window re-executes
        // through the administrator prompt. It must never start AppKit: it
        // prints one JSON report and exits.
        if FanProbeCommand.isRequested {
            FanProbeCommand.runAndExit()
        }

        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.run()
    }
}
