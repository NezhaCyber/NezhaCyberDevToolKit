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
        VStack(spacing: 6) {
            SectionLabel(
                title: section.ecosystem.displayName,
                trailing: ByteFormat.precise(section.totalBytes)
            )

            VStack(spacing: 0) {
                ForEach(Array(section.targets.enumerated()), id: \.element.id) { index, target in
                    TargetRow(model: model, target: target)
                    if index < section.targets.count - 1 {
                        DividerLine()
                            .padding(.leading, 45)
                            .padding(.trailing, 10)
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(NezhaTheme.surface)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(NezhaTheme.hairline, lineWidth: 0.6)
            )
        }
        .padding(.horizontal, 12)
    }
}

struct TargetRow: View {
    @ObservedObject var model: AppModel
    let target: ScanTarget

    @State private var hovering = false

    private var isConfirming: Bool { model.confirmingTargetID == target.id }
    private var isBusy: Bool { model.busyTargets.contains(target.id) }
    private var warning: ProcessHabit? { model.warningHabit(for: target) }

    private var displayPath: String {
        if target.action.isDocker { return target.path }
        return PathTools.contract(URL(fileURLWithPath: target.path), home: model.paths.home)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                EcosystemBadge(ecosystem: target.ecosystem)

                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 5) {
                        Text(target.title)
                            .font(NezhaFont.title(12, weight: .semibold))
                            .foregroundColor(NezhaTheme.ink)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if let warning {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 8.5))
                                .foregroundColor(NezhaTheme.warning)
                                .help(model.f(.processWarning, model.habitLabel(warning)))
                        }
                    }

                    HStack(spacing: 5) {
                        TierTag(tier: target.tier, label: model.tierLabel(target.tier))
                        Text(displayPath)
                            .font(NezhaFont.mono(9))
                            .foregroundColor(NezhaTheme.tertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(target.path)
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(ByteFormat.precise(target.bytes))
                        .font(NezhaFont.number(11))
                        .foregroundColor(target.action == .inspect ? NezhaTheme.secondary : NezhaTheme.ink)
                        .lineLimit(1)
                    if let modified = target.modifiedAt {
                        Text(RelativeTime.string(since: modified, language: model.language))
                            .font(NezhaFont.caption(9))
                            .foregroundColor(NezhaTheme.tertiary)
                            .lineLimit(1)
                    }
                }
                .frame(minWidth: 52, alignment: .trailing)

                trailingControl
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            if isConfirming {
                DividerLine().padding(.leading, 45)
                confirmBar
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            isConfirming
                ? NezhaTheme.ember.opacity(0.05)
                : (hovering ? NezhaTheme.hairline.opacity(0.55) : Color.clear)
        )
        .onHover { hovering = $0 }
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
                    .font(.system(size: 8.5))
                Text(model.t(.inspectOnly))
                    .font(NezhaFont.caption(9))
            }
            .foregroundColor(NezhaTheme.tertiary)
            .fixedSize()
        } else if isBusy {
            ProgressView()
                .controlSize(.mini)
                .frame(width: 48)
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
                    .font(NezhaFont.caption(10.5, weight: .medium))
                    .foregroundColor(hovering ? NezhaTheme.ember : NezhaTheme.ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(NezhaTheme.surfaceStrong)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(
                                hovering ? NezhaTheme.ember.opacity(0.35) : NezhaTheme.hairlineStrong,
                                lineWidth: 0.6
                            )
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
    }

    private var confirmBar: some View {
        HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.f(.confirmCleanTitle, ByteFormat.precise(target.bytes)))
                    .font(NezhaFont.caption(10, weight: .medium))
                    .foregroundColor(NezhaTheme.ink)
                    .lineLimit(1)
                if let warning {
                    Text(model.f(.processWarning, model.habitLabel(warning)))
                        .font(NezhaFont.caption(9))
                        .foregroundColor(NezhaTheme.warning)
                        .lineLimit(1)
                } else {
                    Text(model.t(.safetyNote))
                        .font(NezhaFont.caption(9))
                        .foregroundColor(NezhaTheme.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 2)

            SoftButton(title: model.t(.cancel)) {
                model.confirmingTargetID = nil
            }
            SoftButton(title: model.t(.cleanNow), role: .primary) {
                model.clean(target)
            }
        }
        .padding(.leading, 45)
        .padding(.trailing, 10)
        .padding(.vertical, 7)
    }
}
