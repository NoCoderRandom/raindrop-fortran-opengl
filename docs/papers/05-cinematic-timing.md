# Cinematic Timing and Simulation Rules

## Abstract

The film is deterministic. There is no physics engine. Instead, the short is built from timeline functions, eased motion, deterministic pseudo-random seeds, and shader-controlled visual effects. This makes the result stable, inspectable, and easy to tune.

## Timeline Constants

The story layer defines the major beats:

```fortran
real(c_float), parameter :: formation_end_t = 2.2_c_float
real(c_float), parameter :: impact_t = 10.9_c_float
real(c_float), parameter :: film_end_t = 14.0_c_float
```

These constants are small but important. They let the rest of the code express events relative to formation, falling, impact, and fade.

## Easing Instead of Hard Cuts

The project uses `smoothstepf` for readable transitions:

```fortran
fall_blend = smoothstepf(formation_end_t - 0.2_c_float, impact_t - 0.8_c_float, t)
impact_blend = smoothstepf(impact_t - 0.85_c_float, impact_t + 0.25_c_float, t)
```

This keeps camera movement, fog, zoom, and impact effects from changing abruptly.

## Hero Motion

The hero raindrop uses a staged path:

- formation near the top of frame
- slow side-to-side drift during descent
- reduced wind influence before impact
- disappearance into the puddle at impact

The current hero orientation is deliberately stable. It no longer rotates directly with velocity. This avoids the unnatural appearance of the droplet spinning around its own axis.

## Merge Rules

Merge events are explicitly timed. Each event:

1. spawns a small droplet from alternating sides
2. guides it toward the hero
3. adds a brief highlight pulse
4. permanently increases hero size slightly

The event arrays live near the top of `src/sim/raindrop_story.f90`, which makes them easy to tune without searching through shader code.

## Split Rules

Split events are also explicit. They happen during turbulent sections, spawn only a few small droplets, and fade quickly. The intent is to imply shear and airflow without cluttering the hero silhouette.

## Why Deterministic Pseudo-Randomness?

The rain field uses deterministic hash functions. This gives the appearance of variation while keeping every export reproducible.

```fortran
pure real(c_float) function hash01(i)
    integer, intent(in) :: i
    hash01 = fractf(sin(real(i, c_float) * 12.9898_c_float) * 43758.546875_c_float)
end function hash01
```

This is not cryptographic randomness. It is a lightweight visual seed generator.

## Artistic Rule

The hero must remain readable. Every effect is subordinate to that rule:

- rain layers are sorted by depth
- merge/split events are capped
- trail opacity is kept lower than the hero
- the hero uses a denser shader than the surrounding rain
- the final descent reduces wind influence before impact

This is the main lesson of the project: small procedural systems need editorial constraints. Without them, deterministic effects can still look noisy.

