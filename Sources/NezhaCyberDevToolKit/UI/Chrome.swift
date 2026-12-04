import SwiftUI

struct HeaderView: View {
    @ObservedObject var model: AppModel
    var expanded: Bool

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 9) {
                SealMark()

                VStack(alignment: .leading, spacing: 1) {
                    Text(model.t(.appName))
                        .font(NezhaFont.title(12.5, weight: .semibold))
                        .foregroundColor(NezhaTheme.ink)
                    Text(model.t(.tagline))
                        .font(NezhaFont.caption(9))
                        .foregroundColor(NezhaTheme.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                scanControl
                pinControl
                if !expanded {
                    IconButton(
                        systemName: "arrow.up.left.and.arrow.down.right",
                        help: model.t(.expand)
                    ) {
                        model.openExpanded()
                    }
                }
                IconButton(systemName: "gearshape", help: model.t(.settings)) {
                    model.openSettings()
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(ByteFormat.precise(model.totalReclaimable))
                    .font(NezhaFont.number(23))
                    .foregroundColor(NezhaTheme.ink)
                Text(model.t(.totalReclaimable))
                    .font(NezhaFont.caption(10))
                    .foregroundColor(NezhaTheme.secondary)
                Spacer()
                statusLabel
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 9)
        .background(alignment: .top) {
            LinearGradient(
                colors: [NezhaTheme.ember.opacity(0.10), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var scanControl: some View {
        if model.scanning {
            ProgressView()
                .controlSize(.small)
                .scaleEffect(0.75)
                .frame(width: 26, height: 26)
                .help(model.t(.scanning))
        } else {
            IconButton(systemName: "arrow.triangle.2.circlepath", help: model.t(.rescan)) {
                model.rescan()
            }
        }
    }

    @ViewBuilder
    private var pinControl: some View {
        IconButton(
            systemName: model.config.pinPopover ? "pin.fill" : "pin",
            help: model.t(model.config.pinPopover ? .unpin : .pin),
            active: model.config.pinPopover
        ) {
            model.updateConfig { $0.pinPopover.toggle() }
        }
    }

    @ViewBuilder
    private var statusLabel: some View {
        if model.scanning {
            HStack(spacing: 4) {
                ProgressView().controlSize(.mini)
                Text(model.t(.scanning))
                    .font(NezhaFont.caption(9))
                    .foregroundColor(NezhaTheme.secondary)
            }
        } else {
            Text(model.scanAgeText)
                .font(NezhaFont.caption(9))
                .foregroundColor(NezhaTheme.tertiary)
        }
    }
}

struct FilterStrip: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(FilterGroup.allCases) { group in
                    pill(for: group)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
    }

    private func pill(for group: FilterGroup) -> some View {
        let selected = model.filter == group
        let count = model.count(for: group)
        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                model.filter = group
            }
        } label: {
            HStack(spacing: 3) {
                Text(model.t(group.labelKey))
                if count > 0 && group != .all {
                    Text("\(count)")
                        .font(NezhaFont.caption(8, weight: .semibold))
                        .opacity(0.72)
                }
            }
            .font(NezhaFont.caption(10, weight: .medium))
            .foregroundColor(selected ? .white : NezhaTheme.secondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(
                    selected
                        ? AnyShapeStyle(LinearGradient(
                            colors: [NezhaTheme.ember, NezhaTheme.crimson],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        : AnyShapeStyle(NezhaTheme.surface)
                )
            )
            .overlay(
                Capsule().strokeBorder(
                    selected ? Color.clear : NezhaTheme.hairline,
                    lineWidth: 0.6
                )
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct SearchBar: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(NezhaTheme.tertiary)

            TextField(model.t(.searchPlaceholder), text: $model.searchText)
                .textFieldStyle(.plain)
                .font(NezhaFont.caption(10.5))
                .foregroundColor(NezhaTheme.ink)

            if !model.searchText.isEmpty {
                Button {
                    model.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(NezhaTheme.tertiary)
                }
                .buttonStyle(.plain)
                .help(model.t(.clear))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(NezhaTheme.field)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(NezhaTheme.hairline, lineWidth: 0.6)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }
}

struct FooterBar: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 8.5))
                .foregroundColor(NezhaTheme.jade)
            Text(model.t(.localOnly))
                .font(NezhaFont.caption(8.5))
                .foregroundColor(NezhaTheme.tertiary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(model.scanAgeText)
                .font(NezhaFont.caption(8.5))
                .foregroundColor(NezhaTheme.tertiary)
                .lineLimit(1)
            Button {
                model.openAuditLog()
            } label: {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(NezhaTheme.secondary)
            }
            .buttonStyle(.plain)
            .help(model.t(.auditLog))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(NezhaTheme.surface.opacity(0.35))
        .overlay(alignment: .top) { DividerLine() }
    }
}
