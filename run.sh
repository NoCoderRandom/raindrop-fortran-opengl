#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_SCRIPT="$ROOT_DIR/build.sh"
BIN="$ROOT_DIR/build/raindrop"
DEFAULT_CAPTURE_DIR="$ROOT_DIR/captures/frames"
DEFAULT_MOVIE_PATH="$ROOT_DIR/captures/raindrop.mp4"

usage() {
    cat <<USAGE
Usage:
  ./run.sh
  ./run.sh --capture [DIR] [--fps N] [--width N] [--height N]
  ./run.sh --movie [MP4] [--codec h264|x265] [--fps N] [--width N] [--height N]

Defaults:
  capture frames: $DEFAULT_CAPTURE_DIR
  movie file:     $DEFAULT_MOVIE_PATH
USAGE
}

absolute_path() {
    case "$1" in
        /*) printf '%s\n' "$1" ;;
        *) printf '%s/%s\n' "$ROOT_DIR" "$1" ;;
    esac
}

needs_rebuild() {
    if [ ! -x "$BIN" ]; then
        return 0
    fi
    if [ "$ROOT_DIR/CMakeLists.txt" -nt "$BIN" ]; then
        return 0
    fi
    if find "$ROOT_DIR/src" -type f -newer "$BIN" -print -quit | grep -q .; then
        return 0
    fi
    return 1
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    usage
    exit 0
fi

if needs_rebuild; then
    "$BUILD_SCRIPT"
fi

if [ ! -x "$BIN" ]; then
    echo "ERROR: $BIN was not built." >&2
    exit 1
fi

export MESA_D3D12_DEFAULT_ADAPTER_NAME="${MESA_D3D12_DEFAULT_ADAPTER_NAME:-NVIDIA}"
export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-0}"

MODE="interactive"
MOVIE_PATH="$DEFAULT_MOVIE_PATH"
CAPTURE_DIR="$DEFAULT_CAPTURE_DIR"
CAPTURE_FPS="60"
MOVIE_CODEC="h264"
PASS_ARGS=()

while [ "$#" -gt 0 ]; do
    case "$1" in
        --help|-h)
            usage
            exit 0
            ;;
        --movie)
            MODE="movie"
            if [ "$#" -gt 1 ] && [[ "$2" != --* ]]; then
                MOVIE_PATH="$(absolute_path "$2")"
                shift 2
            else
                shift
            fi
            ;;
        --capture)
            MODE="capture"
            if [ "$#" -gt 1 ] && [[ "$2" != --* ]]; then
                CAPTURE_DIR="$(absolute_path "$2")"
                shift 2
            else
                shift
            fi
            ;;
        --fps)
            if [ "$#" -lt 2 ]; then
                echo "ERROR: --fps requires a value." >&2
                usage >&2
                exit 1
            fi
            CAPTURE_FPS="$2"
            PASS_ARGS+=("$1" "$2")
            shift 2
            ;;
        --codec)
            if [ "$#" -lt 2 ]; then
                echo "ERROR: --codec requires h264 or x265." >&2
                usage >&2
                exit 1
            fi
            case "$2" in
                h264|x264) MOVIE_CODEC="h264" ;;
                h265|hevc|x265) MOVIE_CODEC="x265" ;;
                *)
                    echo "ERROR: unsupported codec '$2' (expected h264 or x265)." >&2
                    exit 1
                    ;;
            esac
            shift 2
            ;;
        --width|--height)
            if [ "$#" -lt 2 ]; then
                echo "ERROR: $1 requires a value." >&2
                usage >&2
                exit 1
            fi
            PASS_ARGS+=("$1" "$2")
            shift 2
            ;;
        *)
            PASS_ARGS+=("$1")
            shift
            ;;
    esac
done

cd "$ROOT_DIR/build"

if [ "$MODE" = "interactive" ]; then
    exec "$BIN" "${PASS_ARGS[@]}"
fi

if [ "$MODE" = "capture" ]; then
    mkdir -p "$CAPTURE_DIR"
    find "$CAPTURE_DIR" -maxdepth 1 -type f -name 'frame_*.png' -delete
    exec "$BIN" --capture "$CAPTURE_DIR" --once "${PASS_ARGS[@]}"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "ERROR: ffmpeg is required for --movie. Install ffmpeg or use --capture and encode manually." >&2
    exit 1
fi

"$BIN" --capture "$TMP_DIR" --once "${PASS_ARGS[@]}"

mkdir -p "$(dirname "$MOVIE_PATH")"
if [ "$MOVIE_CODEC" = "x265" ]; then
    ffmpeg -y \
        -framerate "$CAPTURE_FPS" \
        -i "$TMP_DIR/frame_%05d.png" \
        -c:v libx265 \
        -crf 22 \
        -preset medium \
        -pix_fmt yuv420p \
        -tag:v hvc1 \
        -movflags +faststart \
        "$MOVIE_PATH"
else
    ffmpeg -y \
        -framerate "$CAPTURE_FPS" \
        -i "$TMP_DIR/frame_%05d.png" \
        -c:v libx264 \
        -crf 18 \
        -preset medium \
        -pix_fmt yuv420p \
        -movflags +faststart \
        "$MOVIE_PATH"
fi

echo "Wrote $MOVIE_PATH"
