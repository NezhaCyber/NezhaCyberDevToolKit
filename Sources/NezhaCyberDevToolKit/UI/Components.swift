import SwiftUI

extension Ecosystem {
    var symbolName: String {
        switch self {
        case .flutter: return "wind"
        case .xcode: return "hammer.fill"
        case .android: return "candybarphone"
        case .node: return "shippingbox.fill"
        case .go: return "chevron.left.forwardslash.chevron.right"
        case .python: return "curlybraces"
        case .rust: return "gearshape.2"
        case .java: return "cup.and.saucer.fill"
        case .dotnet: return "square.grid.2x2"
        case .cpp: return "hammer"
        case .docker: return "cube.fill"
        case .ruby: return "diamond.fill"
        case .php: return "globe"
        case .ai: return "cpu"
        case .agent: return "sparkles"
        case .system: return "lock.shield"
        }
    }
}

struct EcosystemBadge: View {
    let ecosystem: Ecosystem

    var body: some View {
        let color = Palette.ecosystemColor(ecosystem)
        Image(systemName: ecosystem.symbolName)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(color)
            .frame(width: 26, height: 26)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(color.opacity(0.11))
            )
            .accessibilityHidden(true)
    }
}

struct TierTag: View {
    let tier: SafetyTier
    let label: String

    var body: some View {
        let color = Palette.tierColor(tier)
        Text(label)
            .font(Typography.caption(8.5, weight: .medium))
            .foregroundColor(color)
            .padding(.horizontal, 4.5)
            .padding(.vertical, 1.5)
            .background(Capsule().fill(color.opacity(0.10)))
            .fixedSize()
    }
}

struct IconButton: View {
    let systemName: String
    let help: String
    var active = false
    var size: CGFloat = 26
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11.5, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundColor(active ? Palette.accent : Palette.secondary)
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(hovering ? Color.primary.opacity(0.07) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering = $0 }
        .animation(Motion.quick, value: hovering)
        .help(help)
    }
}

struct SoftButton: View {
    enum Role {
        case primary
        case secondary
    }

    let title: String
    var systemImage: String?
    var role: Role = .secondary
    var tint: Color = Palette.accent
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 9.5, weight: .medium))
                }
                Text(title)
                    .font(Typography.caption(10.5, weight: .medium))
            }
            .foregroundColor(role == .primary ? .white : Palette.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(role == .primary ? tint : Color.primary.opacity(hovering ? 0.09 : 0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(
                        role == .primary ? Color.clear : Palette.hairline,
                        lineWidth: 0.6
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering = $0 }
        .animation(Motion.quick, value: hovering)
        .opacity(isEnabled ? 1 : 0.42)
    }
}

struct SectionLabel: View {
    let title: String
    let trailing: String
    var help: String?

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(Typography.caption(10.5, weight: .semibold))
                .foregroundColor(Palette.secondary)
            Spacer()
            Text(trailing)
                .font(Typography.mono(9.5))
                .foregroundColor(Palette.tertiary)
        }
        .padding(.horizontal, 14)
        .help(help ?? "")
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(Palette.hairline)
            .frame(height: 0.6)
    }
}
