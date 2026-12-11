#!/usr/bin/env bash
set -euo pipefail

target="${1:-dist}"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

count=0
while IFS= read -r -d '' archive; do
  echo "Checking 64-bit ELF segments in $archive"
  while IFS= read -r library; do
    count=$((count + 1))
    unzip -p "$archive" "$library" > "$scratch/library.so"
    while IFS= read -r alignment; do
      if (( alignment < 16384 )); then
        printf '%s in %s has PT_LOAD alignment %s\n' "$library" "$archive" "$alignment" >&2
        exit 1
      fi
    done < <(readelf -lW "$scratch/library.so" | awk '$1 == "LOAD" {print $NF}')
    readelf -lW "$scratch/library.so" | awk '$1 == "LOAD" {found=1} END {exit !found}'
  done < <(unzip -Z1 "$archive" | awk '/(^|\/)(arm64-v8a|x86_64)\/[^/]+\.so$/')
done < <(find "$target" -type f \( -name '*.aab' -o -name '*.apk' \) -print0)
test "$count" -gt 0
echo "Verified $count 64-bit native libraries."
