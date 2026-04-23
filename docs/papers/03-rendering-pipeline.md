# Rendering Pipeline and Shader Design

## Abstract

`raindrop` uses a small multi-pass renderer: a procedural storm background, instanced sprite particles, a procedural hero raindrop mesh, a title overlay, and a final composite pass. The pipeline is intentionally modest so the code remains teachable.

## Frame Order

The renderer draws in this order:

1. background shader: sky, storm clouds, fog, puddle, ripple
2. sorted particle sprites: rain, merge droplets, split droplets, splash
3. hero mesh shader: main raindrop
4. title sprites
5. composite shader: bloom, color shaping, vignette, grain

This is enough to create depth and atmosphere without a full deferred renderer.

## Instanced Particle Sprites

For rain, droplets, splashes, and title pixels, the renderer uses instanced quads. Each instance carries position, depth, angle, scale, color, alpha, and effect parameters.

On the C side, one vertex attribute points into the instance struct:

```c
glEnableVertexAttribArray(0);
glVertexAttribPointer(
    0,
    4,
    GL_FLOAT,
    GL_FALSE,
    sizeof(sprite_instance),
    (void *)offsetof(sprite_instance, x)
);
glVertexAttribDivisor(0, 1);
```

`glVertexAttribDivisor(0, 1)` means the attribute advances once per instance, not once per vertex.

## Procedural Hero Droplet

The hero raindrop is not a model file. It is a simple mesh shaded procedurally. The vertex shader places the local quad in world space:

```glsl
vec2 shapedPosition = vec2(
    a_position.x * widthScale,
    a_position.y * tailStretch
);
vec2 world = u_hero_pos + rot * (shapedPosition * u_hero_scale);
```

The fragment shader then creates the teardrop silhouette, curved highlights, rim light, and internal glow. This keeps the asset pipeline simple: the droplet is code, not imported geometry.

## Background and Ripple

The background shader is procedural. It uses layered noise for storm clouds and fog. The puddle is a screen-space/world-space band with a radial ripple:

```glsl
vec2 rippleUV = world_to_uv(u_ripple_center);
float rippleDist = length(vec2((uv.x - rippleUV.x) * aspect, uv.y - rippleUV.y));
float ripple = exp(-pow((rippleDist - u_ripple_radius) / max(u_ripple_thickness, 0.001), 2.0) * 14.0);
color += vec3(0.16, 0.20, 0.26) * ripple * u_ripple_alpha * puddleBand;
```

The ripple is not a physical simulation. It is an elegant visual approximation controlled by the Fortran timeline.

## Composite Pass

The final composite pass applies restrained polish:

- small highlight bloom
- subtle color grade
- storm veil
- lightning bloom
- vignette
- fine grain

The goal is not to hide the render. The goal is to make the film feel cohesive.

## Why Not a Larger Engine?

A larger engine would add many systems that are irrelevant to the educational goal. This renderer deliberately avoids:

- scene graph complexity
- material systems
- asset import
- skeletal animation
- editor tooling

For a short deterministic film, a direct pipeline is easier to study and easier to modify.

