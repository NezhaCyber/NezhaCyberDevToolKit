import SwiftUI

struct PopoverRootView: View {
    @ObservedObject var model: AppModel
    var expanded = false

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                HeaderView(model: model, expanded: expanded)
                DividerLine()
                FilterStrip(model: model)
                SearchBar(model: model)

                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        if expanded {
                            metricRow
                        }
                        if !model.apks.isEmpty {
                            ApkSweeperCard(model: model)
                        }
                        contentState
                    }
                    .padding(.vertical, 10)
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
        .background(PopoverBackdrop())
        .animation(.easeInOut(duration: 0.2), value: model.toast?.id)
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
                tint: NezhaTheme.ember
            )
            metric(
                title: model.t(.itemsLabel),
                value: "\(model.targets.count)",
                tint: NezhaTheme.gold
            )
            metric(
                title: model.t(.apksLabel),
                value: "\(model.apks.count)",
                tint: NezhaTheme.crimson
            )
        }
        .padding(.horizontal, 12)
    }

    private func metric(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(NezhaFont.number(16))
                .foregroundColor(NezhaTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(NezhaFont.caption(8.5))
                .foregroundColor(NezhaTheme.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(NezhaTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(tint.opacity(0.22), lineWidth: 0.6)
        )
    }

    private var scanningState: some View {
        VStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(model.t(.scanning))
                .font(NezhaFont.caption(10))
                .foregroundColor(NezhaTheme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            SealMark()
                .scaleEffect(1.5)
                .opacity(0.9)
                .padding(.bottom, 6)
            Text(model.t(.noTargetsTitle))
                .font(NezhaFont.title(13, weight: .semibold))
                .foregroundColor(NezhaTheme.ink)
            Text(model.t(.noTargetsBody))
                .font(NezhaFont.caption(9.5))
                .foregroundColor(NezhaTheme.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            CapsuleButton(title: model.t(.scanNow), systemImage: "arrow.clockwise", tint: NezhaTheme.ember) {
                model.rescan()
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .padding(.horizontal, 20)
    }

    private var noMatchesState: some View {
        VStack(spacing: 5) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 20, weight: .light))
                .foregroundColor(NezhaTheme.tertiary)
            Text(model.t(.noMatchesTitle))
                .font(NezhaFont.title(12, weight: .semibold))
                .foregroundColor(NezhaTheme.ink)
            Text(model.t(.noMatchesBody))
                .font(NezhaFont.caption(9.5))
                .foregroundColor(NezhaTheme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

struct ToastView: View {
    let toast: ToastMessage

    private var color: Color {
        switch toast.kind {
        case .success: return NezhaTheme.jade
        case .warning: return NezhaTheme.gold
        case .failure: return NezhaTheme.crimson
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
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(color)
            Text(toast.text)
                .font(NezhaFont.caption(10, weight: .medium))
                .foregroundColor(NezhaTheme.ink)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(.regularMaterial))
        .overlay(Capsule().strokeBorder(color.opacity(0.45), lineWidth: 0.6))
        .shadow(color: Color.black.opacity(0.16), radius: 9, x: 0, y: 3)
    }
}
