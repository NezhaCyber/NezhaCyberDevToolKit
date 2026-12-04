import SwiftUI

struct SealMark: View {
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [NezhaTheme.ember, NezhaTheme.crimson],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6)
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.43, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Nezha")
    }
}

struct EcosystemBadge: View {
    let ecosystem: Ecosystem

    var body: some View {
        let color = NezhaTheme.ecosystemColor(ecosystem)
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(color.opacity(0.13))
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(color.opacity(0.18), lineWidth: 0.5)
            Text(ecosystem.monogram)
                .font(.system(size: ecosystem == .php ? 7 : 8.5, weight: .bold, design: .rounded))
                .foregroundColor(color)
        }
        .frame(width: 26, height: 26)
    }
}

struct TierTag: View {
    let tier: SafetyTier
    let label: String

    var body: some View {
        let color = NezhaTheme.tierColor(tier)
        Text(label)
            .font(NezhaFont.caption(8.5, weight: .medium))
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
                .foregroundColor(active ? NezhaTheme.ember : NezhaTheme.secondary)
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(hovering ? NezhaTheme.hairline : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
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
    var tint: Color = NezhaTheme.ember
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 9, weight: .medium))
                }
                Text(title)
                    .font(NezhaFont.caption(10.5, weight: .medium))
            }
            .foregroundColor(role == .primary ? .white : NezhaTheme.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(role == .primary ? tint.opacity(hovering ? 1 : 0.94) : NezhaTheme.surfaceStrong)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(
                        role == .primary
                            ? Color.white.opacity(0.14)
                            : (hovering ? tint.opacity(0.38) : NezhaTheme.hairlineStrong),
                        lineWidth: 0.6
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .opacity(isEnabled ? 1 : 0.45)
    }
}

struct SectionLabel: View {
    let title: String
    let trailing: String

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(NezhaFont.caption(10.5, weight: .semibold))
                .foregroundColor(NezhaTheme.secondary)
            Spacer()
            Text(trailing)
                .font(NezhaFont.mono(9.5))
                .foregroundColor(NezhaTheme.tertiary)
        }
        .padding(.horizontal, 14)
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle()
            .fill(NezhaTheme.hairline)
            .frame(height: 0.6)
    }
}
