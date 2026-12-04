import SwiftUI

struct ApkSweeperCard: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            summary
            if model.apkConfirming {
                DividerLine()
                confirmation
            }
            if model.apkListExpanded && !model.apks.isEmpty {
                DividerLine()
                fileList
            }
        }
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(NezhaTheme.ember.opacity(0.22), lineWidth: 0.6)
        )
        .padding(.horizontal, 12)
    }

    private var summary: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [NezhaTheme.ember, NezhaTheme.crimson],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "flame.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(model.f(.apkTitle, model.apks.count, model.apkProjectCount))
                    .font(NezhaFont.title(12, weight: .semibold))
                    .foregroundColor(NezhaTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(model.f(.apkSubtitle, ByteFormat.precise(model.apkTotalBytes)))
                    .font(NezhaFont.caption(10))
                    .foregroundColor(NezhaTheme.secondary)

                HStack(spacing: 6) {
                    SoftButton(
                        title: model.t(model.apkListExpanded ? .hideList : .viewList),
                        systemImage: model.apkListExpanded ? "chevron.up" : "list.bullet"
                    ) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            model.apkListExpanded.toggle()
                        }
                    }

                    SoftButton(
                        title: model.t(.sweepAll),
                        systemImage: "trash",
                        role: .primary
                    ) {
                        model.apkConfirming = true
                    }
                    .disabled(model.sweeping)
                }
                .padding(.top, 3)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var confirmation: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(model.f(.sweepConfirmTitle, model.apks.count))
                .font(NezhaFont.title(11.5, weight: .semibold))
                .foregroundColor(NezhaTheme.ink)
            Text(model.t(.sweepConfirmBody))
                .font(NezhaFont.caption(10))
                .foregroundColor(NezhaTheme.secondary)
            HStack(spacing: 6) {
                Spacer()
                SoftButton(title: model.t(.cancel)) {
                    model.apkConfirming = false
                }
                SoftButton(title: model.t(.confirmSweep), role: .primary, tint: NezhaTheme.crimson) {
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
                .foregroundColor(NezhaTheme.tertiary)

            VStack(alignment: .leading, spacing: 1) {
                Text(apk.project)
                    .font(NezhaFont.caption(10, weight: .medium))
                    .foregroundColor(NezhaTheme.ink)
                    .lineLimit(1)
                Text(PathTools.abbreviated(apk.path, components: 3))
                    .font(NezhaFont.mono(8.5))
                    .foregroundColor(NezhaTheme.tertiary)
                    .lineLimit(1)
                    .help(apk.path)
            }

            Spacer(minLength: 4)

            Text(ByteFormat.precise(apk.bytes))
                .font(NezhaFont.number(10))
                .foregroundColor(NezhaTheme.ink)

            Button {
                model.deleteApk(apk)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(NezhaTheme.tertiary)
                    .frame(width: 20, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(model.sweeping)
            .help(model.t(.deleteApks))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(NezhaTheme.surface)
            .overlay(
                LinearGradient(
                    colors: [NezhaTheme.ember.opacity(0.09), NezhaTheme.gold.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            )
    }
}
