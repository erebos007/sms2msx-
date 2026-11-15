#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SDL3_VERSION=${SDL3_VERSION:-3.4.20}
SDL3_TAG="release-${SDL3_VERSION}"
SDL3_COMMIT="f00dc919ca35b9756316e86c4777392de442f9b2"
SDL3_HOME="${SDL3_HOME:-$ROOT/.tools/sdl3-${SDL3_VERSION}}"
BUILD_ROOT="${SMS2MSX_BUILD_ROOT:-$ROOT/.tools/build}"
SOURCE_DIR="$BUILD_ROOT/SDL-${SDL3_TAG}"
BUILD_DIR="$SOURCE_DIR/build"

mkdir -p "$BUILD_ROOT" "$SDL3_HOME"
if [ ! -f "$SDL3_HOME/lib/libSDL3.so.0" ]; then
  command -v cmake >/dev/null 2>&1 || { echo "cmake is required to build SDL3" >&2; exit 1; }
  command -v git >/dev/null 2>&1 || { echo "git is required to fetch SDL3" >&2; exit 1; }
  if [ ! -d "$SOURCE_DIR/.git" ]; then
    rm -rf "$SOURCE_DIR"
    git clone --depth 1 --branch "$SDL3_TAG" https://github.com/libsdl-org/SDL.git "$SOURCE_DIR"
  fi
  ACTUAL_COMMIT=$(git -C "$SOURCE_DIR" rev-parse HEAD)
  [ "$ACTUAL_COMMIT" = "$SDL3_COMMIT" ] || { echo "SDL3 source commit mismatch: $ACTUAL_COMMIT" >&2; exit 1; }
  cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$SDL3_HOME" \
    -DSDL_SHARED=ON -DSDL_STATIC=OFF \
    -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF
  cmake --build "$BUILD_DIR" --parallel "$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
  cmake --install "$BUILD_DIR"
fi

test -f "$SDL3_HOME/lib/libSDL3.so.0"
printf 'SDL3_HOME=%s\n' "$SDL3_HOME"
