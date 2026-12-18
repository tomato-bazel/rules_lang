#!/usr/bin/env bash
# Regenerate docs/gnomon.md and docs/sql.md from stardoc output. Run after
# changing rule docstrings. Invoked via `bazel run //docs:update`.
set -euo pipefail

if [[ -z "${BUILD_WORKSPACE_DIRECTORY:-}" ]]; then
  echo "error: must be invoked via 'bazel run //docs:update'" >&2
  exit 1
fi

RUNFILES_DIR="${RUNFILES_DIR:-$0.runfiles}"
GNOMON_GEN="$(find "$RUNFILES_DIR" -name gnomon.md.generated -print -quit)"
SQL_GEN="$(find "$RUNFILES_DIR" -name sql.md.generated -print -quit)"

cp "$GNOMON_GEN" "$BUILD_WORKSPACE_DIRECTORY/docs/gnomon.md"
cp "$SQL_GEN" "$BUILD_WORKSPACE_DIRECTORY/docs/sql.md"

echo "docs/gnomon.md and docs/sql.md regenerated."
