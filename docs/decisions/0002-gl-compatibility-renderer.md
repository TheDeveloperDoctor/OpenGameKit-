# ADR 0002: Use the GL Compatibility renderer

- **Status:** accepted
- **Date:** 2026-12-20

## Context

Godot 4 has three renderers:

- **Forward+**: Vulkan, Direct3D 12 or Metal. Aimed at desktop.
- **Mobile**: also Vulkan, Direct3D 12 or Metal, tuned for phones.
- **Compatibility**: OpenGL 3.3, OpenGL ES 3.0 and WebGL 2.

OpenGameKit targets solo developers and small studios, many of them in emerging economies. Their
players often use low-cost Android phones, and the developers themselves often work on older
laptops. FOLDBACK and the starter template are 2D games.

## Decision

Projects use the **Compatibility** renderer on every platform. In `project.godot`:

```ini
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
```

`ogk init` writes the same settings into new projects.

## Reasons

1. **Web export.** When this decision was made, Godot's web export supported only the Compatibility
   renderer (WebGL 2). The browser is the
   cheapest way to share a game (no store fees, no install), and FOLDBACK's web build is verified
   working. See [platforms.md](../platforms.md#web).
2. **Low-end Android.** Many cheap or older Android phones have weak or buggy Vulkan drivers, or no
   Vulkan at all. OpenGL ES 3.0 is far more widely supported. Choosing Mobile would exclude some of
   the players this project most wants to reach.
3. **It is a 2D game.** FOLDBACK draws flat shapes with `_draw()` (`draw_rect`,
   `draw_colored_polygon`, `draw_arc`), plus `CPUParticles2D` and `Line2D`. It does not need the
   advanced lighting, effects or compute features that make Forward+ and Mobile worthwhile.
4. **One renderer everywhere.** Desktop, web and phones all render through the same path. What you
   see in the editor is what web and Android players see.
5. **Older development machines.** The editor uses the project's renderer, so it runs on integrated
   GPUs without Vulkan support.

## Consequences

- 3D-heavy features available only in Forward+ or Mobile cannot be used without changing this
  setting. OpenGameKit has no 3D systems today (see [ROADMAP.md](../../ROADMAP.md)).
- FOLDBACK uses `CPUParticles2D` rather than `GPUParticles2D`, and its effects are pooled
  (`FoldbackFxLayer`).
- Textures should be compressed for mobile. ETC2/ASTC import is turned on.
- The renderer choice has not been benchmarked on devices yet. `ogk benchmark` measures CPU time
  headless only (see [benchmarks.md](../benchmarks.md)).

## Alternatives considered

- **Mobile renderer:** better suited to 3D on modern phones, but it rules out web export and some
  low-end Android devices.
- **Forward+ on desktop and Compatibility on mobile and web:** possible with
  per-platform overrides, but the game would then look and perform differently on each platform,
  and that would need testing on each. Rejected for a small team.
