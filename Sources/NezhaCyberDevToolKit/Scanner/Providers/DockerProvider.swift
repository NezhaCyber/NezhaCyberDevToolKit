import Foundation

struct DockerScanner: ScanProvider {
    let name = "docker"

    func scan(_ context: ScanContext) -> ScanBatch {
        var targets: [ScanTarget] = []
        let rawImage = context.home
            .appendingPathComponent("Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw")

        if PathTools.exists(rawImage) {
            let size = BlockSizer.measure(rawImage)
            if size.bytes > 0 {
                targets.append(ScanTarget(
                    title: "Docker.raw disk image",
                    path: rawImage.path,
                    ecosystem: .docker,
                    tier: .caution,
                    bytes: size.bytes,
                    fileCount: 1,
                    modifiedAt: size.newest,
                    action: .inspect
                ))
            }
        }

        guard let docker = context.toolchain.dockerExecutable else {
            return ScanBatch(targets: targets)
        }

        let info = CommandRunner.run(executable: docker, arguments: ["info", "--format", "{{.ServerVersion}}"], timeout: 5)
        guard info.succeeded else { return ScanBatch(targets: targets) }

        let df = CommandRunner.run(executable: docker, arguments: ["system", "df", "--format", "{{json .}}"], timeout: 8)
        guard df.succeeded else { return ScanBatch(targets: targets) }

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
                if reclaimable > 0, let target = TargetFactory.virtual(
                    title: "Docker dangling images",
                    path: "docker image prune -f",
                    ecosystem: .docker,
                    tier: .rebuild,
                    bytes: reclaimable,
                    fileCount: count,
                    action: .dockerImagePrune
                ) {
                    targets.append(target)
                }
            case "containers":
                if reclaimable > 0, let target = TargetFactory.virtual(
                    title: "Docker stopped containers",
                    path: "docker container prune -f",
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

        return ScanBatch(targets: targets)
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
