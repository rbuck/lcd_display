#!/usr/bin/env bash
#
# Archive all or selected paths from a committed Git tree.
#
# Usage:
#   archive.sh [ref [path ...]]
#
# Arguments:
#   ref       Git commit, branch, or tag (default: HEAD).
#   path      Optional repository-relative paths to include.
#             If omitted, archive the entire committed tree.
#
# Examples:
#   ./scripts/archive.sh
#   ./scripts/archive.sh v1.0.0
#   ./scripts/archive.sh HEAD lib test
#   ./scripts/archive.sh HEAD packages/lcd_display
#
# Output:
#   <repository>-<UTC timestamp>-<commit SHA>.tgz
#
# Only committed files are included. Uncommitted changes,
# untracked files, and Git repository metadata are excluded.
# Tracked paths marked export-ignore in .gitattributes are
# also omitted.

set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

name="$(basename "$PWD")"
ref="${1:-HEAD}"

commit="$(git rev-parse --verify "${ref}^{commit}")"
sha="$(git rev-parse --short=8 "$commit")"
timestamp="$(date -u +%Y%m%dT%H%M%SZ)"

archive="${name}-${timestamp}-${sha}.tar.gz"

# Consume the Git reference, leaving any optional paths.
if (( $# > 0 )); then
    shift
fi

git archive --format=tar.gz \
    --prefix="${name}/" \
    --output="$archive" \
    "$commit" \
    "$@"

printf 'Created %s\n' "$archive"
