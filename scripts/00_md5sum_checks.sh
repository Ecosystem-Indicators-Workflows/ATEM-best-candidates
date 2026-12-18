#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CHECKSUM_FILE="$REPO_ROOT/data/metadata/data-checksums.txt"

cd "$REPO_ROOT"

for input_dir in data/source-data results; do
  if [[ ! -d "$input_dir" ]]; then
    printf 'Required directory not found: %s\n' "$REPO_ROOT/$input_dir" >&2
    exit 1
  fi
done

if command -v md5sum >/dev/null 2>&1; then
  hash_file() {
    md5sum "$1"
  }
elif command -v md5 >/dev/null 2>&1; then
  hash_file() {
    md5 -r "$1"
  }
else
  printf 'Neither md5sum nor md5 is available on PATH.\n' >&2
  exit 1
fi

tmp_file="$(mktemp "${CHECKSUM_FILE}.XXXXXX")"
trap 'rm -f "$tmp_file"' EXIT

while IFS= read -r -d '' file; do
  hash_file "$file"
done < <(
  find data/source-data -type f ! -iname '*.html' -print0
  find results -mindepth 2 -maxdepth 2 -type f \
    ! -iname '*.html' -print0
) > "$tmp_file"

mv "$tmp_file" "$CHECKSUM_FILE"
printf 'Wrote checksums to %s\n' "$CHECKSUM_FILE"
