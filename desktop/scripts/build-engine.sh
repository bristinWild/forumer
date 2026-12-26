#!/usr/bin/env bash
# Builds the Forumer engine (forumer_core as a Node addon) for this computer.
#
# The addon's sources are forumer-mobile's native/ folder, which holds its own
# copy of lib/forumer_core. They are read from a checkout of forumer-mobile
# (FORUMER_MOBILE, default ../../forumer-mobile); output goes to
# desktop/build/forumer_engine.node.
#
# Needs: cmake, a C++20 compiler, Node (for its headers), libsodium and
# nlohmann-json. On a Mac: brew install cmake libsodium nlohmann-json
#
# Without a Logos Storage library (npm run build:storage) the engine runs without pictures and video.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
mobile="${FORUMER_MOBILE:-$here/../../forumer-mobile}"
if [[ ! -f "$mobile/native/CMakeLists.txt" ]]; then
  echo "forumer-mobile not found at $mobile." >&2
  echo "Clone it next to this repository, or set FORUMER_MOBILE to its path." >&2
  exit 1
fi
mobile="$(cd "$mobile" && pwd)"

node_include="$(node -p 'require("path").join(require("path").dirname(require("path").dirname(process.execPath)), "include", "node")')"
if [[ ! -f "$node_include/node_api.h" ]]; then
  echo "Node headers not found at $node_include." >&2
  exit 1
fi

args=(-DCMAKE_BUILD_TYPE=Release "-DNODE_INCLUDE=$node_include")

if [[ "$(uname -s)" == "Darwin" ]]; then
  # A Node addon takes its napi_* symbols from the node binary at load time.
  args+=("-DCMAKE_SHARED_LINKER_FLAGS=-undefined dynamic_lookup")
  if command -v brew >/dev/null 2>&1; then
    prefix="$(brew --prefix)"
    args+=("-DCMAKE_PREFIX_PATH=$prefix")
    # Link libsodium statically when Homebrew has the archive, so the addon does
    # not depend on a Homebrew path at run time.
    sodium="$(brew --prefix libsodium 2>/dev/null || true)"
    if [[ -n "$sodium" && -f "$sodium/lib/libsodium.a" ]]; then
      args+=("-DSODIUM_LIBRARY=$sodium/lib/libsodium.a" "-DSODIUM_INCLUDE_DIR=$sodium/include")
    fi
  fi
fi

# The Logos Storage node, when `npm run build:storage` has built it (or
# FORUMER_STORAGE_LIB names one): pictures and videos switch on. Without it the
# engine runs and says this build has no storage node.
storage="${FORUMER_STORAGE_LIB:-$here/build/libstorage.dylib}"
mkdir -p "$here/build"
if [[ -f "$storage" ]]; then
  [[ "$(cd "$(dirname "$storage")" && pwd)" == "$here/build" ]] || cp "$storage" "$here/build/"
  storage="$here/build/$(basename "$storage")"
  args+=("-DFORUMER_STORAGE_LIB=$storage")
  echo "Linking the engine with Logos Storage: $storage"
else
  args+=("-DFORUMER_STORAGE_LIB=")
  echo "No Logos Storage library: the engine will run without pictures and videos."
fi

# Anything else cmake needs, for example -DCMAKE_PREFIX_PATH=/some/prefix.
# shellcheck disable=SC2206
extra=(${FORUMER_CMAKE_ARGS:-})

work="$here/build/engine-cmake"
# ${extra[@]+...} because the bash that ships with macOS (3.2) treats an empty array as unset under set -u.
cmake -S "$mobile/native" -B "$work" "${args[@]}" ${extra[@]+"${extra[@]}"}
cmake --build "$work" --config Release -j 4
cp "$work/forumer_engine.node" "$here/build/forumer_engine.node"
echo "Engine written to $here/build/forumer_engine.node"
