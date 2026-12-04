import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 14) {
                header
                workspaceCard
                exclusionsCard
                behaviorCard
                languageCard
                auditCard
                aboutCard
            }
            .padding(20)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(PopoverBackdrop())
        .frame(minWidth: 620, minHeight: 640)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.t(.settingsTitle))
                    .font(NezhaFont.title(19, weight: .bold))
                    .foregroundColor(NezhaTheme.ink)
                Text(model.t(.tagline))
                    .font(NezhaFont.caption(10))
                    .foregroundColor(NezhaTheme.secondary)
            }
            Spacer()
            Text("v\(AppVersion.current)")
                .font(NezhaFont.mono(10))
                .foregroundColor(NezhaTheme.tertiary)
        }
    }

    private var workspaceCard: some View {
        SettingsCard(
            title: model.t(.workspaceRoots),
            subtitle: model.t(.workspaceRootsHint)
        ) {
            VStack(spacing: 5) {
                ForEach(model.config.workspaceRoots, id: \.self) { path in
                    pathRow(path) {
                        model.removeWorkspaceRoot(path)
                    }
                }
            }
            HStack {
                CapsuleButton(
                    title: model.t(.addFolder),
                    systemImage: "folder.badge.plus",
                    tint: NezhaTheme.ember
                ) {
                    chooseFolder { model.addWorkspaceRoot($0) }
                }
                Spacer()
                Text("\(model.config.workspaceRoots.count)")
                    .font(NezhaFont.mono(9))
                    .foregroundColor(NezhaTheme.tertiary)
            }
        }
    }

    private var exclusionsCard: some View {
        SettingsCard(title: model.t(.exclusions), subtitle: model.t(.exclusionsHint)) {
            VStack(spacing: 5) {
                ForEach(model.config.exclusions, id: \.self) { path in
                    pathRow(path) {
                        model.removeExclusion(path)
                    }
                }
            }
            HStack {
                CapsuleButton(
                    title: model.t(.addExclusion),
                    systemImage: "folder.badge.minus",
                    tint: NezhaTheme.secondary
                ) {
                    chooseFolder { model.addExclusion($0) }
                }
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
                .font(NezhaFont.caption(9.5))
                .foregroundColor(NezhaTheme.secondary)

            DividerLine().padding(.vertical, 2)

            toggle(
                title: model.t(.autoCleanSafe),
                subtitle: model.t(.autoCleanSafeHint),
                binding: model.binding(\.autoCleanSafeCaches)
            )
            toggle(
                title: model.t(.strictGuard),
                subtitle: model.t(.strictGuardHint),
                binding: model.binding(\.strictProcessGuard)
            )
            toggle(
                title: model.t(.rescanOnOpen),
                subtitle: model.t(.rescanOnOpenHint),
                binding: model.binding(\.rescanOnOpen)
            )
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

            Toggle(model.t(.showSizeInMenuBar), isOn: model.binding(\.showSizeInMenuBar))
                .toggleStyle(.switch)
                .font(NezhaFont.caption(10.5))
                .foregroundColor(NezhaTheme.ink)
        }
    }

    private var auditCard: some View {
        SettingsCard(title: model.t(.auditLog), subtitle: model.t(.auditLogHint)) {
            Text(model.paths.auditLogFile.path)
                .font(NezhaFont.mono(9))
                .foregroundColor(NezhaTheme.tertiary)
                .lineLimit(1)
                .truncationMode(.middle)

            HStack(spacing: 8) {
                CapsuleButton(title: model.t(.openLog), systemImage: "doc.text", tint: NezhaTheme.jade) {
                    model.openAuditLog()
                }
                CapsuleButton(title: model.t(.openConfigFolder), systemImage: "folder", tint: NezhaTheme.secondary) {
                    model.openConfigFolder()
                }
                Spacer()
                CapsuleButton(title: model.t(.resetDefaults), systemImage: "arrow.counterclockwise", tint: NezhaTheme.crimson) {
                    model.resetDefaults()
                }
            }

            Text(model.t(.safetyNote))
                .font(NezhaFont.caption(9))
                .foregroundColor(NezhaTheme.tertiary)
            Text(model.t(.protectedNote))
                .font(NezhaFont.caption(9))
                .foregroundColor(NezhaTheme.tertiary)
        }
    }

    private var aboutCard: some View {
        SettingsCard(title: model.t(.about), subtitle: nil) {
            HStack(spacing: 10) {
                SealMark()
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.t(.appName))
                        .font(NezhaFont.title(12, weight: .semibold))
                        .foregroundColor(NezhaTheme.ink)
                    Text("\(model.t(.version)) \(AppVersion.current)")
                        .font(NezhaFont.caption(9.5))
                        .foregroundColor(NezhaTheme.secondary)
                }
                Spacer()
                Text("NezhaCyber")
                    .font(NezhaFont.caption(9.5, weight: .semibold))
                    .foregroundColor(NezhaTheme.ember)
            }
            Text(model.t(.localOnly))
                .font(NezhaFont.caption(9.5))
                .foregroundColor(NezhaTheme.secondary)
            Text("© \(AppVersion.year) NezhaCyber · MIT License")
                .font(NezhaFont.caption(9))
                .foregroundColor(NezhaTheme.tertiary)
        }
    }

    private func pathRow(_ path: String, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "folder.fill")
                .font(.system(size: 9.5))
                .foregroundColor(NezhaTheme.ember.opacity(0.8))
            Text(path)
                .font(NezhaFont.mono(10))
                .foregroundColor(NezhaTheme.ink)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 4)
            Button(action: onRemove) {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(NezhaTheme.crimson.opacity(0.75))
            }
            .buttonStyle(.plain)
            .help(model.t(.remove))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(NezhaTheme.field)
        )
    }

    private func toggle(title: String, subtitle: String, binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(NezhaFont.caption(10.5, weight: .medium))
                    .foregroundColor(NezhaTheme.ink)
                Text(subtitle)
                    .font(NezhaFont.caption(8.5))
                    .foregroundColor(NezhaTheme.tertiary)
            }
        }
        .toggleStyle(.switch)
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
        VStack(alignment: .leading, spacing: 9) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(NezhaFont.title(12.5, weight: .semibold))
                    .foregroundColor(NezhaTheme.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(NezhaFont.caption(9))
                        .foregroundColor(NezhaTheme.tertiary)
                }
            }
            content
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(NezhaTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(NezhaTheme.hairline, lineWidth: 0.6)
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
