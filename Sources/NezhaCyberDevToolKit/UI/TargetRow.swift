import SwiftUI

extension Ecosystem {
    var displayName: String {
        switch self {
        case .flutter: return "Flutter"
        case .xcode: return "Xcode"
        case .android: return "Android"
        case .node: return "Node.js"
        case .go: return "Go"
        case .python: return "Python"
        case .rust: return "Rust"
        case .java: return "Java"
        case .dotnet: return ".NET"
        case .cpp: return "C / C++"
        case .ruby: return "Ruby"
        case .php: return "PHP"
        case .docker: return "Docker"
        case .ai: return "AI / ML"
        case .agent: return "AI Tools"
        case .system: return "System"
        }
    }
}

struct TargetsSectionView: View {
    @ObservedObject var model: AppModel
    let section: TargetSection

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            SectionLabel(
                title: section.ecosystem.displayName,
                trailing: model.f(
                    .sectionSummary,
                    section.targets.count,
                    ByteFormat.precise(section.totalBytes)
                ),
                help: model.f(
                    .sectionDetail,
                    section.targets.count,
                    ByteFormat.exact(section.totalBytes)
                )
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
                    .fill(Palette.surface)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 0.6)
            )
            .animation(
                reduceMotion ? nil : Motion.spring,
                value: section.targets.map(\.id)
            )
        }
        .padding(.horizontal, 12)
    }
}

struct TargetRow: View {
    @ObservedObject var model: AppModel
    let target: ScanTarget

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
                            .font(Typography.title(12, weight: .semibold))
                            .foregroundColor(Palette.ink)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if let warning {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 8.5))
                                .foregroundColor(Palette.warning)
                                .help(model.f(.processWarning, model.habitLabel(warning)))
                        }
                        if target.requiresAdmin {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 8.5))
                                .foregroundColor(Palette.warning)
                                .help(model.t(.requiresAdmin))
                        }
                    }

                    HStack(spacing: 5) {
                        TierTag(tier: target.tier, label: model.tierLabel(target.tier))
                        Text(displayPath)
                            .font(Typography.mono(9))
                            .foregroundColor(Palette.tertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(target.path)
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(ByteFormat.precise(target.bytes))
                        .font(Typography.number(11))
                        .foregroundColor(target.action == .inspect ? Palette.secondary : Palette.ink)
                        .lineLimit(1)
                    if let modified = target.modifiedAt {
                        Text(RelativeTime.string(since: modified, language: model.language))
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                            .lineLimit(1)
                    }
                }
                .frame(minWidth: 52, alignment: .trailing)
                .help(model.targetSizeDetail(target))
                .accessibilityLabel(model.targetSizeDetail(target))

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
                ? Palette.accent.opacity(0.05)
                : (isBusy ? Palette.accent.opacity(0.035) : (hovering ? Color.primary.opacity(0.035) : Color.clear))
        )
        .onHover { hovering = $0 }
        .animation(Motion.quick, value: hovering)
        .animation(reduceMotion ? nil : Motion.spring, value: isConfirming)
        .transition(.opacity.combined(with: .move(edge: .top)))
        .contextMenu {
            if target.action == .delete {
                Button(model.t(.revealInFinder)) { model.reveal(path: target.path) }
            }
            Button(model.t(.copyPath)) { model.copy(path: target.path) }
        }
    }

    @ViewBuilder
    private var trailingControl: some View {
        if target.action == .inspect {
            HStack(spacing: 3) {
                Image(systemName: "eye")
                    .font(.system(size: 8.5))
                Text(model.t(.inspectOnly))
                    .font(Typography.caption(9))
            }
            .foregroundColor(Palette.tertiary)
            .fixedSize()
        } else if isBusy {
            HStack(spacing: 4) {
                ProgressView()
                    .controlSize(.mini)
                Text(model.t(target.requiresAdmin ? .authorizing : .cleaning))
                    .font(Typography.caption(9))
                    .foregroundColor(Palette.secondary)
                    .lineLimit(1)
            }
            .fixedSize()
        } else if isConfirming {
            EmptyView()
        } else {
            Button {
                if model.config.autoCleanSafeCaches && target.tier == .safe && !target.action.isDocker && !target.requiresAdmin {
                    model.clean(target)
                } else {
                    withAnimation(reduceMotion ? nil : Motion.spring) {
                        model.confirmingTargetID = target.id
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    if target.requiresAdmin {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 8, weight: .semibold))
                    }
                    Text(model.t(.clean))
                        .font(Typography.caption(10.5, weight: .medium))
                }
                    .foregroundColor(hovering ? Palette.accent : Palette.ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(hovering ? 0.08 : 0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Palette.hairline, lineWidth: 0.6)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .fixedSize()
        }
    }

    private var confirmBar: some View {
        HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.f(.confirmCleanTitle, ByteFormat.precise(target.bytes)))
                    .font(Typography.caption(10, weight: .medium))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
                    .help(ByteFormat.exact(target.bytes))
                if target.requiresAdmin {
                    Text(model.t(.requiresAdmin))
                        .font(Typography.caption(9))
                        .foregroundColor(Palette.warning)
                        .lineLimit(1)
                } else if let warning {
                    Text(model.f(.processWarning, model.habitLabel(warning)))
                        .font(Typography.caption(9))
                        .foregroundColor(Palette.warning)
                        .lineLimit(1)
                } else {
                    Text(model.t(.safetyNote))
                        .font(Typography.caption(9))
                        .foregroundColor(Palette.tertiary)
                        .lineLimit(1)
                }
                if target.requiresAdmin {
                    Text(model.t(.adminCleanBody))
                        .font(Typography.caption(8.5))
                        .foregroundColor(Palette.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 2)

            SoftButton(title: model.t(.cancel)) {
                withAnimation(reduceMotion ? nil : Motion.spring) {
                    model.confirmingTargetID = nil
                }
            }
            SoftButton(
                title: model.t(target.requiresAdmin ? .authorizeClean : .cleanNow),
                role: .primary
            ) {
                model.clean(target)
            }
        }
        .padding(.leading, 45)
        .padding(.trailing, 10)
        .padding(.vertical, 7)
    }
}
