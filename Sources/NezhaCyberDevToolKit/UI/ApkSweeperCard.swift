import SwiftUI

struct ApkSweeperCard: View {
    @ObservedObject var model: AppModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            summary
            if model.apkConfirming {
                DividerLine()
                confirmation
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if model.apkListExpanded && !model.apks.isEmpty {
                DividerLine()
                fileList
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Palette.accent.opacity(0.05))
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
        .padding(.horizontal, 12)
        .animation(reduceMotion ? nil : Motion.spring, value: model.apkConfirming)
        .animation(reduceMotion ? nil : Motion.spring, value: model.apkListExpanded)
        .animation(reduceMotion ? nil : Motion.spring, value: model.sweeping)
    }

    private var summary: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 13, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundColor(Palette.accent)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Palette.accent.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(model.f(.apkTitle, model.apks.count, model.apkProjectCount))
                    .font(Typography.title(12, weight: .semibold))
                    .foregroundColor(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(model.f(.apkSubtitle, ByteFormat.precise(model.apkTotalBytes)))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.secondary)
                    .help(model.apkDetail)

                if model.sweeping {
                    HStack(spacing: 5) {
                        ProgressView().controlSize(.mini)
                        Text(model.t(.sweepingApks))
                            .font(Typography.caption(10))
                            .foregroundColor(Palette.secondary)
                    }
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    HStack(spacing: 7) {
                        SoftButton(
                            title: model.t(model.apkListExpanded ? .hideList : .viewList),
                            systemImage: model.apkListExpanded ? "chevron.up" : "list.bullet"
                        ) {
                            withAnimation(reduceMotion ? nil : Motion.spring) {
                                model.apkListExpanded.toggle()
                            }
                        }

                        SoftButton(
                            title: model.t(.sweepAll),
                            systemImage: "trash",
                            role: .primary
                        ) {
                            withAnimation(reduceMotion ? nil : Motion.spring) {
                                model.apkConfirming = true
                            }
                        }
                    }
                    .padding(.top, 3)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var confirmation: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(model.f(.sweepConfirmTitle, model.apks.count))
                .font(Typography.title(11.5, weight: .semibold))
                .foregroundColor(Palette.ink)
            Text(model.t(.sweepConfirmBody))
                .font(Typography.caption(10))
                .foregroundColor(Palette.secondary)
            HStack(spacing: 6) {
                Spacer()
                SoftButton(title: model.t(.cancel)) {
                    withAnimation(reduceMotion ? nil : Motion.spring) {
                        model.apkConfirming = false
                    }
                }
                SoftButton(title: model.t(.confirmSweep), role: .primary) {
                    model.sweepAllApks()
                }
            }
        }
        .padding(12)
    }

    private var fileList: some View {
        VStack(spacing: 0) {
            ForEach(Array(model.apks.enumerated()), id: \.element.id) { index, apk in
                apkRow(apk)
                if index < model.apks.count - 1 {
                    DividerLine()
                        .padding(.leading, 30)
                }
            }
        }
        .padding(.vertical, 3)
    }

    private func apkRow(_ apk: ApkFile) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "shippingbox")
                .font(.system(size: 10))
                .foregroundColor(Palette.tertiary)

            VStack(alignment: .leading, spacing: 1) {
                Text(apk.project)
                    .font(Typography.caption(10, weight: .medium))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
                Text(PathTools.abbreviated(apk.path, components: 3))
                    .font(Typography.mono(8.5))
                    .foregroundColor(Palette.tertiary)
                    .lineLimit(1)
                    .help(apk.path)
            }

            Spacer(minLength: 4)

            Text(ByteFormat.precise(apk.bytes))
                .font(Typography.number(10))
                .foregroundColor(Palette.ink)
                .help(ByteFormat.exact(apk.bytes))

            Button {
                model.deleteApk(apk)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(Palette.tertiary)
                    .frame(width: 20, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(model.sweeping)
            .help(model.t(.deleteApks))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
    }
}
