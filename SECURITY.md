# Security Policy

This is a local file-management utility that can remove developer caches,
build outputs and APK files. Treat its deletion rules as part of the security
surface.

## Reporting

Please report security issues through GitHub's private vulnerability reporting
for this repository (`Security` → `Report a vulnerability`). Do not open a
public issue for a path-traversal, symlink-handling or privilege-boundary
problem.

## Threat model

- The application runs as the logged-in user, without a privileged helper.
- It makes no network requests and has no telemetry or account system.
- It invokes only fixed local commands: `docker info`, `docker system df`,
  `docker builder prune -f`, `docker image prune -f`, `go env`, `brew --cache`,
  `ps` for process and browser monitoring/process warnings, and `osascript` for
  an administrator-authorized shared-cache deletion.
- Shell commands are never constructed from user input; arguments are passed
  directly to `Process`. The one AppleScript command is static, with the
  canonical path passed through `quoted form` and control characters rejected.

## Deletion safeguards

- Targets are resolved to canonical paths before validation.
- A canonical allowlist covers known cache roots and approved workspace
  artifact components.
- A blocklist rejects system directories, the home folder, sensitive home
  subfolders, workspace roots and their ancestors, any `.git` component and
  repository roots.
- Symbolic links are rejected as targets and skipped while measuring.
- Administrator-owned targets use a separate fixed allowlist, require the
  macOS authentication prompt, are permanent-only, and cannot be reached by
  the normal deletion validator.
- Trash is the default; permanent deletion is opt-in.
- Every deletion attempt is recorded in `~/.local/share/nezha-dev-toolkit/cleanup.log`.
- Docker volume deletion is not implemented. Docker actions prune build
  cache, dangling images, unused images and stopped containers only. Docker,
  Colima, Lima and Rancher Desktop VM disk images are inspect-only.

## Accepted limitations

- There is no privileged filesystem transaction between validation and
  deletion. A local process with write access to the same directory could
  race the path. This is documented in `docs/ARCHITECTURE.md`.
- Full Disk Access may be required to inspect protected directories; the app
  does not request elevated privileges.
- Ad-hoc signed local builds are not notarised.

## Safe defaults

The app never performs a global wipe. Users are expected to review the safety
tier, path and size of each row before pressing Clean. The strict process guard
is available in Settings to refuse cleanup while developer tools are running.
