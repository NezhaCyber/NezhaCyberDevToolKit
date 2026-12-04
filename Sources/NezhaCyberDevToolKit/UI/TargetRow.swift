import SwiftUI

extension Ecosystem {
    var displayName: String {
        switch self {
        case .flutter: return "Flutter"
        case .xcode: return "Xcode"
        case .android: return "Android"
        case .node: return "Node.js"
        case .go: return "Go"
        case .docker: return "Docker"
        case .ruby: return "Ruby"
        case .php: return "PHP"
        }
    }
}

struct TargetsSectionView: View {
    @ObservedObject var model: AppModel
    let section: TargetSection

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            SectionLabel(
                title: section.ecosystem.displayName,
                trailing: ByteFormat.precise(section.totalBytes)
            )
            VStack(spacing: 5) {
                ForEach(section.targets) { target in
                    TargetRow(model: model, target: target)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}

struct TargetRow: View {
    @ObservedObject var model: AppModel
    let target: ScanTarget

    @State private var hovering = false

    private var isConfirming: Bool { model.confirmingTargetID == target.id }
    private var isBusy: Bool { model.busyTargets.contains(target.id) }
    private var warning: ProcessHabit? { model.warningHabit(for: target) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                EcosystemBadge(ecosystem: target.ecosystem)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(target.title)
                            .font(NezhaFont.title(11.5, weight: .semibold))
                            .foregroundColor(NezhaTheme.ink)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        TierTag(tier: target.tier, label: model.tierLabel(target.tier))
                        if warning != nil {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 8.5))
                                .foregroundColor(NezhaTheme.warning)
                                .help(model.f(.processWarning, model.habitLabel(warning!)))
                        }
                    }

                    Text(target.path)
                        .font(NezhaFont.mono(8.5))
                        .foregroundColor(NezhaTheme.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(target.path)
                }

                Spacer(minLength: 3)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(ByteFormat.precise(target.bytes))
                        .font(NezhaFont.number(10.5))
                        .foregroundColor(target.action == .inspect ? NezhaTheme.secondary : NezhaTheme.ink)
                        .lineLimit(1)
                    if let modified = target.modifiedAt {
                        Text(RelativeTime.string(since: modified, language: model.language))
                            .font(NezhaFont.caption(8))
                            .foregroundColor(NezhaTheme.tertiary)
                            .lineLimit(1)
                    }
                }
                .frame(minWidth: 48, alignment: .trailing)

                trailingControl
            }

            if isConfirming {
                confirmBar
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(hovering ? NezhaTheme.surfaceStrong : NezhaTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    isConfirming ? NezhaTheme.ember.opacity(0.5) : NezhaTheme.hairline,
                    lineWidth: 0.6
                )
        )
        .onHover { hovering = $0 }
        .transition(.opacity.combined(with: .move(edge: .top)))
        .contextMenu {
            if target.action == .delete {
                Button(model.t(.revealInFinder)) { model.reveal(path: target.path) }
            }
            Button(model.t(.copyPath)) { model.copy(path: target.path) }
        }
        .animation(.easeInOut(duration: 0.16), value: isConfirming)
    }

    @ViewBuilder
    private var trailingControl: some View {
        if target.action == .inspect {
            HStack(spacing: 3) {
                Image(systemName: "eye")
                    .font(.system(size: 8))
                Text(model.t(.inspectOnly))
                    .font(NezhaFont.caption(8))
            }
            .foregroundColor(NezhaTheme.tertiary)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Capsule().fill(NezhaTheme.hairline.opacity(0.5)))
            .fixedSize()
        } else if isBusy {
            ProgressView()
                .controlSize(.mini)
                .frame(width: 56)
        } else if isConfirming {
            EmptyView()
        } else {
            Button {
                if model.config.autoCleanSafeCaches && target.tier == .safe && !target.action.isDocker {
                    model.clean(target)
                } else {
                    model.confirmingTargetID = target.id
                }
            } label: {
                Text(model.t(.clean))
                    .font(NezhaFont.caption(9, weight: .semibold))
                    .foregroundColor(NezhaTheme.ember)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(NezhaTheme.ember.opacity(hovering ? 0.16 : 0.09)))
                    .overlay(Capsule().strokeBorder(NezhaTheme.ember.opacity(0.30), lineWidth: 0.6))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
    }

    private var confirmBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.shield.fill")
                .font(.system(size: 8.5))
                .foregroundColor(NezhaTheme.warning)

            VStack(alignment: .leading, spacing: 1) {
                Text(model.f(.confirmCleanTitle, ByteFormat.precise(target.bytes)))
                    .font(NezhaFont.caption(9, weight: .semibold))
                    .foregroundColor(NezhaTheme.ink)
                    .lineLimit(1)
                if let warning {
                    Text(model.f(.processWarning, model.habitLabel(warning)))
                        .font(NezhaFont.caption(8))
                        .foregroundColor(NezhaTheme.warning)
                        .lineLimit(1)
                } else {
                    Text(model.t(.safetyNote))
                        .font(NezhaFont.caption(8))
                        .foregroundColor(NezhaTheme.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 2)

            CapsuleButton(title: model.t(.cancel), tint: NezhaTheme.secondary, compact: true) {
                model.confirmingTargetID = nil
            }
            CapsuleButton(
                title: model.t(.cleanNow),
                filled: true,
                tint: NezhaTheme.ember,
                compact: true
            ) {
                model.clean(target)
            }
        }
        .padding(.leading, 35)
    }
}
