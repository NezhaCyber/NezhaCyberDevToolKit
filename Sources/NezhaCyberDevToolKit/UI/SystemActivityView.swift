import SwiftUI

struct SystemActivityView: View {
    @ObservedObject var model: AppModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let snapshot = model.systemSnapshot {
                    summary(snapshot)
                    HStack(alignment: .top, spacing: 12) {
                        SettingsCard(title: model.t(.topCPU), subtitle: nil) {
                            processList(snapshot.topCPU)
                        }
                        SettingsCard(title: model.t(.topMemory), subtitle: nil) {
                            processList(snapshot.topMemory)
                        }
                    }
                    SettingsCard(title: model.t(.browsers), subtitle: nil) {
                        browserList(snapshot.browsers)
                    }
                    Text(model.t(.activityHint))
                        .font(Typography.caption(9.5))
                        .foregroundColor(Palette.tertiary)
                } else {
                    HStack(spacing: 7) {
                        ProgressView().controlSize(.small)
                        Text(model.t(.collectingMetrics))
                            .font(Typography.caption(11))
                            .foregroundColor(Palette.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 160)
                }
            }
            .padding(24)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(PopoverBackdrop())
        .frame(minWidth: 680, minHeight: 600)
        .animation(reduceMotion ? nil : Motion.spring, value: model.systemSnapshot?.sampledAt)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(model.t(.systemActivity))
                .font(Typography.title(22, weight: .semibold))
                .foregroundColor(Palette.ink)
            Spacer()
            Text(model.systemUpdatedText)
                .font(Typography.caption(10))
                .foregroundColor(Palette.tertiary)
            Menu {
                Picker("", selection: model.binding(\.monitorInterval)) {
                    ForEach(MonitorInterval.allCases) { interval in
                        Text(model.t(interval.labelKey)).tag(interval)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                    Text(model.t(model.config.monitorInterval.labelKey))
                }
                .font(Typography.caption(10))
                .foregroundColor(Palette.secondary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(model.t(.monitorInterval))
        }
    }

    private func summary(_ snapshot: SystemSnapshot) -> some View {
        HStack(alignment: .top, spacing: 8) {
            UsageTile(
                title: model.t(.cpu),
                percent: snapshot.cpuPercent / 100,
                percentText: "\(Int(snapshot.cpuPercent.rounded()))%",
                caption: model.f(.cpuCores, snapshot.cpuCores),
                history: model.systemHistory.map(\.cpu),
                color: Palette.accent,
                detail: model.f(.usedOfTotal, "\(Int(snapshot.cpuPercent.rounded()))%", "100%")
            )
            UsageTile(
                title: model.t(.memory),
                percent: snapshot.memory.fraction,
                percentText: "\(Int((snapshot.memory.fraction * 100).rounded()))%",
                caption: model.f(
                    .usedOfTotal,
                    ByteFormat.compact(snapshot.memory.used),
                    ByteFormat.compact(snapshot.memory.total)
                ),
                history: model.systemHistory.map(\.memory),
                color: Color(nsColor: .systemBlue),
                detail: model.f(
                    .usedOfTotal,
                    ByteFormat.exact(snapshot.memory.used),
                    ByteFormat.exact(snapshot.memory.total)
                )
            )
            UsageTile(
                title: model.t(.storage),
                percent: snapshot.storage.fraction,
                percentText: "\(Int((snapshot.storage.fraction * 100).rounded()))%",
                caption: model.f(
                    .usedOfTotal,
                    ByteFormat.compact(snapshot.storage.used),
                    ByteFormat.compact(snapshot.storage.total)
                ),
                history: model.systemHistory.map(\.storage),
                color: Color(nsColor: .systemTeal),
                detail: model.f(
                    .usedOfTotal,
                    ByteFormat.exact(snapshot.storage.used),
                    ByteFormat.exact(snapshot.storage.total)
                )
            )
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
    }

    private func processList(_ processes: [ProcessSample]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if processes.isEmpty {
                Text(model.t(.noActivity))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.tertiary)
                    .padding(.vertical, 6)
            } else {
                ForEach(processes) { process in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(process.name)
                                .font(Typography.caption(11, weight: .medium))
                                .foregroundColor(Palette.ink)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Text("PID \(process.pid)")
                                .font(Typography.mono(8.5))
                                .foregroundColor(Palette.tertiary)
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(String(format: "%.1f%% CPU", process.cpuPercent))
                                .font(Typography.caption(9.5))
                                .foregroundColor(process.cpuPercent > 50 ? Palette.warning : Palette.secondary)
                            Text(ByteFormat.compact(process.memoryBytes))
                                .font(Typography.caption(9))
                                .foregroundColor(Palette.tertiary)
                        }
                        .help(ByteFormat.exact(process.memoryBytes))
                    }
                    .padding(.vertical, 5)
                    if process.id != processes.last?.id {
                        DividerLine()
                    }
                }
            }
        }
    }

    private func browserList(_ browsers: [BrowserUsage]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if browsers.isEmpty {
                Text(model.t(.noBrowsers))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.tertiary)
                    .padding(.vertical, 6)
            } else {
                ForEach(browsers) { browser in
                    HStack(spacing: 8) {
                        Image(systemName: "globe")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(browser.running ? Palette.secondary : Palette.tertiary)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(browser.name)
                                .font(Typography.caption(11, weight: .medium))
                                .foregroundColor(Palette.ink)
                            Text(
                                browser.running
                                    ? model.f(.processCount, browser.processCount)
                                    : model.t(.notRunning)
                            )
                            .font(Typography.mono(8.5))
                            .foregroundColor(Palette.tertiary)
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(
                                browser.running
                                    ? String(format: "%.1f%% CPU", browser.cpuPercent)
                                    : "—"
                            )
                            .font(Typography.caption(9.5))
                            .foregroundColor(browser.running ? Palette.secondary : Palette.tertiary)
                            Text(browser.running ? ByteFormat.compact(browser.memoryBytes) : "—")
                                .font(Typography.caption(9))
                                .foregroundColor(Palette.tertiary)
                        }
                        .help(browser.running ? ByteFormat.exact(browser.memoryBytes) : "")
                    }
                    .padding(.vertical, 6)
                    .opacity(browser.running ? 1 : 0.55)
                    if browser.id != browsers.last?.id {
                        DividerLine()
                    }
                }
            }
        }
    }
}
