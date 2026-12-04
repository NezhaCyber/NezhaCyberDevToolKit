import Foundation

struct FlutterCacheScanner: ScanProvider {
    let name = "flutter.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        var candidates: [TargetCandidate] = []

        let pubCache: URL
        if let override = context.environment["PUB_CACHE"], !override.isEmpty {
            pubCache = PathTools.expand(override, home: context.home)
        } else {
            pubCache = context.homePath(".pub-cache")
        }
        candidates.append(TargetCandidate(
            path: pubCache.path,
            title: "Pub cache",
            ecosystem: .flutter,
            tier: .rebuild
        ))

        if let root = context.toolchain.flutterRoot {
            let cache = root.appendingPathComponent("bin/cache")
            candidates.append(TargetCandidate(
                path: cache.path,
                title: "Flutter SDK engine cache",
                ecosystem: .flutter,
                tier: .rebuild
            ))
        }

        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct NodeCacheScanner: ScanProvider {
    let name = "node.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        let candidates = [
            TargetCandidate(path: home.appendingPathComponent(".npm").path, title: "npm cache", ecosystem: .node, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/pnpm").path, title: "pnpm store cache", ecosystem: .node, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/Yarn").path, title: "Yarn cache", ecosystem: .node, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".yarn/berry/cache").path, title: "Yarn Berry cache", ecosystem: .node, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".bun/install/cache").path, title: "Bun install cache", ecosystem: .node, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/ms-playwright").path, title: "Playwright browsers", ecosystem: .node, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".cache/puppeteer").path, title: "Puppeteer browsers", ecosystem: .node, tier: .rebuild)
        ]
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct GoCacheScanner: ScanProvider {
    let name = "go.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        var candidates: [TargetCandidate] = []
        if let moduleCache = context.toolchain.goModuleCache {
            let downloadCache = moduleCache.appendingPathComponent("cache")
            let path = PathTools.isDirectory(downloadCache) ? downloadCache : moduleCache
            candidates.append(TargetCandidate(
                path: path.path,
                title: "Go module cache",
                ecosystem: .go,
                tier: .rebuild
            ))
        }
        if let buildCache = context.toolchain.goBuildCache {
            candidates.append(TargetCandidate(
                path: buildCache.path,
                title: "Go build cache",
                ecosystem: .go,
                tier: .safe
            ))
        }
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct RubyPHPScanner: ScanProvider {
    let name = "ruby-php.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        var candidates: [TargetCandidate] = [
            TargetCandidate(path: home.appendingPathComponent(".gem").path, title: "Ruby gem home", ecosystem: .ruby, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".bundle/cache").path, title: "Bundler cache", ecosystem: .ruby, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/composer").path, title: "Composer cache", ecosystem: .php, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".composer/cache").path, title: "Composer cache (legacy)", ecosystem: .php, tier: .safe)
        ]
        if let brewCache = context.toolchain.brewCache {
            candidates.append(TargetCandidate(
                path: brewCache.path,
                title: "Homebrew downloads",
                ecosystem: .ruby,
                tier: .safe
            ))
        }
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}
