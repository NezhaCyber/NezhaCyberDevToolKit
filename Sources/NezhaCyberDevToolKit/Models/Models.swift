import Foundation

enum Ecosystem: String, CaseIterable, Codable, Identifiable, Sendable {
    case flutter
    case xcode
    case android
    case node
    case go
    case docker
    case ruby
    case php

    var id: String { rawValue }

    var filter: FilterGroup {
        switch self {
        case .flutter: return .mobile
        case .xcode: return .xcode
        case .android: return .android
        case .node: return .node
        case .go: return .go
        case .docker: return .docker
        case .ruby, .php: return .rubyPHP
        }
    }

    var monogram: String {
        switch self {
        case .flutter: return "FL"
        case .xcode: return "XC"
        case .android: return "AN"
        case .node: return "JS"
        case .go: return "GO"
        case .docker: return "DK"
        case .ruby: return "RB"
        case .php: return "PHP"
        }
    }
}

enum FilterGroup: String, CaseIterable, Identifiable, Sendable {
    case all
    case mobile
    case xcode
    case android
    case node
    case go
    case docker
    case rubyPHP

    var id: String { rawValue }

    var labelKey: TextKey {
        switch self {
        case .all: return .filterAll
        case .mobile: return .filterMobile
        case .xcode: return .filterXcode
        case .android: return .filterAndroid
        case .node: return .filterNode
        case .go: return .filterGo
        case .docker: return .filterDocker
        case .rubyPHP: return .filterRubyPHP
        }
    }

    func includes(_ ecosystem: Ecosystem) -> Bool {
        switch self {
        case .all: return true
        case .mobile: return ecosystem == .flutter
        case .xcode: return ecosystem == .xcode
        case .android: return ecosystem == .android
        case .node: return ecosystem == .node
        case .go: return ecosystem == .go
        case .docker: return ecosystem == .docker
        case .rubyPHP: return ecosystem == .ruby || ecosystem == .php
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
    case inspect

    var isCleanable: Bool { self != .inspect }
    var isDocker: Bool { self == .dockerBuilderPrune || self == .dockerImagePrune }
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

    init(
        id: UUID = UUID(),
        title: String,
        path: String,
        ecosystem: Ecosystem,
        tier: SafetyTier,
        bytes: Int64,
        fileCount: Int,
        modifiedAt: Date?,
        action: TargetAction = .delete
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
    }
}

struct ApkFile: Identifiable, Hashable, Codable, Sendable {
    var id: String { path }
    var path: String
    var project: String
    var bytes: Int64
    var modifiedAt: Date?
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
        }
    }
}
