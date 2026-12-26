#!/usr/bin/env bash
# Builds the Logos Storage node for a Mac: desktop/build/libstorage.dylib.
#
# Same source, pin and patches as forumer-mobile's native/storage/build-libstorage.sh
# (logos-storage-nim v0.6.0, the version Basecamp's storage_module v3.1.0 runs,
# from Vaclav Pavlin's fork), built for this computer instead of Android. The pin
# is read from that script, so the two cannot drift apart.
#
# Run `npm run build:engine` afterwards: it links the engine against this library,
# and pictures and videos switch on.
#
# Needs: git, patch, Xcode command line tools, and Nim 2.2.14 or a later 2.2.x
# (built from source into the cache folder if it is not installed).
# Takes 10 to 20 minutes the first time and about 2 GB of memory.
#
# Environment (all optional):
#   FORUMER_MOBILE  forumer-mobile checkout (default ../../forumer-mobile)
#   CACHE           where sources and Nim go (default ~/.cache/forumer-storage,
#                   shared with the phone's build; each keeps its own Nim cache)
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This script builds for macOS only." >&2
  exit 1
fi

here="$(cd "$(dirname "$0")/.." && pwd)"
mobile="${FORUMER_MOBILE:-$here/../../forumer-mobile}"
phone_script="$mobile/native/storage/build-libstorage.sh"
if [[ ! -f "$phone_script" ]]; then
  echo "forumer-mobile not found at $mobile." >&2
  echo "Clone it next to this repository, or set FORUMER_MOBILE to its path." >&2
  exit 1
fi
mobile="$(cd "$mobile" && pwd)"
phone_script="$mobile/native/storage/build-libstorage.sh"

REPO_URL=https://github.com/vpavlin/nim-codex.git
REF="$(sed -n 's/^REF=\([0-9a-f]\{40\}\).*/\1/p' "$phone_script" | head -1)"
NIM_TAG=v2.2.14
if [[ -z "$REF" ]]; then
  echo "Could not read the pinned commit from $phone_script" >&2
  exit 1
fi
CACHE="${CACHE:-$HOME/.cache/forumer-storage}"
SRC="$CACHE/logos-storage-nim"

say() { printf '\n== %s\n' "$*"; }

# ── Nim ──────────────────────────────────────────────────────────────────────
nim_ok() {
  command -v nim >/dev/null 2>&1 || return 1
  local v
  v=$(nim -v 2>/dev/null | head -1 | sed -E 's/.*Version ([0-9.]+).*/\1/')
  [ "$(printf '%s\n2.2.14\n' "$v" | sort -V | head -1)" = "2.2.14" ] && [ "${v%.*}" = "2.2" ]
}
if [ -x "$CACHE/nim/bin/nim" ]; then export PATH="$CACHE/nim/bin:$PATH"; fi
if ! nim_ok; then
  say "Building Nim $NIM_TAG (once)"
  mkdir -p "$CACHE"
  rm -rf "$CACHE/nim"
  git clone --quiet --depth 1 --branch "$NIM_TAG" https://github.com/nim-lang/Nim.git "$CACHE/nim"
  (cd "$CACHE/nim" && sh build_all.sh)
  export PATH="$CACHE/nim/bin:$PATH"
fi
nim_ok || { echo "Nim 2.2.14 or a later 2.2.x is needed" >&2; exit 1; }
say "$(nim -v | head -1)"

# ── Source at the pinned commit ──────────────────────────────────────────────
mkdir -p "$CACHE"
if [ ! -d "$SRC/.git" ]; then
  git clone --quiet "$REPO_URL" "$SRC"
fi
if ! git -C "$SRC" cat-file -e "$REF^{commit}" 2>/dev/null; then
  git -C "$SRC" fetch --quiet "$REPO_URL"
fi
git -C "$SRC" checkout --quiet --force --detach "$REF"
say "logos-storage-nim $(git -C "$SRC" rev-parse --short HEAD)"

# ── Dependencies (nimbledeps/) and patches ───────────────────────────────────
if [ ! -f "$SRC/nimble.paths" ]; then
  say "Fetching dependencies"
  (cd "$SRC" && nimble setup -l)
fi
for p in "$mobile"/native/storage/patches/libp2p/*.patch; do
  [ -f "$p" ] || continue
  dir=$(ls -d "$SRC"/nimbledeps/pkgs2/libp2p-* | head -1)
  if patch -p1 -d "$dir" --dry-run --forward --silent < "$p" >/dev/null 2>&1; then
    patch -p1 -d "$dir" --forward --silent < "$p"; echo "applied  $(basename "$p")"
  elif patch -p1 -d "$dir" --dry-run --reverse --silent < "$p" >/dev/null 2>&1; then
    echo "present  $(basename "$p")"
  else
    echo "patch does not apply: $(basename "$p")" >&2; exit 1
  fi
done

# ── Build ────────────────────────────────────────────────────────────────────
# Its own Nim cache folder, so the phone's Android build and this one never mix.
# install_name @loader_path: the engine finds the library beside itself.
say "Building libstorage.dylib (5 to 15 minutes)"
BUILD="$SRC/build/macos"
mkdir -p "$BUILD"
(cd "$SRC" && nim c --out:"$BUILD/libstorage.dylib" --nimcache:"$BUILD/nimcache" \
  --threads:on --app:lib --opt:size --noMain --mm:refc --header --d:metrics \
  --nimMainPrefix:libstorage -d:noSignalHandler -d:release \
  -d:chronicles_runtime_filtering -d:chronicles_log_level=ERROR "-d:chronicles_sinks=textlines[dynamic]" \
  -d:ffiGenBindings -d:targetLang=c -d:ffiOutputDir=generated -d:ffiSrcPath=../libstorage.nim \
  -d:disableMarchNative -d:disable_libbacktrace --hints:off \
  "--passL:-Wl,-install_name,@loader_path/libstorage.dylib" \
  library/libstorage.nim)

mkdir -p "$here/build"
cp "$BUILD/libstorage.dylib" "$here/build/libstorage.dylib"
codesign --force --sign - "$here/build/libstorage.dylib" >/dev/null 2>&1 || true

# The C header the engine compiles against comes from the same build; the copy
# in forumer-mobile's native/storage/include must match it.
if ! diff -q "$SRC/library/generated/storage.h" "$mobile/native/storage/include/storage.h" >/dev/null 2>&1; then
  echo "warning: the generated storage.h differs from forumer-mobile's native/storage/include/storage.h" >&2
fi

say "Done: $here/build/libstorage.dylib ($(du -h "$here/build/libstorage.dylib" | cut -f1)). Now run: npm run build:engine"
