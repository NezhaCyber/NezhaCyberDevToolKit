import SwiftUI

struct HeaderView: View {
    @ObservedObject var model: AppModel
    var expanded: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                AnimatedBytesText(
                    bytes: Double(model.totalReclaimable),
                    font: Typography.number(24),
                    color: Palette.ink
                )
                .animation(reduceMotion ? nil : Motion.numeric, value: model.totalReclaimable)
                .help(model.totalDetail)

                Text(model.t(.totalReclaimable))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.secondary)
                    .help(model.totalDetail)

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
                    IconButton(systemName: "thermometer", help: model.t(.hardware)) {
                        model.openHardware()
                    }
                    IconButton(systemName: "sparkles", help: model.t(.aiTools)) {
                        model.openAgents()
                    }
                    IconButton(systemName: "gearshape", help: model.t(.settings)) {
                        model.openSettings()
                    }
                }
            }

            HStack(spacing: 5) {
                statusLabel
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 9)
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
            HStack(spacing: 5) {
                ProgressView(
                    value: Double(model.scanProgress.completed),
                    total: Double(max(model.scanProgress.total, 1))
                )
                .progressViewStyle(.linear)
                .frame(width: 56)
                .animation(reduceMotion ? nil : Motion.quick, value: model.scanProgress.completed)

                Text("\(model.t(.scanning)) \(model.scanProgress.completed)/\(model.scanProgress.total)")
                    .font(Typography.caption(9.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundColor(Palette.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                if model.scanProgress.itemsFound > 0 {
                    Text("· \(model.scanProgress.itemsFound) \(model.t(.itemsLabel))")
                        .font(Typography.caption(9))
                        .monospacedDigit()
                        .foregroundColor(Palette.tertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .help(model.scanProgressDetail)
        } else {
            Text(model.scanAgeText)
                .font(Typography.caption(10))
                .foregroundColor(Palette.secondary)
                .lineLimit(1)
        }
    }
}

struct FilterStrip: View {
    @ObservedObject var model: AppModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                    .init(color: .black, location: 0.96),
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
            withAnimation(reduceMotion ? nil : Motion.spring) {
                model.filter = group
            }
        } label: {
            Text(model.t(group.labelKey))
                .font(Typography.caption(10, weight: .medium))
                .foregroundColor(selected ? .white : Palette.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(
                        selected ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Color.primary.opacity(0.05))
                    )
                )
                .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.98))
    }
}

struct SearchBar: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(Palette.tertiary)

            TextField(model.t(.searchPlaceholder), text: $model.searchText)
                .textFieldStyle(.plain)
                .font(Typography.caption(11))
                .foregroundColor(Palette.ink)

            if !model.searchText.isEmpty {
                Button {
                    model.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(Palette.tertiary)
                }
                .buttonStyle(.plain)
                .help(model.t(.clear))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.field)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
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
                .foregroundColor(Palette.secondary)
            Text(model.t(.localOnlyShort))
                .font(Typography.caption(9))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
            Image(systemName: "info.circle")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(Palette.tertiary)
                .help(model.t(.allocationNote))
            Spacer(minLength: 6)
            Button {
                model.openAuditLog()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "doc.text")
                    Text(model.t(.auditShort))
                }
                .font(Typography.caption(9, weight: .medium))
                .foregroundColor(Palette.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .help(model.t(.auditLog))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.025))
        .overlay(alignment: .top) { DividerLine() }
    }
}
