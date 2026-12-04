import Foundation

struct PythonCacheScanner: ScanProvider {
    let name = "python.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        var candidates: [TargetCandidate] = [
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/pip").path, title: "pip cache", ecosystem: .python, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".cache/pip").path, title: "pip cache (XDG)", ecosystem: .python, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/uv").path, title: "uv cache", ecosystem: .python, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".cache/uv").path, title: "uv cache (XDG)", ecosystem: .python, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/pypoetry").path, title: "Poetry cache", ecosystem: .python, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent(".cache/pypoetry").path, title: "Poetry cache (XDG)", ecosystem: .python, tier: .safe)
        ]

        let condaRoots = [
            "miniconda3", "anaconda3", "opt/anaconda3", "opt/miniconda3", ".conda"
        ]
        for root in condaRoots {
            let packages = home.appendingPathComponent(root).appendingPathComponent("pkgs")
            candidates.append(TargetCandidate(
                path: packages.path,
                title: "Conda package cache",
                ecosystem: .python,
                tier: .rebuild
            ))
        }

        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct RustCacheScanner: ScanProvider {
    let name = "rust.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        let candidates = [
            TargetCandidate(path: home.appendingPathComponent(".cargo/registry/cache").path, title: "Cargo registry cache", ecosystem: .rust, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".cargo/registry/src").path, title: "Cargo source cache", ecosystem: .rust, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".cargo/git/checkouts").path, title: "Cargo git checkouts", ecosystem: .rust, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".rustup/downloads").path, title: "Rustup downloads", ecosystem: .rust, tier: .safe)
        ]
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct JavaCacheScanner: ScanProvider {
    let name = "java.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        let candidates = [
            TargetCandidate(path: home.appendingPathComponent(".m2/repository").path, title: "Maven local repository", ecosystem: .java, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".ivy2/cache").path, title: "Ivy cache", ecosystem: .java, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/JetBrains").path, title: "JetBrains IDE caches", ecosystem: .java, tier: .rebuild)
        ]
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct DotNetCacheScanner: ScanProvider {
    let name = "dotnet.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        let candidates = [
            TargetCandidate(path: home.appendingPathComponent(".nuget/packages").path, title: "NuGet global packages", ecosystem: .dotnet, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/NuGet").path, title: "NuGet HTTP cache", ecosystem: .dotnet, tier: .safe)
        ]
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct NativeCacheScanner: ScanProvider {
    let name = "native.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        let candidates = [
            TargetCandidate(path: home.appendingPathComponent(".ccache").path, title: "ccache", ecosystem: .cpp, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/ccache").path, title: "ccache (Library)", ecosystem: .cpp, tier: .safe),
            TargetCandidate(path: home.appendingPathComponent("Library/Caches/Mozilla.sccache").path, title: "sccache", ecosystem: .cpp, tier: .safe)
        ]
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct AICacheScanner: ScanProvider {
    let name = "ai.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let home = context.home
        var candidates: [TargetCandidate] = [
            TargetCandidate(path: home.appendingPathComponent(".cache/huggingface/hub").path, title: "Hugging Face hub cache", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".cache/huggingface/datasets").path, title: "Hugging Face datasets", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".cache/torch").path, title: "PyTorch cache", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".keras/models").path, title: "Keras models", ecosystem: .ai, tier: .rebuild),
            TargetCandidate(path: home.appendingPathComponent(".keras/datasets").path, title: "Keras datasets", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".ollama/models").path, title: "Ollama models", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".lmstudio/models").path, title: "LM Studio models", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".cache/lm-studio").path, title: "LM Studio cache", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".cache/whisper").path, title: "Whisper models", ecosystem: .ai, tier: .caution),
            TargetCandidate(path: home.appendingPathComponent(".cache/mlx").path, title: "MLX cache", ecosystem: .ai, tier: .caution)
        ]

        for editor in ["Cursor", "Windsurf"] {
            let base = home.appendingPathComponent("Library/Application Support/\(editor)")
            for directory in ["Cache", "CachedData", "GPUCache"] {
                candidates.append(TargetCandidate(
                    path: base.appendingPathComponent(directory).path,
                    title: "\(editor) \(directory) cache",
                    ecosystem: .ai,
                    tier: .safe
                ))
            }
        }

        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}

struct SystemCacheScanner: ScanProvider {
    let name = "system.cache"

    func scan(_ context: ScanContext) -> ScanBatch {
        let candidates = CacheCatalog.systemCaches.map { cache in
            TargetCandidate(
                path: cache.url.path,
                title: cache.title,
                ecosystem: .system,
                tier: cache.tier,
                requiresAdmin: true
            )
        }
        return ScanBatch(targets: TargetFactory.materialize(candidates))
    }
}
