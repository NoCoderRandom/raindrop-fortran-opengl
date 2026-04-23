# System Architecture: A Small Cinematic Renderer in Modern Fortran and OpenGL

## Abstract

`raindrop` demonstrates a compact architecture for real-time graphics where Modern Fortran controls deterministic simulation and cinematic timing, while a small C layer owns OpenGL integration. The goal is not to build a game engine. The goal is to show a clear, teachable separation between numerical/story code and platform-specific rendering code.

## Design Principle

The project is divided by responsibility:

- **Fortran simulation layer**: timeline, camera, hero raindrop state, rain events, merge/split rules, ripple timing, and sprite generation.
- **C render bridge**: GLFW window creation, OpenGL state, shader loading, framebuffers, geometry upload, PNG capture.
- **GLSL shader layer**: storm background, hero drop shading, particle/rain rendering, puddle/ripple shading, and post-processing.

This allows Fortran code to remain close to the cinematic model while C handles the APIs that are most naturally exposed through C headers.

## Data Flow

Each frame follows this path:

1. `src/main.f90` advances time.
2. `src/sim/raindrop_story.f90` builds a `frame_params` struct and sprite array.
3. `src/render/render_bridge.f90` passes those C-compatible structs across ISO C bindings.
4. `src/render/renderer_gl.c` uploads uniforms and sprite instances.
5. GLSL shaders render the background, particles, hero mesh, title, and composite pass.

The key idea is that the renderer does not decide the story. It only draws the frame it is given.

## The Shared Frame Contract

The primary cross-language contract is in `src/sim/film_types.f90`:

```fortran
type, bind(C), public :: frame_params
    real(c_float) :: time = 0.0_c_float
    real(c_float) :: camera_x = 0.0_c_float
    real(c_float) :: camera_y = 0.0_c_float
    real(c_float) :: zoom = 0.0_c_float
    real(c_float) :: lightning = 0.0_c_float
    real(c_float) :: ripple_radius = 0.0_c_float
    real(c_float) :: hero_x = 0.0_c_float
    real(c_float) :: hero_y = 0.0_c_float
    real(c_float) :: hero_angle = 0.0_c_float
    real(c_float) :: hero_scale = 0.0_c_float
end type frame_params
```

`bind(C)` gives the type a C-compatible memory layout. That makes it practical to pass the full frame description to C without serializing text or inventing an intermediate format.

## Why This Architecture Works for Education

The project stays readable because it avoids hidden engine machinery. There are no scene graphs, asset import systems, or runtime scripting layers. A student can inspect a frame from three angles:

- the Fortran timeline that decides what should happen
- the C renderer that decides how to submit it
- the shader that decides how it looks

The same pattern can be reused for scientific visualization, small demos, teaching tools, and deterministic procedural films.

## Extension Points

The architecture is intentionally open-ended but small:

- add fields to `frame_params` for new global effects
- add new sprite kinds for new particle appearances
- add new GLSL passes when a visual effect needs screen-space information
- add new Fortran event functions for camera and timing changes

The project should stay disciplined: one new effect should usually require one new data field, one shader change, or one small story function, not a full engine rewrite.

