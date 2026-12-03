# Prototype report

## Verified

Godot 4.6.2 loaded and ran the main scene headlessly. The automated checks in `tests/run_tests.gd` passed: target reaches the goal height in an isolated reel test, length bounds hold, connectivity joins and splits, and a basic wall contact points outward. `tests/level_check.gd` ran the actual three-rope initial level for five simulated seconds while reeling the target rope: the target overlapped the goal continuously for 4.117 seconds, exceeding the 0.2-second requirement. This is an automated physics playthrough, not a visual or human playtest of the interface.

The full-level headless physics loop took approximately 3.35 seconds for five simulated seconds on the available machine after tuning to six iterations and 15 px maximum nominal segment spacing. This is a rough single run, not a frame-rate benchmark; rendering and other machines may change the result.

## Incomplete and known limitations

- Collision detection is discrete, not swept or continuous. Rope-wall contacts sample segment endpoints and midpoints, and fast segments, thin obstacles, or moving objects can tunnel. Rope/object and rope/rope contacts use segment closest points but do not have continuous collision detection. The requested robust no-tunneling behavior is **not met**.
- Reeling changes the rest lengths of a fixed set of particles and adjusts their inverse masses; it does not insert/remove material or properly conserve momentum as material enters or leaves. It is an approximation, not a physical winch. High-load speed reduction uses a smoothed constraint-correction estimate, not a guaranteed maximum winch force. Stalling and obstacle non-penetration are not guaranteed.
- The solver uses unilateral position-based distance constraints, not a full XPBD multiplier/compliance formulation. Tension is an approximate peak correction and may be noisy or depend on iteration count. Ropes can stretch under load, and positional contacts can inject or remove energy. Contacts have no explicit friction, but positional corrections can still create apparent friction.
- Network recomputation and rope/rope overlap suppression on a split are present. Suppression is rope-pair-wide and has not been validated for all tangled configurations; newly separated rope/object overlaps are not suppressed. Explosive corrections after every possible split are therefore not ruled out.
- The interactive test scenes are starting setups, not validated acceptance tests. Hanging, ball-on-rope, rope crossing, pillar, splitting and stall behavior have not been systematically verified. The elastic scene is a placeholder; elastic, breakable, rigid-link and special-object/environment mechanics are not implemented. The B key exposes a manual connection break only for the splitting scene.
- The prototype level has a simple direct solution; broader puzzle difficulty, input usability, mobile compatibility, stability under extreme loads, and the 60 FPS target have not been established by a visual playtest or comprehensive profiling.
