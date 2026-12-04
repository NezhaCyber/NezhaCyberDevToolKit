import Darwin
import Foundation

struct UsageMetric: Equatable, Sendable {
    var used: Int64
    var total: Int64

    var fraction: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(used) / Double(total)))
    }
}

struct ProcessSample: Identifiable, Equatable, Sendable {
    var id: Int32 { pid }
    let pid: Int32
    let name: String
    let cpuPercent: Double
    let memoryBytes: Int64
}

struct BrowserUsage: Identifiable, Equatable, Sendable {
    var id: String { name }
    let name: String
    let installed: Bool
    let running: Bool
    let processCount: Int
    let cpuPercent: Double
    let memoryBytes: Int64
}

struct SystemSnapshot: Equatable, Sendable {
    var sampledAt: Date
    var cpuPercent: Double
    var cpuCores: Int
    var memory: UsageMetric
    var storage: UsageMetric
    var topCPU: [ProcessSample]
    var topMemory: [ProcessSample]
    var browsers: [BrowserUsage]
}

struct SystemHistoryPoint: Identifiable, Equatable, Sendable {
    var id = UUID()
    var cpu: Double
    var memory: Double
    var storage: Double
}

actor SystemSampler {
    private struct CPUStat {
        let user: UInt32
        let system: UInt32
        let idle: UInt32
        let nice: UInt32
    }

    private struct ProcessNode {
        let pid: Int32
        let parentPID: Int32
        let cpuPercent: Double
        let memoryBytes: Int64
        let name: String
    }

    private struct BrowserDefinition {
        let name: String
        let mainName: String
        let appPaths: [String]
        let includesWebKitHelpers: Bool
    }

    private var previousCPU: CPUStat?

    private static let browserDefinitions: [BrowserDefinition] = [
        BrowserDefinition(
            name: "Google Chrome",
            mainName: "google chrome",
            appPaths: ["/Applications/Google Chrome.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Firefox",
            mainName: "firefox",
            appPaths: ["/Applications/Firefox.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Safari",
            mainName: "safari",
            appPaths: ["/System/Applications/Safari.app", "/Applications/Safari.app"],
            includesWebKitHelpers: true
        ),
        BrowserDefinition(
            name: "Microsoft Edge",
            mainName: "microsoft edge",
            appPaths: ["/Applications/Microsoft Edge.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Brave Browser",
            mainName: "brave browser",
            appPaths: ["/Applications/Brave Browser.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Arc",
            mainName: "arc",
            appPaths: ["/Applications/Arc.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Opera",
            mainName: "opera",
            appPaths: ["/Applications/Opera.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Vivaldi",
            mainName: "vivaldi",
            appPaths: ["/Applications/Vivaldi.app"],
            includesWebKitHelpers: false
        ),
        BrowserDefinition(
            name: "Chromium",
            mainName: "chromium",
            appPaths: ["/Applications/Chromium.app"],
            includesWebKitHelpers: false
        )
    ]

    func sample() -> SystemSnapshot {
        let processes = readProcesses()
        let cpu = cpuUsage()
        let memory = memoryUsage()
        let storage = storageUsage()
        let ownPID = Int32(ProcessInfo.processInfo.processIdentifier)

        let visible = processes.filter { $0.pid > 0 && $0.pid != ownPID }
        let topCPU = visible
            .sorted { $0.cpuPercent > $1.cpuPercent }
            .prefix(5)
            .map {
                ProcessSample(
                    pid: $0.pid,
                    name: $0.name,
                    cpuPercent: $0.cpuPercent,
                    memoryBytes: $0.memoryBytes
                )
            }
        let topMemory = visible
            .sorted { $0.memoryBytes > $1.memoryBytes }
            .prefix(5)
            .map {
                ProcessSample(
                    pid: $0.pid,
                    name: $0.name,
                    cpuPercent: $0.cpuPercent,
                    memoryBytes: $0.memoryBytes
                )
            }

        return SystemSnapshot(
            sampledAt: Date(),
            cpuPercent: cpu * 100,
            cpuCores: ProcessInfo.processInfo.processorCount,
            memory: memory,
            storage: storage,
            topCPU: Array(topCPU),
            topMemory: Array(topMemory),
            browsers: browserUsage(from: processes)
        )
    }

    private func cpuUsage() -> Double {
        var load = host_cpu_load_info()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let status = withUnsafeMutablePointer(to: &load) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, rebound, &count)
            }
        }
        guard status == KERN_SUCCESS else { return 0 }

        let current = CPUStat(
            user: load.cpu_ticks.0,
            system: load.cpu_ticks.1,
            idle: load.cpu_ticks.2,
            nice: load.cpu_ticks.3
        )
        defer { previousCPU = current }
        guard let previous = previousCPU else { return 0 }

        let user = Double(current.user &- previous.user)
        let system = Double(current.system &- previous.system)
        let idle = Double(current.idle &- previous.idle)
        let nice = Double(current.nice &- previous.nice)
        let total = user + system + idle + nice
        guard total > 0 else { return 0 }
        return min(1, (user + system + nice) / total)
    }

    private func memoryUsage() -> UsageMetric {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let status = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }
        let total = Int64(ProcessInfo.processInfo.physicalMemory)
        guard status == KERN_SUCCESS else {
            return UsageMetric(used: 0, total: total)
        }
        let pageSize = Int64(getpagesize())
        let pages = Int64(stats.active_count)
            + Int64(stats.wire_count)
            + Int64(stats.compressor_page_count)
        return UsageMetric(used: min(total, pages * pageSize), total: total)
    }

    private func storageUsage() -> UsageMetric {
        var filesystem = statfs()
        guard statfs("/", &filesystem) == 0 else {
            return UsageMetric(used: 0, total: 0)
        }
        let blockSize = Int64(filesystem.f_bsize)
        let total = Int64(filesystem.f_blocks) * blockSize
        let available = Int64(filesystem.f_bavail) * blockSize
        return UsageMetric(used: max(0, total - available), total: total)
    }

    private func readProcesses() -> [ProcessNode] {
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/ps"),
            arguments: ["-axo", "pid=,ppid=,pcpu=,pmem=,rss=,comm="],
            timeout: 4
        )
        guard result.succeeded else { return [] }

        let pattern = #"^\s*(\d+)\s+(\d+)\s+([0-9.]+)\s+([0-9.]+)\s+(\d+)\s+(.+)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var nodes: [ProcessNode] = []
        nodes.reserveCapacity(512)

        for line in result.stdout.components(separatedBy: .newlines) {
            guard let match = regex.firstMatch(
                in: line,
                range: NSRange(line.startIndex..<line.endIndex, in: line)
            ) else { continue }

            func value(_ index: Int) -> String? {
                guard let range = Range(match.range(at: index), in: line) else { return nil }
                return String(line[range])
            }

            guard let pidText = value(1),
                  let parentText = value(2),
                  let cpuText = value(3),
                  let rssText = value(5),
                  let command = value(6),
                  let pid = Int32(pidText),
                  let parentPID = Int32(parentText),
                  let cpu = Double(cpuText),
                  let rss = Int64(rssText) else { continue }

            let name = URL(fileURLWithPath: command).lastPathComponent
            guard !name.isEmpty else { continue }
            nodes.append(ProcessNode(
                pid: pid,
                parentPID: parentPID,
                cpuPercent: cpu,
                memoryBytes: rss * 1024,
                name: name
            ))
        }
        return nodes
    }

    private func browserUsage(from processes: [ProcessNode]) -> [BrowserUsage] {
        let manager = FileManager.default
        let children = Dictionary(grouping: processes, by: \.parentPID)
        let homeApplications = manager.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications", isDirectory: true)
            .path

        var usage: [BrowserUsage] = []
        for definition in Self.browserDefinitions {
            let installed = definition.appPaths.contains { manager.fileExists(atPath: $0) }
                || definition.appPaths.contains {
                    let bundle = URL(fileURLWithPath: $0).lastPathComponent
                    return manager.fileExists(atPath: homeApplications + "/" + bundle)
                }
            let mainProcesses = processes.filter {
                $0.name.lowercased() == definition.mainName
            }
            guard !mainProcesses.isEmpty else {
                if installed {
                    usage.append(BrowserUsage(
                        name: definition.name,
                        installed: true,
                        running: false,
                        processCount: 0,
                        cpuPercent: 0,
                        memoryBytes: 0
                    ))
                }
                continue
            }

            var collected: [Int32: ProcessNode] = [:]
            var queue = mainProcesses.map(\.pid)
            while let pid = queue.popLast() {
                guard let node = processes.first(where: { $0.pid == pid }) else { continue }
                if collected[pid] == nil {
                    collected[pid] = node
                }
                for child in children[node.pid] ?? [] where collected[child.pid] == nil {
                    queue.append(child.pid)
                }
            }

            // Chromium-based browsers run their renderers as separate helper
            // processes; include them even when the parent chain is re-parented.
            for node in processes where node.name.lowercased().hasPrefix(definition.mainName + " helper") {
                collected[node.pid] = collected[node.pid] ?? node
            }

            if definition.includesWebKitHelpers {
                for node in processes where node.name.lowercased().contains("webkit") {
                    collected[node.pid] = collected[node.pid] ?? node
                }
            }

            usage.append(BrowserUsage(
                name: definition.name,
                installed: installed,
                running: true,
                processCount: collected.count,
                cpuPercent: collected.values.reduce(0) { $0 + $1.cpuPercent },
                memoryBytes: collected.values.reduce(0) { $0 + $1.memoryBytes }
            ))
        }

        return usage.sorted {
            if $0.running != $1.running { return $0.running }
            if $0.memoryBytes != $1.memoryBytes { return $0.memoryBytes > $1.memoryBytes }
            return $0.name < $1.name
        }
    }
}
