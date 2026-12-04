import Foundation

struct DockerScanner: ScanProvider {
    let name = "docker"

    func scan(_ context: ScanContext) -> ScanBatch {
        var targets = diskTargets(home: context.home)

        guard let docker = context.toolchain.dockerExecutable else {
            return ScanBatch(targets: targets)
        }

        let info = CommandRunner.run(executable: docker, arguments: ["info", "--format", "{{.ServerVersion}}"], timeout: 5)
        guard info.succeeded else {
            targets.append(ScanTarget(
                title: "Docker daemon offline",
                path: "docker info",
                ecosystem: .docker,
                tier: .caution,
                bytes: 0,
                fileCount: 0,
                modifiedAt: nil,
                action: .inspect
            ))
            return ScanBatch(targets: targets)
        }

        let df = CommandRunner.run(executable: docker, arguments: ["system", "df", "--format", "{{json .}}"], timeout: 8)
        guard df.succeeded else {
            targets.append(ScanTarget(
                title: "Docker disk usage unavailable",
                path: "docker system df",
                ecosystem: .docker,
                tier: .caution,
                bytes: 0,
                fileCount: 0,
                modifiedAt: nil,
                action: .inspect
            ))
            return ScanBatch(targets: targets)
        }

        var imageCount = 0
        var imagesReclaimable: Int64 = 0

        for line in df.stdout.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard let data = trimmed.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            let type = (object["Type"] as? String) ?? ""
            let reclaimable = DockerSizeParser.bytes(object["Reclaimable"])
            let count = Int((object["TotalCount"] as? String) ?? "") ?? 0

            switch type.lowercased() {
            case "build cache":
                if reclaimable > 0, let target = TargetFactory.virtual(
                    title: "Docker build cache",
                    path: "docker builder prune -f",
                    ecosystem: .docker,
                    tier: .rebuild,
                    bytes: reclaimable,
                    fileCount: count,
                    action: .dockerBuilderPrune
                ) {
                    targets.append(target)
                }
            case "images":
                imageCount = count
                imagesReclaimable = reclaimable
            case "containers":
                if reclaimable > 0, let target = TargetFactory.virtual(
                    title: "Docker stopped containers",
                    path: "docker container prune -f",
                    ecosystem: .docker,
                    tier: .caution,
                    bytes: reclaimable,
                    fileCount: count,
                    action: .dockerContainerPrune
                ) {
                    targets.append(target)
                }
            case "local volumes":
                if reclaimable > 0, let target = TargetFactory.virtual(
                    title: "Docker volumes (inspect only)",
                    path: "docker volume ls",
                    ecosystem: .docker,
                    tier: .caution,
                    bytes: reclaimable,
                    fileCount: count,
                    action: .inspect
                ) {
                    targets.append(target)
                }
            default:
                continue
            }
        }

        if imagesReclaimable > 0 {
            let danglingBytes = danglingImageBytes(docker: docker)
            let danglingReclaimable = min(imagesReclaimable, danglingBytes)
            if danglingReclaimable > 0, let target = TargetFactory.virtual(
                title: "Docker dangling images",
                path: "docker image prune -f",
                ecosystem: .docker,
                tier: .rebuild,
                bytes: danglingReclaimable,
                fileCount: imageCount,
                action: .dockerImagePrune
            ) {
                targets.append(target)
            }

            let unused = imagesReclaimable - danglingReclaimable
            if unused > 0, let target = TargetFactory.virtual(
                title: "Docker unused images",
                path: "docker image prune -a -f",
                ecosystem: .docker,
                tier: .caution,
                bytes: unused,
                fileCount: imageCount,
                action: .dockerUnusedImages
            ) {
                targets.append(target)
            }
        }

        return ScanBatch(targets: targets)
    }


    private func diskTargets(home: URL) -> [ScanTarget] {
        var candidates: [(URL, String)] = [
            (home.appendingPathComponent("Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw"), "Docker.raw disk image"),
            (home.appendingPathComponent("Library/Containers/com.docker.docker/Data/vms/0/Docker.raw"), "Docker.raw disk image"),
            (home.appendingPathComponent(".colima/_lima/colima/disk"), "Colima VM disk image"),
            (home.appendingPathComponent("Library/Application Support/rancher-desktop/lima/0/disk"), "Rancher Desktop VM disk image")
        ]

        let limaRoot = home.appendingPathComponent(".lima")
        if let vms = try? FileManager.default.contentsOfDirectory(
            at: limaRoot,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) {
            for vm in vms where BlockSizer.isRealDirectory(vm) {
                candidates.append((vm.appendingPathComponent("disk"), "Lima VM disk image · \(vm.lastPathComponent)"))
            }
        }

        var seen = Set<String>()
        var targets: [ScanTarget] = []
        for (url, title) in candidates {
            let key = url.path.lowercased()
            guard seen.insert(key).inserted, PathTools.exists(url) else { continue }
            let size = BlockSizer.measure(url)
            guard size.bytes > 0 else { continue }
            targets.append(ScanTarget(
                title: title,
                path: url.path,
                ecosystem: .docker,
                tier: .caution,
                bytes: size.bytes,
                fileCount: 1,
                modifiedAt: size.newest,
                action: .inspect
            ))
        }
        return targets
    }

    private func danglingImageBytes(docker: URL) -> Int64 {
        let result = CommandRunner.run(
            executable: docker,
            arguments: ["image", "ls", "--filter", "dangling=true", "--format", "{{.Size}}"],
            timeout: 6
        )
        guard result.succeeded else { return 0 }
        return result.stdout
            .components(separatedBy: .newlines)
            .reduce(Int64(0)) { total, line in
                total + DockerSizeParser.bytes(line)
            }
    }
}

enum DockerSizeParser {
    static func bytes(_ value: Any?) -> Int64 {
        guard let text = value as? String else { return 0 }
        return bytes(text)
    }

    static func bytes(_ text: String) -> Int64 {
        let cleaned = text.trimmingCharacters(in: .whitespaces).uppercased()
        guard !cleaned.isEmpty else { return 0 }
        let units: [(String, Double)] = [
            ("PB", 1_000_000_000_000_000),
            ("TB", 1_000_000_000_000),
            ("GB", 1_000_000_000),
            ("MB", 1_000_000),
            ("KB", 1_000),
            ("B", 1)
        ]
        for (suffix, multiplier) in units {
            guard cleaned.hasSuffix(suffix) else { continue }
            let number = cleaned.dropLast(suffix.count).trimmingCharacters(in: .whitespaces)
            guard let value = Double(number) else { return 0 }
            return Int64(value * multiplier)
        }
        return Int64(Double(cleaned) ?? 0)
    }
}
