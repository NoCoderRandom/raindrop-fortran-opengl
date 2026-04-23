# Raindrop

**Raindrop** is a compact cinematic short built with Modern Fortran and OpenGL. It follows one hero raindrop through a storm: formation, turbulent descent, merge and split events, impact into a puddle, an expanding ripple, and a final title fade.

The project is designed as both a visual showcase and an educational codebase for using Modern Fortran with a small C/OpenGL render bridge.

## Preview

[Watch the latest HEVC/H.265 MP4](media/raindrop-latest-hevc.mp4)

| Hero Descent | Storm Chase | Puddle Impact |
| --- | --- | --- |
| ![Hero raindrop descending through rain](media/screenshots/hero-descent.png) | ![Raindrop moving through a storm field](media/screenshots/storm-chase.png) | ![Final puddle impact and ripple](media/screenshots/puddle-impact.png) |

## Why This Project Exists

Modern Fortran is strong at deterministic simulation, numerics, and structured scientific code. OpenGL is still a direct and practical way to learn real-time rendering. This project joins them deliberately:

- Fortran owns the cinematic timeline, camera, hero motion, event rules, and frame parameters.
- C owns GLFW, OpenGL state, shader compilation, framebuffers, geometry, PNG capture, and video export plumbing.
- GLSL owns the visual look: storm background, rain sprites, hero droplet shading, puddle/ripple, and post-processing.

The result is intentionally small enough to study, modify, and explain.

## Features

- Deterministic 14 second storm-to-impact film
- Hero raindrop with stable orientation, slow side-to-side drift, highlight, tail, merge pulses, and split droplets
- Layered rain, parallax, fog, lightning, puddle impact, ripple, splash, title fade, and restrained color polish
- Easy Linux/WSL2 scripts for install, build, run, PNG capture, and MP4 export
- No engine dependency
- Educational technical notes with code examples

## Tech Stack

- Modern Fortran, built as Fortran 2018 for current `gfortran` compatibility
- C11 render bridge
- OpenGL 3.3/4.1 core profile
- GLFW
- GLSL
- libpng
- ffmpeg
- CMake

## Quick Start

On Ubuntu, Debian, or WSL2 Ubuntu:

```bash
./install_requirements.sh
./build.sh
./run.sh
```

Press `Esc` to close the interactive window.

## Install Dependencies

```bash
./install_requirements.sh
```

The script installs:

- `gfortran`
- `cmake`
- `build-essential`
- `pkg-config`
- GLFW development files
- OpenGL/Mesa development files
- `libpng`
- `ffmpeg`
- `mesa-utils`

For WSL2, install current Windows NVIDIA/AMD/Intel graphics drivers and use a recent WSLg-enabled Windows build.

## Build

```bash
./build.sh
```

Useful variants:

```bash
./build.sh debug
./build.sh clean
./build.sh --help
```

The executable is written to:

```text
build/raindrop
```

## Run

```bash
./run.sh
```

Optional resolution and frame-rate settings:

```bash
./run.sh --width 1280 --height 720 --fps 60
```

## Capture Frames

```bash
./run.sh --capture
```

Default output:

```text
captures/frames/frame_00000.png
captures/frames/frame_00001.png
...
```

Custom capture:

```bash
./run.sh --capture captures/vertical_720p --width 720 --height 1280 --fps 60
```

Capture mode renders the full film once, disables vsync, and replaces old `frame_*.png` files in the target folder before recording.

## Export Video

Default H.264 export:

```bash
./run.sh --movie
```

Default output:

```text
captures/raindrop.mp4
```

Custom H.264 output:

```bash
./run.sh --movie captures/raindrop_1080p.mp4 --width 1920 --height 1080 --fps 60
```

H.265/HEVC output:

```bash
./run.sh --movie captures/raindrop-hevc.mp4 --codec x265 --width 1280 --height 720 --fps 24
```

## Educational Papers

The `docs/papers/` folder contains focused technical notes:

- [System Architecture](docs/papers/01-system-architecture.md)
- [Modern Fortran to OpenGL Interop](docs/papers/02-fortran-opengl-interop.md)
- [Rendering Pipeline and Shaders](docs/papers/03-rendering-pipeline.md)
- [Linux and WSL2 Build Notes](docs/papers/04-linux-wsl2-build-notes.md)
- [Cinematic Timing and Simulation Rules](docs/papers/05-cinematic-timing.md)

These documents are written for readers who know Fortran or graphics basics and want to understand how a small real-time renderer can be assembled without turning the project into a large engine.

## Project Layout

```text
src/core/      CLI parsing and math helpers
src/sim/       Fortran film state, event timing, and sprite generation
src/render/    ISO C binding layer plus GLFW/OpenGL renderer
shaders/       GLSL atmosphere, particle, hero, and post-process passes
docs/papers/   Educational technical notes
media/         README screenshots and latest preview movie
build.sh       Configure and compile
run.sh         Run, capture PNGs, or export MP4
```

Generated outputs live under `build/` and `captures/`; both are ignored by git.

## WSL2 Notes

Check your OpenGL renderer:

```bash
glxinfo -B
```

If it reports `llvmpipe`, rendering is CPU based. WSLg can often expose GPU acceleration through Mesa D3D12:

```bash
GALLIUM_DRIVER=d3d12 MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA glxinfo -B
```

If GLFW fails to initialize after changing GL environment variables, restart the WSL terminal or WSLg session and retry with a clean environment.

## Known Limitations

- No audio track yet.
- The hero droplet is procedural shading, not a fluid simulation.
- Capture writes PNG frames before video encoding, which is robust but uses disk space at high resolution.
- The project is a deterministic cinematic short, not an interactive editor.

## Privacy and Repository Hygiene

The repository is prepared to avoid local/private artifacts:

- no `.codex` or AI memory files are tracked
- no build directory is tracked
- no generated capture frames are tracked
- only the latest curated preview movie is kept under `media/`
