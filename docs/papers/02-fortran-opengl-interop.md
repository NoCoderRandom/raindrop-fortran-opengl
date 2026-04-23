# Modern Fortran to OpenGL Interop

## Abstract

OpenGL and GLFW are C APIs. Modern Fortran can still drive them cleanly by using `iso_c_binding` and a deliberately small C bridge. `raindrop` uses this approach so the Fortran side can focus on simulation and the C side can focus on the platform API.

## Why Use a C Bridge?

It is possible to bind large parts of OpenGL directly from Fortran, but that is not the simplest educational path. OpenGL has many pointer-heavy functions, extension loaders, and platform-specific details. A small C layer gives the project three advantages:

- simpler Fortran code
- direct access to standard GLFW/OpenGL headers
- a stable, narrow interface between story code and rendering code

The Fortran side only needs to know about a renderer handle and a few procedure calls.

## C-Compatible Types in Fortran

The shared structs use `bind(C)`:

```fortran
type, bind(C), public :: sprite_instance
    real(c_float) :: x = 0.0_c_float
    real(c_float) :: y = 0.0_c_float
    real(c_float) :: depth = 0.0_c_float
    real(c_float) :: angle = 0.0_c_float
    real(c_float) :: sx = 0.0_c_float
    real(c_float) :: sy = 0.0_c_float
    real(c_float) :: r = 0.0_c_float
    real(c_float) :: g = 0.0_c_float
    real(c_float) :: b = 0.0_c_float
    real(c_float) :: a = 0.0_c_float
end type sprite_instance
```

Important rules:

- Use `real(c_float)` when C expects `float`.
- Use `integer(c_int)` when C expects `int`.
- Avoid allocatable members inside `bind(C)` structs.
- Keep the same field order on the C side.

## Declaring the C Interface

`src/render/render_bridge.f90` declares C functions:

```fortran
interface
    function rd_renderer_create(width, height, capture_enabled, vsync_enabled, capture_dir) &
        bind(C, name="rd_renderer_create")
        import :: c_bool, c_char, c_int, c_ptr
        type(c_ptr) :: rd_renderer_create
        integer(c_int), value :: width
        integer(c_int), value :: height
        logical(c_bool), value :: capture_enabled
        logical(c_bool), value :: vsync_enabled
        character(kind=c_char), intent(in) :: capture_dir(*)
    end function rd_renderer_create
end interface
```

The `value` attribute matters: it tells Fortran to pass scalar values the way C expects, not by Fortran reference.

## Handling Strings

C expects null-terminated strings. Fortran fixed-length strings are not null-terminated by default, so the bridge converts them:

```fortran
subroutine to_c_path(src, dst)
    character(len=*), intent(in) :: src
    character(kind=c_char, len=*), intent(out) :: dst
    integer :: i
    integer :: n

    dst = c_null_char
    n = min(len_trim(src), len(dst) - 1)
    do i = 1, n
        dst(i:i) = src(i:i)
    end do
    dst(n + 1:n + 1) = c_null_char
end subroutine to_c_path
```

This is a common pattern when passing filenames, shader paths, or capture directories from Fortran to C.

## C Side: Matching the ABI

The C side defines compatible structs in `renderer_gl_internal.h`. The field order and types must match the Fortran `bind(C)` definitions. Once they match, OpenGL can use the sprite array directly as instanced vertex data.

Example idea:

```c
glBindBuffer(GL_ARRAY_BUFFER, geometry->instance_vbo);
glBufferSubData(
    GL_ARRAY_BUFFER,
    0,
    (GLsizeiptr)(count * sizeof(sprite_instance)),
    instances
);
```

No text parsing is needed. The Fortran-generated array becomes GPU instance data.

## Practical Lesson

The best Fortran/OpenGL boundary is small:

- Fortran computes what the frame means.
- C submits the frame.
- GLSL shades the frame.

This division gives Fortran a serious role in real-time graphics without forcing it to become a wrapper for every OpenGL function.

