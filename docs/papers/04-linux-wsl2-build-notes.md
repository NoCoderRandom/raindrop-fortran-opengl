# Linux and WSL2 Build Notes

## Abstract

The project is developed for Linux-style environments and works well on Ubuntu and WSL2 Ubuntu when OpenGL/WSLg is configured correctly. This note explains the practical build path and the common graphics caveats.

## Minimal Build Path

```bash
./install_requirements.sh
./build.sh
./run.sh
```

The install script targets apt-based systems. It installs the compiler, CMake, GLFW, OpenGL/Mesa development headers, libpng, and ffmpeg.

## Verifying OpenGL

Run:

```bash
glxinfo -B
```

Look for:

```text
OpenGL renderer string: ...
Accelerated: yes
```

On WSL2, a healthy GPU path may report a D3D12-backed renderer. If it reports `llvmpipe`, OpenGL is falling back to CPU rendering.

## WSL2 D3D12 Check

On an NVIDIA laptop, this can help diagnose the accelerated Mesa path:

```bash
GALLIUM_DRIVER=d3d12 MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA glxinfo -B
```

If this reports an accelerated D3D12 renderer, WSL can see the GPU. If the application still fails to create a GLFW window under the forced environment, restart the WSL terminal or WSLg session and test again with a clean shell.

## Capture Performance

Capture mode writes PNG files with `glReadPixels`. That is simple and reliable, but it is not the fastest possible recording method.

Performance cost comes from:

- rendering the frame
- copying pixels from the framebuffer
- compressing PNG files
- encoding the movie afterward

For development review, use lower resolution:

```bash
./run.sh --capture /tmp/raindrop_test --width 640 --height 360 --fps 24
```

For final export, increase resolution:

```bash
./run.sh --capture captures/final_1080p --width 1920 --height 1080 --fps 60
```

## Encoding H.265

The latest preview movie was encoded with:

```bash
ffmpeg -y -framerate 24 -i captures/frames/frame_%05d.png \
  -c:v libx265 -crf 22 -preset medium -pix_fmt yuv420p \
  -tag:v hvc1 -movflags +faststart captures/raindrop-hevc.mp4
```

Use H.264 if compatibility is more important than file size. Use H.265 if you want smaller files and modern playback targets.

## Practical WSL2 Caveats

- WSLg graphics behavior can change after driver or Windows updates.
- A visible GPU in `nvidia-smi` does not guarantee OpenGL acceleration.
- `glxinfo -B` is the fastest sanity check.
- If GLFW initialization fails, test a clean terminal, then test `glxinfo -B`, then rebuild.
- Keep generated frames out of git; they can become large quickly.

