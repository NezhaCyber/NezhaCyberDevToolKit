import AppKit
import SwiftUI

enum Palette {
    static let accent = Color.accentColor
    static let ink = Color(nsColor: .labelColor)
    static let secondary = Color(nsColor: .secondaryLabelColor)
    static let tertiary = Color(nsColor: .tertiaryLabelColor)

    static let background = Color(nsColor: .windowBackgroundColor)
    static let surface = Color(nsColor: .controlBackgroundColor)
    static let field = Color(nsColor: .textBackgroundColor)
    static let hairline = Color(nsColor: .separatorColor)

    static let success = Color(nsColor: .systemGreen)
    static let warning = Color(nsColor: .systemOrange)
    static let danger = Color(nsColor: .systemRed)
    static let brand = Color(nsColor: .systemOrange)

    static func tierColor(_ tier: SafetyTier) -> Color {
        switch tier {
        case .safe: return success
        case .rebuild: return warning
        case .caution: return danger
        }
    }

    static func ecosystemColor(_ ecosystem: Ecosystem) -> Color {
        switch ecosystem {
        case .flutter: return Color(nsColor: .systemTeal)
        case .xcode: return Color(nsColor: .systemBlue)
        case .android: return Color(nsColor: .systemGreen)
        case .node: return Color(nsColor: .systemIndigo)
        case .go: return Color(nsColor: .systemCyan)
        case .python: return Color(nsColor: .systemBlue)
        case .rust: return Color(nsColor: .systemOrange)
        case .java: return Color(nsColor: .systemRed)
        case .dotnet: return Color(nsColor: .systemPurple)
        case .cpp: return Color(nsColor: .systemBrown)
        case .docker: return Color(nsColor: .systemBlue)
        case .ruby: return Color(nsColor: .systemPink)
        case .php: return Color(nsColor: .systemPurple)
        case .ai: return Color(nsColor: .systemPink)
        case .system: return Color(nsColor: .systemGray)
        }
    }
}

enum Typography {
    static func title(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight)
    }

    static func number(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default).monospacedDigit()
    }

    static func mono(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }

    static func caption(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

enum Motion {
    static let spring = Animation.spring(response: 0.34, dampingFraction: 0.86)
    static let quick = Animation.easeOut(duration: 0.16)
    static let numeric = Animation.easeOut(duration: 0.38)
}

struct AnimatedBytesText: View, Animatable {
    var bytes: Double
    var font: Font
    var color: Color

    var animatableData: Double {
        get { bytes }
        set { bytes = newValue }
    }

    var body: some View {
        Text(ByteFormat.precise(Int64(max(0, bytes).rounded())))
            .font(font.monospacedDigit())
            .foregroundColor(color)
            .lineLimit(1)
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
        VisualEffectBackground()
            .ignoresSafeArea()
    }
}

struct PressableButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}
