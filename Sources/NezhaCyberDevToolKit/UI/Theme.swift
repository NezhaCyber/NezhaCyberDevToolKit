import AppKit
import SwiftUI

enum NezhaTheme {
    static func dual(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light, alpha: alpha)
        })
    }

    static let ember = dual(light: 0xC2410C, dark: 0xFF6B2C)
    static let crimson = dual(light: 0x9F1239, dark: 0xFF4757)
    static let gold = dual(light: 0xA16207, dark: 0xF2C14E)
    static let jade = dual(light: 0x0F766E, dark: 0x3DDC97)
    static let warning = dual(light: 0xB45309, dark: 0xFBBF24)

    static let ink = dual(light: 0x1B1210, dark: 0xF6EDE3)
    static let secondary = dual(light: 0x6E5B50, dark: 0xB9AAA0)
    static let tertiary = dual(light: 0x95857A, dark: 0x8B8079)

    static let surface = dual(light: 0xFFFFFF, dark: 0x1A1418, alpha: 0.52)
    static let surfaceStrong = dual(light: 0xFFFFFF, dark: 0x241C22, alpha: 0.80)
    static let hairline = dual(light: 0x1B1210, dark: 0xFFFFFF, alpha: 0.09)
    static let popoverTop = dual(light: 0xFFF7EC, dark: 0x120D10, alpha: 0.35)
    static let popoverBottom = dual(light: 0xF3E8DA, dark: 0x0A0709, alpha: 0.25)
    static let field = dual(light: 0xFFFFFF, dark: 0x120E11, alpha: 0.35)

    static func tierColor(_ tier: SafetyTier) -> Color {
        switch tier {
        case .safe: return jade
        case .rebuild: return gold
        case .caution: return crimson
        }
    }

    static func ecosystemColor(_ ecosystem: Ecosystem) -> Color {
        switch ecosystem {
        case .flutter: return dual(light: 0x0369A1, dark: 0x54C7FF)
        case .xcode: return dual(light: 0x2563EB, dark: 0x7AA7FF)
        case .android: return dual(light: 0x15803D, dark: 0x4ADE80)
        case .node: return dual(light: 0x3F6212, dark: 0xA3E635)
        case .go: return dual(light: 0x0E7490, dark: 0x67E8F9)
        case .docker: return dual(light: 0x1D4ED8, dark: 0x60A5FA)
        case .ruby: return dual(light: 0x9F1239, dark: 0xFB7185)
        case .php: return dual(light: 0x5B21B6, dark: 0xC4B5FD)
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

    static func caption(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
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
            LinearGradient(
                colors: [NezhaTheme.popoverTop, .clear, NezhaTheme.popoverBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
