import AppKit
import SwiftUI

enum NezhaTheme {
    static func dual(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light, alpha: alpha)
        })
    }

    static let ember = dual(light: 0xB8430F, dark: 0xFF7A45)
    static let crimson = dual(light: 0x9B1B37, dark: 0xFF5F70)
    static let gold = dual(light: 0x8F6A16, dark: 0xEBC45A)
    static let jade = dual(light: 0x0E6E63, dark: 0x45D6A1)
    static let warning = dual(light: 0x9A5A0A, dark: 0xF2B544)

    static let ink = dual(light: 0x1D1815, dark: 0xF5EEE7)
    static let secondary = dual(light: 0x6C5F56, dark: 0xB1A69D)
    static let tertiary = dual(light: 0x92857A, dark: 0x857A73)

    static let background = dual(light: 0xF4EFE8, dark: 0x141113)
    static let surface = dual(light: 0xFFFFFF, dark: 0x201C1F, alpha: 0.66)
    static let surfaceStrong = dual(light: 0xFFFFFF, dark: 0x2B2529, alpha: 0.86)
    static let field = dual(light: 0xFFFFFF, dark: 0x100D0F, alpha: 0.50)
    static let hairline = dual(light: 0x1D1815, dark: 0xFFFFFF, alpha: 0.085)
    static let hairlineStrong = dual(light: 0x1D1815, dark: 0xFFFFFF, alpha: 0.16)
    static let popoverTop = dual(light: 0xFAF6F0, dark: 0x1A1518, alpha: 0.55)
    static let popoverBottom = dual(light: 0xF1EAE1, dark: 0x0F0C0E, alpha: 0.45)

    static func tierColor(_ tier: SafetyTier) -> Color {
        switch tier {
        case .safe: return jade
        case .rebuild: return gold
        case .caution: return crimson
        }
    }

    static func ecosystemColor(_ ecosystem: Ecosystem) -> Color {
        switch ecosystem {
        case .flutter: return dual(light: 0x0B6E99, dark: 0x63C7F2)
        case .xcode: return dual(light: 0x2F65C9, dark: 0x8AB0FF)
        case .android: return dual(light: 0x2E7D3B, dark: 0x6FD07F)
        case .node: return dual(light: 0x4D671C, dark: 0xAED96A)
        case .go: return dual(light: 0x0E6E80, dark: 0x6BD5E4)
        case .docker: return dual(light: 0x265D9F, dark: 0x86AEFA)
        case .ruby: return dual(light: 0x932C40, dark: 0xF28398)
        case .php: return dual(light: 0x564795, dark: 0xB3A2F0)
        }
    }
}

enum NezhaFont {
    static func title(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight)
    }

    static func number(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .rounded).monospacedDigit()
    }

    static func mono(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }

    static func caption(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

private extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blendingMode
    }
}

struct PopoverBackdrop: View {
    var body: some View {
        ZStack {
            VisualEffectBackground()
            NezhaTheme.background.opacity(0.72)
            LinearGradient(
                colors: [NezhaTheme.popoverTop, .clear, NezhaTheme.popoverBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .opacity(0.55)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
