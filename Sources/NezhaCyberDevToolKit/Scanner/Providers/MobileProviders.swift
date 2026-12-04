import Foundation

struct AndroidCacheScanner: ScanProvider {
    let name = "android.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        var candidates: [TargetCandidate] = [
            TargetCandidate(path: home.appendingPathComponent(".gradle/caches").path, title: "Gradle caches", ecosystem: .android, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".gradle/wrapper/dists").path, title: "Gradle wrapper dists", ecosystem: .android, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".gradle/daemon").path, title: "Gradle daemon logs", ecosystem: .android, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".android/build-cache").path, title: "Android build cache", ecosystem: .android, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".android/cache").path, title: "Android tool cache", ecosystem: .android, tier: .safe)
        ]

        candidates.append(contentsOf: studioTargets(
            base: home.appendingPathComponent("Library/Caches/Google"),
            titlePrefix: "Android Studio caches",
            tier: .safe
        ))
        candidates.append(contentsOf: studioTargets(
            base: home.appendingPathComponent("Library/Logs/Google"),
            titlePrefix: "Android Studio logs",
            tier: .safe
        ))

        if let sdk = context.toolchain.androidSDK {
            candidates.append(TargetCandidate(
                path: sdk.appendingPathComponent("system-images").path,
                title: "Android SDK system images",
                ecosystem: .android,
                tier: .caution
            ))
            candidates.append(TargetCandidate(
                path: sdk.appendingPathComponent("ndk").path,
                title: "Android NDK",
                ecosystem: .android,
                tier: .caution
            ))
        }

        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }

    private func studioTargets(base: URL, titlePrefix: String, tier: SafetyTier) -> [TargetCandidate] {
        guard let children = try? FileManager.default.contentsOfDirectory(
            at: base,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return children
            .filter { $0.lastPathComponent.hasPrefix("AndroidStudio") }
            .map {
                TargetCandidate(
                    path: $0.path,
                    title: "\(titlePrefix) · \($0.lastPathComponent)",
                    ecosystem: .android,
                    tier: tier
                )
            }
    }
}

struct XcodeCacheScanner: ScanProvider {
    let name = "xcode.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        var candidates: [TargetCandidate] = []

        let derivedData = home.appendingPathComponent("Library/Developer/Xcode/DerivedData")
        if let entries = try? FileManager.default.contentsOfDirectory(
            at: derivedData,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) {
            for entry in entries where BlockSizer.isRealDirectory(entry) {
                guard let project = DerivedDataMetadata.projectName(in: entry) else { continue }
                candidates.append(TargetCandidate(
                    path: entry.path,
                    title: "DerivedData · \(project)",
                    ecosystem: .xcode,
                    tier: .safe
                ))
            }
        }

        candidates.append(contentsOf: [
            TargetCandidate(
                path: home.appendingPathComponent("Library/Developer/Xcode/Archives").path,
                title: "Xcode Archives",
                ecosystem: .xcode,
                tier: .caution
            ),
            TargetCandidate(
                path: home.appendingPathComponent("Library/Developer/Xcode/iOS DeviceSupport").path,
                title: "iOS DeviceSupport",
                ecosystem: .xcode,
                tier: .rebuild
            ),
            TargetCandidate(
                path: home.appendingPathComponent("Library/Developer/CoreSimulator/Caches").path,
                title: "Simulator caches",
                ecosystem: .xcode,
                tier: .safe
            ),
            TargetCandidate(
                path: home.appendingPathComponent("Library/Caches/com.apple.dt.Xcode").path,
                title: "Xcode cache",
                ecosystem: .xcode,
                tier: .safe
            ),
            TargetCandidate(
                path: home.appendingPathComponent("Library/Caches/CocoaPods").path,
                title: "CocoaPods cache",
                ecosystem: .xcode,
                tier: .safe
            ),
            TargetCandidate(
                path: home.appendingPathComponent(".cocoapods/repos").path,
                title: "CocoaPods spec repos",
                ecosystem: .xcode,
                tier: .rebuild
            ),
            TargetCandidate(
                path: home.appendingPathComponent("Library/Caches/org.swift.swiftpm").path,
                title: "SwiftPM cache",
                ecosystem: .xcode,
                tier: .safe
            )
        ])

        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

private enum DerivedDataMetadata {
    static func projectName(in folder: URL) -> String? {
        for name in ["info.plist", "Info.plist"] {
            let url = folder.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: url),
                  let plist = try? PropertyListSerialization.propertyList(
                    from: data,
                    options: [],
                    format: nil
                  ) as? [String: Any] else { continue }
            for key in ["DBGName", "DBGProjectName", "WorkspaceName"] {
                if let value = plist[key] as? String, !value.isEmpty {
                    return value
                }
            }
        }
        let base = folder.lastPathComponent
        if let dash = base.lastIndex(of: "-") {
            let trimmed = String(base[base.startIndex..<dash])
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }
}
