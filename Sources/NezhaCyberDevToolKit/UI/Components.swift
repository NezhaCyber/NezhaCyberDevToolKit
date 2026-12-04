import SwiftUI

struct SealMark: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [NezhaTheme.ember.opacity(0.20), NezhaTheme.gold.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [NezhaTheme.ember, NezhaTheme.gold],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
            Image(systemName: "flame.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(NezhaTheme.ember)
        }
        .frame(width: 30, height: 30)
        .accessibilityLabel("Nezha")
    }
}

struct EcosystemBadge: View {
    let ecosystem: Ecosystem

    var body: some View {
        let color = NezhaTheme.ecosystemColor(ecosystem)
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.92), color.opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
            Text(ecosystem.monogram)
                .font(.system(size: ecosystem == .php ? 7.5 : 8.5, weight: .bold, design: .rounded))
                .foregroundColor(.white)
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
            .font(NezhaFont.caption(8.5, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 1.5)
            .background(Capsule().fill(color.opacity(0.12)))
            .overlay(Capsule().strokeBorder(color.opacity(0.28), lineWidth: 0.5))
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
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(active ? NezhaTheme.ember : NezhaTheme.secondary)
                .frame(width: size, height: size)
                .background(
                    Circle().fill(hovering ? NezhaTheme.surfaceStrong : Color.clear)
                )
                .overlay(
                    Circle().strokeBorder(hovering ? NezhaTheme.hairline : Color.clear, lineWidth: 0.5)
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(help)
    }
}

struct CapsuleButton: View {
    let title: String
    var systemImage: String?
    var filled = false
    var tint: Color = NezhaTheme.ember
    var compact = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: compact ? 8.5 : 9.5, weight: .semibold))
                }
                Text(title).font(NezhaFont.caption(compact ? 9 : 10, weight: .semibold))
            }
            .foregroundColor(filled ? Color.white : tint)
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, compact ? 4 : 5)
            .background(
                Capsule().fill(filled ? tint : tint.opacity(hovering ? 0.16 : 0.08))
            )
            .overlay(
                Capsule().strokeBorder(tint.opacity(filled ? 0 : 0.28), lineWidth: 0.6)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct SectionLabel: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack(spacing: 6) {
            Text(title.uppercased())
                .font(NezhaFont.caption(9, weight: .semibold))
                .tracking(0.7)
                .foregroundColor(NezhaTheme.tertiary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(NezhaFont.mono(9))
                    .foregroundColor(NezhaTheme.tertiary)
            }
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
