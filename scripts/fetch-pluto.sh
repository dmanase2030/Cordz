#!/usr/bin/env bash
# Fetches the pinned Pluto source Cordz compiles for astral plugin support.
#
# Pluto (https://github.com/PlutoLang/Pluto) is MIT-licensed; astral plugins
# are Pluto files (a Lua 5.5 superset: fn, !=, string interpolation), so
# plain Lua cannot parse them. The tarball is pinned by version AND sha256,
# verified before anything is extracted, and lands in tweak/vendor/pluto
# (gitignored) so megabytes of interpreter source never enter this repo.
set -euo pipefail

PLUTO_VERSION="0.14.0"
PLUTO_SHA256="228d0f7bd520c859db2d700212d2ba344cf849277efefb0c086195127775c0e0"
PLUTO_URL="https://github.com/PlutoLang/Pluto/archive/refs/tags/${PLUTO_VERSION}.tar.gz"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/tweak/vendor/pluto"
MARKER="$DEST/.cordz-pluto-version"

if [ -f "$MARKER" ] && [ "$(cat "$MARKER")" = "$PLUTO_VERSION" ] && [ -f "$DEST/src/lua.h" ]; then
  echo "Pluto $PLUTO_VERSION already fetched"
  exit 0
fi

mkdir -p "$ROOT/tweak/vendor"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "==> fetching Pluto $PLUTO_VERSION"
curl -fsSL --retry 3 -o "$TMP/pluto.tar.gz" "$PLUTO_URL"

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL="$(sha256sum "$TMP/pluto.tar.gz" | awk '{print $1}')"
else
  ACTUAL="$(shasum -a 256 "$TMP/pluto.tar.gz" | awk '{print $1}')"
fi
if [ "$ACTUAL" != "$PLUTO_SHA256" ]; then
  echo "Pluto checksum mismatch: got $ACTUAL, expected $PLUTO_SHA256" >&2
  echo "Refusing to build against unverified source." >&2
  exit 1
fi

rm -rf "$DEST"
mkdir -p "$DEST"
tar -xzf "$TMP/pluto.tar.gz" -C "$TMP"
cp -R "$TMP/Pluto-${PLUTO_VERSION}/." "$DEST/"
printf '%s' "$PLUTO_VERSION" > "$MARKER"
echo "==> Pluto $PLUTO_VERSION ready in tweak/vendor/pluto (MIT, see its LICENSE)"
