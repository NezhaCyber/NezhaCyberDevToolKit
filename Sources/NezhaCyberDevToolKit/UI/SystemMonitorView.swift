import SwiftUI

struct SystemOverviewView: View {
    @ObservedObject var model: AppModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            if let snapshot = model.systemSnapshot {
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
                browserRow(snapshot)
                topProcessRow(snapshot)
            } else {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    Text(model.t(.collectingMetrics))
                        .font(Typography.caption(9.5))
                        .foregroundColor(Palette.tertiary)
                }
                .frame(height: 62)
            }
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
        .padding(.horizontal, 12)
        .animation(reduceMotion ? nil : Motion.spring, value: model.systemSnapshot?.sampledAt)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text(model.t(.systemTitle))
                .font(Typography.caption(10, weight: .semibold))
                .foregroundColor(Palette.secondary)
            Spacer(minLength: 4)
            Text(model.systemUpdatedText)
                .font(Typography.caption(8.5))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)

            Menu {
                Picker("", selection: model.binding(\.monitorInterval)) {
                    ForEach(MonitorInterval.allCases) { interval in
                        Text(model.t(interval.labelKey)).tag(interval)
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "timer")
                    Text(model.t(model.config.monitorInterval.labelKey))
                }
                .font(Typography.caption(9))
                .foregroundColor(Palette.secondary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(model.t(.monitorInterval))

            Button {
                model.openActivity()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up.right.square")
                    Text(model.t(.systemDetails))
                }
                .font(Typography.caption(9, weight: .medium))
                .foregroundColor(Palette.accent)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .help(model.t(.openActivity))
        }
    }

    private func browserRow(_ snapshot: SystemSnapshot) -> some View {
        Group {
            let running = snapshot.browsers.filter(\.running)
            if running.isEmpty {
                Text(model.t(.noBrowsers))
                    .font(Typography.caption(8.5))
                    .foregroundColor(Palette.tertiary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(running.prefix(6)) { browser in
                            BrowserChip(model: model, browser: browser)
                        }
                        if running.count > 6 {
                            Text("+\(running.count - 6)")
                                .font(Typography.caption(8.5, weight: .medium))
                                .foregroundColor(Palette.tertiary)
                        }
                    }
                }
                .frame(height: 20)
            }
        }
    }

    private func topProcessRow(_ snapshot: SystemSnapshot) -> some View {
        Group {
            if let top = snapshot.topCPU.first {
                let cpu = String(format: "%.1f%%", top.cpuPercent)
                Text(model.f(
                    .topConsumer,
                    top.name,
                    cpu,
                    ByteFormat.compact(top.memoryBytes)
                ))
                .font(Typography.caption(8.5))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
                .truncationMode(.tail)
                .help("\(top.name) · PID \(top.pid) · \(cpu) CPU · \(ByteFormat.exact(top.memoryBytes))")
            } else {
                Text(model.t(.noActivity))
                    .font(Typography.caption(8.5))
                    .foregroundColor(Palette.tertiary)
            }
        }
    }
}

struct UsageTile: View {
    let title: String
    let percent: Double
    let percentText: String
    let caption: String
    let history: [Double]
    let color: Color
    let detail: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(title)
                    .font(Typography.caption(9))
                    .foregroundColor(Palette.secondary)
                Spacer(minLength: 0)
                Text(percentText)
                    .font(Typography.number(10.5, weight: .semibold))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
            }

            ProgressView(value: min(1, max(0, percent)))
                .progressViewStyle(.linear)
                .tint(color)
                .frame(height: 4)
                .animation(reduceMotion ? nil : Motion.spring, value: percent)

            Sparkline(values: history, color: color)
                .frame(height: 14)

            Text(caption)
                .font(Typography.caption(8))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .help(detail)
    }
}

struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            let points = normalizedPoints(in: geometry.size)
            ZStack(alignment: .bottom) {
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(color.opacity(0.7), style: StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round))

                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: CGPoint(x: first.x, y: geometry.size.height))
                    path.addLine(to: first)
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                    path.addLine(to: CGPoint(x: points.last?.x ?? 0, y: geometry.size.height))
                    path.closeSubpath()
                }
                .fill(color.opacity(0.08))
            }
            .clipShape(Rectangle())
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        guard !values.isEmpty, size.width > 0, size.height > 0 else { return [] }
        let step = values.count > 1 ? size.width / CGFloat(values.count - 1) : 0
        let topInset: CGFloat = 1
        let usableHeight = max(1, size.height - topInset)
        return values.enumerated().map { index, value in
            let clamped = min(1, max(0, value))
            return CGPoint(
                x: CGFloat(index) * step,
                y: topInset + usableHeight * (1 - clamped)
            )
        }
    }
}

struct BrowserChip: View {
    @ObservedObject var model: AppModel
    let browser: BrowserUsage

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "globe")
                .font(.system(size: 8))
            Text(browser.name)
                .font(Typography.caption(8.5, weight: .medium))
                .lineLimit(1)
            Text(ByteFormat.compact(browser.memoryBytes))
                .font(Typography.caption(8))
                .foregroundColor(Palette.tertiary)
        }
        .foregroundColor(Palette.secondary)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Capsule().fill(Color.primary.opacity(0.055)))
        .help(
            model.f(
                .processCount,
                browser.processCount
            ) + " · \(String(format: "%.1f%%", browser.cpuPercent)) CPU · \(ByteFormat.exact(browser.memoryBytes))"
        )
    }
}
