import Darwin
import Foundation

struct SizeSnapshot: Sendable {
    var bytes: Int64 = 0
    var files: Int = 0
    var directories: Int = 0
    var newest: Date?

    static let zero = SizeSnapshot()
}

private struct InodeKey: Hashable {
    let device: UInt64
    let inode: UInt64
}

/// Walks a tree without following symbolic links and reports allocated blocks,
/// not logical length. APFS sparse files and cloned images therefore cannot
/// inflate the number.
enum BlockSizer {
    static let maxEntries = 1_500_000

    static func info(at path: String) -> stat? {
        var value = stat()
        let result = path.withCString { lstat($0, &value) }
        return result == 0 ? value : nil
    }

    static func isRealDirectory(_ url: URL) -> Bool {
        guard let value = info(at: url.path) else { return false }
        return (value.st_mode & S_IFMT) == S_IFDIR
    }

    static func measure(_ url: URL) -> SizeSnapshot {
        measure(path: url.path)
    }

    static func measure(path: String) -> SizeSnapshot {
        guard let root = info(at: path) else { return .zero }
        let rootKind = root.st_mode & S_IFMT
        if rootKind == S_IFLNK { return .zero }

        var snapshot = SizeSnapshot()
        snapshot.newest = modificationDate(root)
        snapshot.bytes += allocatedBytes(root)

        if rootKind == S_IFREG {
            snapshot.files = 1
            return snapshot
        }
        guard rootKind == S_IFDIR else { return snapshot }

        snapshot.directories = 1
        let rootDevice = root.st_dev
        var seen = Set<InodeKey>()
        var stack = [path]
        var visited = 0

        while let current = stack.popLast() {
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: current) else { continue }
            for name in names {
                if visited >= maxEntries { return snapshot }
                visited += 1

                let childPath = current + "/" + name
                guard let child = info(at: childPath) else { continue }
                let kind = child.st_mode & S_IFMT
                if kind == S_IFLNK || kind == S_IFSOCK || kind == S_IFIFO { continue }
                if child.st_dev != rootDevice { continue }

                if let date = modificationDate(child) {
                    if snapshot.newest == nil || date > snapshot.newest! {
                        snapshot.newest = date
                    }
                }

                switch kind {
                case S_IFDIR:
                    snapshot.bytes += allocatedBytes(child)
                    snapshot.directories += 1
                    stack.append(childPath)
                case S_IFREG:
                    if child.st_nlink > 1 {
                        let key = InodeKey(device: UInt64(child.st_dev), inode: UInt64(child.st_ino))
                        if !seen.insert(key).inserted { continue }
                    }
                    snapshot.bytes += allocatedBytes(child)
                    snapshot.files += 1
                default:
                    continue
                }
            }
        }
        return snapshot
    }

    private static func allocatedBytes(_ value: stat) -> Int64 {
        Int64(value.st_blocks) * 512
    }

    private static func modificationDate(_ value: stat) -> Date? {
        let seconds = TimeInterval(value.st_mtimespec.tv_sec)
        guard seconds > 0 else { return nil }
        return Date(timeIntervalSince1970: seconds)
    }
}
