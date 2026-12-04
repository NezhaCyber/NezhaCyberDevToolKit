import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 16) {
                header
                workspaceCard
                exclusionsCard
                behaviorCard
                languageCard
                monitorCard
                auditCard
                aboutCard
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(PopoverBackdrop())
        .frame(minWidth: 620, minHeight: 640)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(model.t(.settingsTitle))
                .font(Typography.title(22, weight: .semibold))
                .foregroundColor(Palette.ink)
            Spacer()
            Text("v\(AppVersion.current)")
                .font(Typography.mono(10))
                .foregroundColor(Palette.tertiary)
        }
        .padding(.bottom, 2)
    }

    private var workspaceCard: some View {
        SettingsCard(title: model.t(.workspaceRoots), subtitle: model.t(.workspaceRootsHint)) {
            VStack(alignment: .leading, spacing: 0) {
                if model.config.workspaceRoots.isEmpty {
                    Text(model.t(.noWorkspaceRoots))
                        .font(Typography.caption(11))
                        .foregroundColor(Palette.tertiary)
                        .padding(.vertical, 6)
                } else {
                    ForEach(model.config.workspaceRoots, id: \.self) { path in
                        pathRow(path) {
                            model.removeWorkspaceRoot(path)
                        }
                    }
                }
            }

            HStack {
                Button {
                    chooseFolder { model.addWorkspaceRoot($0) }
                } label: {
                    Label(model.t(.addFolder), systemImage: "folder.badge.plus")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Spacer()
            }
        }
    }

    private var exclusionsCard: some View {
        SettingsCard(title: model.t(.exclusions), subtitle: model.t(.exclusionsHint)) {
            VStack(alignment: .leading, spacing: 0) {
                if model.config.exclusions.isEmpty {
                    Text(model.t(.noExclusions))
                        .font(Typography.caption(11))
                        .foregroundColor(Palette.tertiary)
                        .padding(.vertical, 6)
                } else {
                    ForEach(model.config.exclusions, id: \.self) { path in
                        pathRow(path) {
                            model.removeExclusion(path)
                        }
                    }
                }
            }

            HStack {
                Button {
                    chooseFolder { model.addExclusion($0) }
                } label: {
                    Label(model.t(.addExclusion), systemImage: "folder.badge.minus")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Spacer()
            }
        }
    }

    private var behaviorCard: some View {
        SettingsCard(title: model.t(.deletionMode), subtitle: nil) {
            Picker("", selection: model.binding(\.deletionMethod)) {
                ForEach(CleanMethod.allCases, id: \.rawValue) { method in
                    Text(model.t(method.labelKey)).tag(method)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text(model.t(model.config.deletionMethod == .trash ? .trashHint : .permanentHint))
                .font(Typography.caption(10.5))
                .foregroundColor(Palette.secondary)

            DividerLine().padding(.vertical, 3)

            toggleRow(
                title: model.t(.autoCleanSafe),
                subtitle: model.t(.autoCleanSafeHint),
                isOn: model.binding(\.autoCleanSafeCaches)
            )
            toggleRow(
                title: model.t(.strictGuard),
                subtitle: model.t(.strictGuardHint),
                isOn: model.binding(\.strictProcessGuard)
            )
            toggleRow(
                title: model.t(.rescanOnOpen),
                subtitle: model.t(.rescanOnOpenHint),
                isOn: model.binding(\.rescanOnOpen)
            )
            DividerLine().padding(.vertical, 3)
            HStack(spacing: 12) {
                Text(model.t(.showSizeInMenuBar))
                    .font(Typography.caption(11.5))
                    .foregroundColor(Palette.ink)
                Spacer()
                Toggle("", isOn: model.binding(\.showSizeInMenuBar))
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

    private var languageCard: some View {
        SettingsCard(title: model.t(.language), subtitle: model.t(.appearanceHint)) {
            Picker("", selection: model.binding(\.language)) {
                ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                    Text(model.t(language.labelKey)).tag(language)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var monitorCard: some View {
        SettingsCard(title: model.t(.monitorInterval), subtitle: model.t(.monitorIntervalHint)) {
            Picker("", selection: model.binding(\.monitorInterval)) {
                ForEach(MonitorInterval.allCases) { interval in
                    Text(model.t(interval.labelKey)).tag(interval)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text(model.t(.activityHint))
                .font(Typography.caption(9.5))
                .foregroundColor(Palette.tertiary)
        }
    }

    private var auditCard: some View {
        SettingsCard(title: model.t(.auditLog), subtitle: model.t(.auditLogHint)) {
            Text(model.paths.auditLogFile.path)
                .font(Typography.mono(9.5))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Palette.field)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Palette.hairline, lineWidth: 0.6)
                )

            HStack(spacing: 8) {
                Button {
                    model.openAuditLog()
                } label: {
                    Label(model.t(.openLog), systemImage: "doc.text")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    model.openConfigFolder()
                } label: {
                    Label(model.t(.openConfigFolder), systemImage: "folder")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button(model.t(.resetDefaults)) {
                    model.resetDefaults()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(Palette.danger)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(model.t(.safetyNote))
                Text(model.t(.protectedNote))
            }
            .font(Typography.caption(9.5))
            .foregroundColor(Palette.tertiary)
        }
    }

    private var aboutCard: some View {
        SettingsCard(title: model.t(.about), subtitle: nil) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Palette.brand)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Palette.brand.opacity(0.10))
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(model.t(.appName))
                        .font(Typography.title(12.5, weight: .semibold))
                        .foregroundColor(Palette.ink)
                    Text(model.t(.madeBy))
                        .font(Typography.caption(10))
                        .foregroundColor(Palette.secondary)
                }
                Spacer()
                Text("\(model.t(.version)) \(AppVersion.current)")
                    .font(Typography.mono(9.5))
                    .foregroundColor(Palette.tertiary)
            }
            Text(model.t(.tagline))
                .font(Typography.caption(10.5))
                .foregroundColor(Palette.secondary)
            Text(model.t(.localOnly))
                .font(Typography.caption(10))
                .foregroundColor(Palette.tertiary)
            Text("© \(AppVersion.year) NezhaCyber · MIT License")
                .font(Typography.caption(9.5))
                .foregroundColor(Palette.tertiary)
        }
    }

    private func pathRow(_ path: String, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "folder")
                .font(.system(size: 10.5))
                .foregroundColor(Palette.secondary)
            Text(path)
                .font(Typography.caption(11.5))
                .foregroundColor(Palette.ink)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 4)
            Button(action: onRemove) {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 11.5))
                    .foregroundColor(Palette.tertiary)
            }
            .buttonStyle(.plain)
            .help(model.t(.remove))
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Palette.hairline).frame(height: 0.6)
        }
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(Typography.caption(11.5))
                    .foregroundColor(Palette.ink)
                Text(subtitle)
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.tertiary)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }

    private func chooseFolder(onPick: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = model.t(.addFolder)
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            onPick(url)
        }
    }
}

struct SettingsCard<Content: View>: View {
    let title: String
    let subtitle: String?
    private let content: Content

    init(title: String, subtitle: String?, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typography.title(13, weight: .semibold))
                    .foregroundColor(Palette.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(Typography.caption(10.5))
                        .foregroundColor(Palette.tertiary)
                }
            }
            content
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
    }
}

enum AppVersion {
    static var current: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        return version ?? "1.0.0"
    }

    static var year: Int {
        Calendar.current.component(.year, from: Date())
    }
}
