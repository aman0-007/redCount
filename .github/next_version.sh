#!/usr/bin/env bash
# Prints the version of the next release: the one in pubspec.yaml, or if that is
# already released, the next free number after it. Reads the tags from stdin.
set -euo pipefail

version=$(sed -nE 's/^version: *([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' "$1")
series=${version%.*}
patch=${version##*.}
last=$(sed -nE "s#.*refs/tags/v${series//./\\.}\.([0-9]+)\$#\1#p" | sort -n | tail -1)
if [ -n "$last" ] && [ "$last" -ge "$patch" ]; then
  patch=$((last + 1))
fi
echo "$series.$patch"
