import SwiftUI

struct ApkSweeperCard: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            summary
            if model.apkConfirming {
                confirmation
            }
            if model.apkListExpanded && !model.apks.isEmpty {
                fileList
            }
        }
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6)
        )
        .padding(.horizontal, 12)
    }

    private var summary: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle().fill(Color.white.opacity(0.16))
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(model.f(.apkTitle, model.apks.count, model.apkProjectCount))
                    .font(NezhaFont.title(12, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                Text(model.f(.apkSubtitle, ByteFormat.precise(model.apkTotalBytes)))
                    .font(NezhaFont.caption(9.5))
                    .foregroundColor(.white.opacity(0.78))

                HStack(spacing: 6) {
                    cardButton(
                        title: model.t(model.apkListExpanded ? .hideList : .viewList),
                        systemImage: model.apkListExpanded ? "chevron.up" : "list.bullet"
                    ) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            model.apkListExpanded.toggle()
                        }
                    }
                    cardButton(
                        title: model.t(.sweepAll),
                        systemImage: "trash",
                        filled: true
                    ) {
                        model.apkConfirming = true
                    }
                    .disabled(model.sweeping)
                }
                .padding(.top, 4)
            }
        }
        .padding(11)
    }

    private var confirmation: some View {
        VStack(alignment: .leading, spacing: 6) {
            Rectangle().fill(Color.white.opacity(0.16)).frame(height: 0.6)
            Text(model.f(.sweepConfirmTitle, model.apks.count))
                .font(NezhaFont.title(10.5, weight: .semibold))
                .foregroundColor(.white)
            HStack(spacing: 6) {
                Text(model.t(.sweepConfirmBody))
                    .font(NezhaFont.caption(9))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(2)
                Spacer(minLength: 4)
                cardButton(title: model.t(.cancel), filled: false) {
                    model.apkConfirming = false
                }
                cardButton(title: model.t(.confirmSweep), filled: true) {
                    model.sweepAllApks()
                }
            }
        }
        .padding(.horizontal, 11)
        .padding(.bottom, 10)
    }

    private var fileList: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.white.opacity(0.16)).frame(height: 0.6)
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(model.apks) { apk in
                        apkRow(apk)
                    }
                }
            }
            .frame(maxHeight: 172)
        }
        .background(Color.black.opacity(0.14))
    }

    private func apkRow(_ apk: ApkFile) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.72))

            VStack(alignment: .leading, spacing: 1) {
                Text(apk.project)
                    .font(NezhaFont.caption(9, weight: .semibold))
                    .foregroundColor(.white.opacity(0.92))
                    .lineLimit(1)
                Text(PathTools.abbreviated(apk.path, components: 3))
                    .font(NezhaFont.mono(8))
                    .foregroundColor(.white.opacity(0.62))
                    .lineLimit(1)
                    .help(apk.path)
            }

            Spacer(minLength: 4)

            Text(ByteFormat.precise(apk.bytes))
                .font(NezhaFont.number(9))
                .foregroundColor(.white.opacity(0.9))

            Button {
                model.deleteApk(apk)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(model.sweeping)
            .help(model.t(.deleteApks))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
    }

    private var background: some View {
        ZStack(alignment: .trailing) {
            LinearGradient(
                colors: [NezhaTheme.ember, NezhaTheme.crimson],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "flame.fill")
                .font(.system(size: 128, weight: .black))
                .foregroundColor(.white.opacity(0.06))
                .offset(x: 26, y: 4)
                .allowsHitTesting(false)
        }
    }

    private func cardButton(
        title: String,
        systemImage: String? = nil,
        filled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 8, weight: .semibold))
                }
                Text(title)
                    .font(NezhaFont.caption(9, weight: .semibold))
            }
            .foregroundColor(filled ? NezhaTheme.crimson : .white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(filled ? Color.white : Color.white.opacity(0.14))
            )
            .overlay(
                Capsule().strokeBorder(Color.white.opacity(filled ? 0 : 0.26), lineWidth: 0.6)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
