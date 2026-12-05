import Combine
import SwiftUI

struct AgentToolsView: View {
    @ObservedObject var model: AppModel
    @State private var pendingTarget: ScanTarget?

    private let refreshTimer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    private var detected: [AgentStatus] {
        model.agentStatuses.filter { $0.state != .notInstalled }
    }

    private var missing: [AgentStatus] {
        model.agentStatuses.filter { $0.state == .notInstalled }
    }

    private var runningCount: Int {
        model.agentStatuses.filter(\.running).count
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 16) {
                header

                if model.agentStatuses.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(model.t(.collectingMetrics))
                            .font(Typography.caption(11))
                            .foregroundColor(Palette.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 140)
                } else {
                    ForEach(detected) { agent in
                        AgentCard(model: model, agent: agent) { target in
                            pendingTarget = target
                        }
                    }

                    if !missing.isEmpty {
                        missingSection
                    }
                }

                Label(model.t(.agentSkillsSafe), systemImage: "lock.shield")
                    .font(Typography.caption(10.5, weight: .medium))
                    .foregroundColor(Palette.secondary)
                Text(model.t(.agentCacheNote))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.tertiary)
            }
            .padding(22)
            .frame(maxWidth: 980)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 720, minHeight: 560)
        .alert(item: $pendingTarget) { target in
            Alert(
                title: Text(model.f(.confirmCleanTitle, ByteFormat.precise(target.bytes))),
                message: Text(model.t(.agentCacheNote)),
                primaryButton: .destructive(Text(model.t(.cleanNow))) {
                    model.clean(target)
                },
                secondaryButton: .cancel(Text(model.t(.cancel)))
            )
        }
        .onAppear { model.refreshAgents() }
        .onReceive(refreshTimer) { _ in model.refreshAgents() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(model.f(.agentDetectedCount, detected.count, runningCount))
                    .font(Typography.title(17, weight: .semibold))
                    .foregroundColor(Palette.ink)
                Text(model.t(.aiToolsHint))
                    .font(Typography.caption(11))
                    .foregroundColor(Palette.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            Button {
                model.refreshAgents()
            } label: {
                Label(model.t(.agentRefresh), systemImage: "arrow.clockwise")
                    .font(Typography.caption(10.5, weight: .medium))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private var missingSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(model.t(.agentNotDetected))
                .font(Typography.title(12, weight: .semibold))
                .foregroundColor(Palette.secondary)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 190), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(missing) { agent in
                    HStack(spacing: 7) {
                        Image(systemName: agent.symbol)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(Palette.tertiary)
                            .frame(width: 16)
                        Text(agent.name)
                            .font(Typography.caption(10.5))
                            .foregroundColor(Palette.secondary)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Text(model.t(.agentNotInstalled))
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Palette.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Palette.hairline, lineWidth: 0.6)
                    )
                }
            }
        }
        .padding(.top, 2)
    }
}

private struct AgentCard: View {
    @ObservedObject var model: AppModel
    let agent: AgentStatus
    let onClean: (ScanTarget) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: agent.symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(stateColor)
                    .frame(width: 30, height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(stateColor.opacity(0.12))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(agent.name)
                            .font(Typography.title(13, weight: .semibold))
                            .foregroundColor(Palette.ink)
                        StatusPill(text: stateText, color: stateColor)
                    }
                    Text(detailPath)
                        .font(Typography.mono(9.5))
                        .foregroundColor(Palette.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(detailPath)
                }

                Spacer(minLength: 10)

                metric(
                    title: model.t(.agentMemory),
                    value: agent.running ? ByteFormat.compact(agent.memoryBytes) : "—",
                    subtitle: agent.running
                        ? model.f(.agentProcesses, agent.processCount)
                        : model.t(.agentIdle)
                )

                metric(
                    title: model.t(.agentCache),
                    value: agent.cacheBytes > 0 ? ByteFormat.compact(agent.cacheBytes) : "—",
                    subtitle: model.f(.agentCacheCount, agent.caches.count)
                )
            }

            if agent.running {
                Label(model.t(.agentRunningWarning), systemImage: "exclamationmark.triangle.fill")
                    .font(Typography.caption(9.5))
                    .foregroundColor(Palette.warning)
            }

            if agent.caches.isEmpty {
                Text(model.t(.agentNoCaches))
                    .font(Typography.caption(10.5))
                    .foregroundColor(Palette.tertiary)
            } else {
                VStack(spacing: 0) {
                    ForEach(agent.caches) { cache in
                        cacheRow(cache)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Palette.background.opacity(0.55))
                )
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Palette.hairline, lineWidth: 0.6)
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
    }

    @ViewBuilder
    private func cacheRow(_ cache: AgentCacheStatus) -> some View {
        let target = cache.targetID.flatMap { id in
            model.targets.first { $0.id == id }
        }
        let busy = target.map { model.busyTargets.contains($0.id) } ?? false

        HStack(spacing: 8) {
            TierTag(tier: cache.tier, label: model.tierLabel(cache.tier))
            VStack(alignment: .leading, spacing: 1) {
                Text(cache.title)
                    .font(Typography.caption(10.5, weight: .medium))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
                Text(PathTools.contract(URL(fileURLWithPath: cache.path), home: model.paths.home))
                    .font(Typography.mono(9))
                    .foregroundColor(Palette.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(cache.path)
            }
            Spacer(minLength: 6)
            Text(ByteFormat.precise(cache.bytes))
                .font(Typography.number(10.5))
                .foregroundColor(Palette.ink)
                .lineLimit(1)
            if let target {
                if busy {
                    ProgressView().controlSize(.mini).frame(width: 46)
                } else {
                    Button {
                        onClean(target)
                    } label: {
                        Text(model.t(.agentCleanCaches))
                            .font(Typography.caption(9.5, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .fixedSize()
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Palette.hairline)
                .frame(height: 0.6)
                .padding(.leading, 10)
        }
    }

    private var detailPath: String {
        let contract: (String) -> String = { path in
            PathTools.contract(URL(fileURLWithPath: path), home: model.paths.home)
        }
        if let executable = agent.executablePath {
            return contract(executable)
        }
        if let app = agent.appPath {
            return app
        }
        if let install = agent.installPath {
            return contract(install)
        }
        if agent.cacheBytes > 0 {
            return model.t(.agentNoExecutable)
        }
        return model.t(.agentNotInstalled)
    }

    private var stateText: String {
        switch agent.state {
        case .running: return model.t(.agentRunning)
        case .installed: return model.t(.agentInstalled)
        case .cachesOnly: return model.t(.agentCachesOnly)
        case .notInstalled: return model.t(.agentNotInstalled)
        }
    }

    private var stateColor: Color {
        switch agent.state {
        case .running: return Palette.success
        case .installed: return Palette.accent
        case .cachesOnly: return Palette.warning
        case .notInstalled: return Palette.tertiary
        }
    }

    private func metric(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(title)
                .font(Typography.caption(8.5, weight: .medium))
                .foregroundColor(Palette.tertiary)
                .textCase(.uppercase)
            Text(value)
                .font(Typography.number(11))
                .foregroundColor(Palette.ink)
            Text(subtitle)
                .font(Typography.caption(8.5))
                .foregroundColor(Palette.tertiary)
        }
        .frame(minWidth: 62, alignment: .trailing)
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(Typography.caption(8.5, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.12)))
            .fixedSize()
    }
}
