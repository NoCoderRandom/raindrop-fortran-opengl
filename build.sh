#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR"

BUILD_DIR="build"
BUILD_TYPE="Release"
SEEN_DOUBLE_DASH=0
JOBS="$(command -v nproc >/dev/null 2>&1 && nproc || echo 2)"

usage() {
    cat <<USAGE
Usage:
  ./build.sh [release|debug] [clean]

Examples:
  ./build.sh
  ./build.sh debug
  ./build.sh clean
USAGE
}

for arg in "$@"; do
    if [ "$SEEN_DOUBLE_DASH" -eq 1 ]; then
        continue
    fi
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        release|Release|RELEASE) BUILD_TYPE="Release" ;;
        debug|Debug|DEBUG) BUILD_TYPE="Debug" ;;
        clean) rm -rf "$BUILD_DIR" ;;
        --) SEEN_DOUBLE_DASH=1 ;;
        *) echo "Unknown arg: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

cmake -S . -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE="$BUILD_TYPE"
cmake --build "$BUILD_DIR" --parallel "$JOBS"

echo
echo "Built $BUILD_TYPE -> $BUILD_DIR/raindrop"
