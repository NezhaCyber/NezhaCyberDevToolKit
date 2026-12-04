import SwiftUI

struct HeaderView: View {
    @ObservedObject var model: AppModel
    var expanded: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 9) {
                SealMark(size: 30)

                VStack(alignment: .leading, spacing: 1) {
                    Text(model.t(.appName))
                        .font(NezhaFont.title(12.5, weight: .semibold))
                        .foregroundColor(NezhaTheme.ink)
                    Text(model.t(.tagline))
                        .font(NezhaFont.caption(9.5))
                        .foregroundColor(NezhaTheme.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                HStack(spacing: 2) {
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
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(ByteFormat.precise(model.totalReclaimable))
                    .font(NezhaFont.number(24))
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
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private var scanControl: some View {
        if model.scanning {
            ProgressView()
                .controlSize(.small)
                .scaleEffect(0.7)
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
                    .font(NezhaFont.caption(9.5))
                    .foregroundColor(NezhaTheme.secondary)
            }
        } else {
            Text(model.scanAgeText)
                .font(NezhaFont.caption(9.5))
                .foregroundColor(NezhaTheme.tertiary)
                .lineLimit(1)
        }
    }
}

struct FilterStrip: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                ForEach(FilterGroup.allCases) { group in
                    pill(for: group)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.025),
                    .init(color: .black, location: 0.88),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
    }

    private func pill(for group: FilterGroup) -> some View {
        let selected = model.filter == group
        return Button {
            withAnimation(.easeOut(duration: 0.14)) {
                model.filter = group
            }
        } label: {
            Text(model.t(group.labelKey))
                .font(NezhaFont.caption(10, weight: .medium))
                .foregroundColor(selected ? .white : NezhaTheme.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
            .background(
                Capsule().fill(
                    selected ? AnyShapeStyle(NezhaTheme.ember) : AnyShapeStyle(NezhaTheme.surface)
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
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(NezhaTheme.tertiary)

            TextField(model.t(.searchPlaceholder), text: $model.searchText)
                .textFieldStyle(.plain)
                .font(NezhaFont.caption(11))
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
                .fill(NezhaTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(NezhaTheme.hairline, lineWidth: 0.6)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

struct FooterBar: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "lock.shield")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(NezhaTheme.secondary)
            Text(model.t(.localOnlyShort))
                .font(NezhaFont.caption(9))
                .foregroundColor(NezhaTheme.tertiary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Button {
                model.openAuditLog()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "doc.text")
                    Text(model.t(.auditShort))
                }
                .font(NezhaFont.caption(9, weight: .medium))
                .foregroundColor(NezhaTheme.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(model.t(.auditLog))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(NezhaTheme.surface.opacity(0.3))
        .overlay(alignment: .top) { DividerLine() }
    }
}
