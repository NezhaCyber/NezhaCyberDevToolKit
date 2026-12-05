#!/usr/bin/env bash
# Watches recent GitHub Actions runs for this repository and exits non-zero as
# soon as a run fails. Requires an authenticated `gh` (`gh auth login`).
#
# Usage:
#   ./scripts/watch-actions.sh --once     # one snapshot, non-zero on failure
#   ./scripts/watch-actions.sh            # keep polling every INTERVAL seconds
#
# Environment:
#   REPO      default NezhaCyber/NezhaCyberDevToolKit
#   INTERVAL  default 60
#   LIMIT     default 10

set -euo pipefail

REPO="${REPO:-NezhaCyber/NezhaCyberDevToolKit}"
INTERVAL="${INTERVAL:-60}"
LIMIT="${LIMIT:-10}"
MODE="${1:-loop}"

if ! command -v gh >/dev/null 2>&1; then
    echo "gh is required: brew install gh" >&2
    exit 2
fi

if ! gh auth status >/dev/null 2>&1; then
    echo "gh is not authenticated. Run: gh auth login" >&2
    exit 2
fi

report() {
    local failures
    failures="$(gh run list --repo "$REPO" --limit "$LIMIT" \
        --json databaseId,name,status,conclusion,headBranch,event,createdAt \
        --jq '[.[] | select(.conclusion == "failure" or .conclusion == "timed_out")] | length')"

    gh run list --repo "$REPO" --limit "$LIMIT" \
        --json name,status,conclusion,headBranch,event,createdAt,url \
        --jq '.[] | [.createdAt, .event, .headBranch, .name, .status, (.conclusion // "-"), .url] | @tsv' \
        | awk -F '\t' '{ printf "%-20s %-9s %-24s %-12s %-10s %s\n", $1, $2, $3, $4, $5, $6 }'

    if [[ "$failures" -gt 0 ]]; then
        echo
        echo "FAILED: $failures recent run(s) failed or timed out." >&2
        return 1
    fi
    return 0
}

if [[ "$MODE" == "--once" || "$MODE" == "once" ]]; then
    report
    exit $?
fi

while true; do
    clear 2>/dev/null || true
    echo "Repository: $REPO    $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    if ! report; then
        exit 1
    fi
    sleep "$INTERVAL"
done
