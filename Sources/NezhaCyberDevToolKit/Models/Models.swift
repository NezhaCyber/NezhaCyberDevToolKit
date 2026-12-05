import Foundation

enum Ecosystem: String, CaseIterable, Codable, Identifiable, Sendable {
    case flutter
    case xcode
    case android
    case ai
    case agent
    case docker
    case node
    case go
    case python
    case rust
    case java
    case dotnet
    case cpp
    case ruby
    case php
    case system

    var id: String { rawValue }

    var filter: FilterGroup {
        switch self {
        case .flutter: return .mobile
        case .xcode: return .xcode
        case .android: return .android
        case .node, .go, .python, .rust, .java, .dotnet, .cpp, .ruby, .php:
            return .languages
        case .docker, .system: return .infrastructure
        case .ai: return .ai
        case .agent: return .agents
        }
    }
}

enum FilterGroup: String, CaseIterable, Identifiable, Sendable {
    case all
    case mobile
    case xcode
    case android
    case languages
    case ai
    case agents
    case infrastructure

    var id: String { rawValue }

    var labelKey: TextKey {
        switch self {
        case .all: return .filterAll
        case .mobile: return .filterMobile
        case .xcode: return .filterXcode
        case .android: return .filterAndroid
        case .languages: return .filterLanguages
        case .ai: return .filterAI
        case .agents: return .filterAgents
        case .infrastructure: return .filterInfrastructure
        }
    }

    func includes(_ ecosystem: Ecosystem) -> Bool {
        switch self {
        case .all: return true
        case .mobile: return ecosystem == .flutter
        case .xcode: return ecosystem == .xcode
        case .android: return ecosystem == .android
        case .languages:
            return [.node, .go, .python, .rust, .java, .dotnet, .cpp, .ruby, .php].contains(ecosystem)
        case .ai: return ecosystem == .ai
        case .agents: return ecosystem == .agent
        case .infrastructure: return ecosystem == .docker || ecosystem == .system
        }
    }
}

enum SafetyTier: String, Codable, CaseIterable, Sendable {
    case safe
    case rebuild
    case caution

    var labelKey: TextKey {
        switch self {
        case .safe: return .safeCache
        case .rebuild: return .rebuildRequired
        case .caution: return .caution
        }
    }
}

enum TargetAction: String, Codable, Sendable {
    case delete
    case dockerBuilderPrune
    case dockerImagePrune
    case dockerContainerPrune
    case dockerUnusedImages
    case inspect

    var isCleanable: Bool { self != .inspect }
    var isDocker: Bool {
        switch self {
        case .dockerBuilderPrune, .dockerImagePrune, .dockerContainerPrune, .dockerUnusedImages:
            return true
        default:
            return false
        }
    }
}

enum MonitorInterval: String, Codable, CaseIterable, Identifiable, Sendable {
    case realtime
    case fiveMinutes
    case fifteenMinutes
    case thirtyMinutes
    case fiftyMinutes
    case oneHour

    var id: String { rawValue }

    var seconds: TimeInterval {
        switch self {
        case .realtime: return 2
        case .fiveMinutes: return 300
        case .fifteenMinutes: return 900
        case .thirtyMinutes: return 1_800
        case .fiftyMinutes: return 3_000
        case .oneHour: return 3_600
        }
    }

    var labelKey: TextKey {
        switch self {
        case .realtime: return .intervalRealtime
        case .fiveMinutes: return .interval5m
        case .fifteenMinutes: return .interval15m
        case .thirtyMinutes: return .interval30m
        case .fiftyMinutes: return .interval50m
        case .oneHour: return .interval1h
        }
    }
}

enum CleanMethod: String, Codable, CaseIterable, Sendable {
    case trash
    case permanent

    var labelKey: TextKey {
        switch self {
        case .trash: return .trashMode
        case .permanent: return .permanentMode
        }
    }
}

struct ScanTarget: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var title: String
    var path: String
    var ecosystem: Ecosystem
    var tier: SafetyTier
    var bytes: Int64
    var fileCount: Int
    var modifiedAt: Date?
    var action: TargetAction
    var requiresAdmin: Bool

    init(
        id: UUID = UUID(),
        title: String,
        path: String,
        ecosystem: Ecosystem,
        tier: SafetyTier,
        bytes: Int64,
        fileCount: Int,
        modifiedAt: Date?,
        action: TargetAction = .delete,
        requiresAdmin: Bool = false
    ) {
        self.id = id
        self.title = title
        self.path = path
        self.ecosystem = ecosystem
        self.tier = tier
        self.bytes = bytes
        self.fileCount = fileCount
        self.modifiedAt = modifiedAt
        self.action = action
        self.requiresAdmin = requiresAdmin
    }
}

struct ApkFile: Identifiable, Hashable, Codable, Sendable {
    var id: String { path }
    var path: String
    var project: String
    var bytes: Int64
    var modifiedAt: Date?
}

struct ScanProgress: Equatable, Sendable {
    var completed = 0
    var total = 0
    var itemsFound = 0
}

struct TargetSection: Identifiable, Sendable {
    var id: Ecosystem { ecosystem }
    var ecosystem: Ecosystem
    var targets: [ScanTarget]

    var totalBytes: Int64 { targets.reduce(0) { $0 + $1.bytes } }
}

struct CleanReceipt: Sendable {
    var path: String
    var bytes: Int64
    var method: CleanMethod
    var removedCount: Int
    var note: String?
    var timestamp: Date
}

struct SweepResult: Sendable {
    var removed: [ApkFile]
    var failures: [String]
    var bytes: Int64
    var timestamp: Date

    var removedCount: Int { removed.count }
}

struct ToastMessage: Identifiable, Equatable, Sendable {
    enum Kind: Sendable {
        case success
        case warning
        case failure
    }

    var id = UUID()
    var text: String
    var kind: Kind
}

enum CleanRefusal: LocalizedError, Equatable {
    case protectedPath(String)
    case outsideAllowlist(String)
    case symbolicLink(String)
    case missing(String)
    case readOnlyTarget(String)
    case toolUnavailable(String)
    case commandFailed(String)
    case processBusy(String)
    case authorizationCancelled
    case authorizationFailed(String)

    var errorDescription: String? {
        switch self {
        case .protectedPath(let path): return "Refused: protected path \(path)"
        case .outsideAllowlist(let path): return "Refused: path is outside the cleanup allowlist \(path)"
        case .symbolicLink(let path): return "Refused: symbolic link \(path)"
        case .missing(let path): return "Missing: \(path)"
        case .readOnlyTarget(let path): return "Read-only target: \(path)"
        case .toolUnavailable(let tool): return "\(tool) is not available"
        case .commandFailed(let message): return message
        case .processBusy(let name): return "\(name) is running"
        case .authorizationCancelled: return "Administrator authorization was cancelled"
        case .authorizationFailed(let message): return "Administrator authorization failed: \(message)"
        }
    }
}
