import SwiftUI

struct PopoverRootView: View {
    @ObservedObject var model: AppModel
    var expanded = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                HeaderView(model: model, expanded: expanded)
                DividerLine()
                SystemOverviewView(model: model)
                    .padding(.vertical, 8)
                DividerLine()
                FilterStrip(model: model)
                SearchBar(model: model)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if expanded {
                                metricRow
                            }
                            if !model.apks.isEmpty {
                                ApkSweeperCard(model: model)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                            contentState
                        }
                        .padding(.vertical, 10)
                        .id("top")
                        .animation(reduceMotion ? nil : Motion.spring, value: model.filteredTargets.map(\.id))
                        .animation(reduceMotion ? nil : Motion.spring, value: model.apks.map(\.id))
                    }
                    .onAppear { scrollToTop(proxy) }
                    .onReceive(model.$lastScanAt.dropFirst()) { _ in scrollToTop(proxy) }
                    .onReceive(model.$filter.dropFirst()) { _ in scrollToTop(proxy) }
                    .onReceive(model.$searchText.dropFirst()) { _ in scrollToTop(proxy) }
                }

                FooterBar(model: model)
            }

            if let toast = model.toast {
                ToastView(toast: toast)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: expanded ? nil : 440, height: expanded ? nil : 620)
        .frame(maxWidth: expanded ? .infinity : nil, maxHeight: expanded ? .infinity : nil)
        .background(
            expanded
                ? Color(nsColor: .windowBackgroundColor)
                : Color(nsColor: .windowBackgroundColor).opacity(0.58)
        )
        .animation(reduceMotion ? nil : Motion.spring, value: model.toast?.id)
    }

    private func scrollToTop(_ proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : Motion.quick) {
            proxy.scrollTo("top", anchor: .top)
        }
    }

    @ViewBuilder
    private var contentState: some View {
        if model.scanning && model.targets.isEmpty {
            scanningState
        } else if model.targets.isEmpty {
            emptyState
        } else if model.filteredTargets.isEmpty {
            noMatchesState
        } else {
            ForEach(model.sections) { section in
                TargetsSectionView(model: model, section: section)
            }
        }
    }

    private var metricRow: some View {
        HStack(spacing: 8) {
            metric(
                title: model.t(.totalReclaimable),
                value: ByteFormat.precise(model.totalReclaimable),
                animatedBytes: model.totalReclaimable
            )
            metric(
                title: model.t(.itemsLabel),
                value: "\(model.targets.count)",
                animatedBytes: nil
            )
            metric(
                title: model.t(.apksLabel),
                value: "\(model.apks.count)",
                animatedBytes: nil
            )
        }
        .padding(.horizontal, 12)
    }

    private func metric(title: String, value: String, animatedBytes: Int64?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let animatedBytes {
                AnimatedBytesText(
                    bytes: Double(animatedBytes),
                    font: Typography.number(17),
                    color: Palette.ink
                )
                .animation(reduceMotion ? nil : Motion.numeric, value: animatedBytes)
            } else {
                Text(value)
                    .font(Typography.number(17))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
            }
            Text(title)
                .font(Typography.caption(9.5))
                .foregroundColor(Palette.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
    }

    private var scanningState: some View {
        VStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(model.t(.scanning))
                .font(Typography.caption(10.5))
                .foregroundColor(Palette.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "internaldrive")
                .font(.system(size: 28, weight: .light))
                .foregroundColor(Palette.tertiary)
                .padding(.bottom, 2)
            Text(model.t(.noTargetsTitle))
                .font(Typography.title(13, weight: .semibold))
                .foregroundColor(Palette.ink)
            Text(model.t(.noTargetsBody))
                .font(Typography.caption(10.5))
                .foregroundColor(Palette.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            SoftButton(title: model.t(.scanNow), systemImage: "arrow.clockwise", role: .primary) {
                model.rescan()
            }
            .padding(.top, 3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
    }

    private var noMatchesState: some View {
        VStack(spacing: 5) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 20, weight: .light))
                .foregroundColor(Palette.tertiary)
            Text(model.t(.noMatchesTitle))
                .font(Typography.title(12, weight: .semibold))
                .foregroundColor(Palette.ink)
            Text(model.t(.noMatchesBody))
                .font(Typography.caption(10))
                .foregroundColor(Palette.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

struct ToastView: View {
    let toast: ToastMessage

    private var color: Color {
        switch toast.kind {
        case .success: return Palette.success
        case .warning: return Palette.warning
        case .failure: return Palette.danger
        }
    }

    private var icon: String {
        switch toast.kind {
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .failure: return "xmark.octagon.fill"
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(color)
            Text(toast.text)
                .font(Typography.caption(10.5, weight: .medium))
                .foregroundColor(Palette.ink)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(.regularMaterial))
        .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 0.6))
        .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3)
    }
}
