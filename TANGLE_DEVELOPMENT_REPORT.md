# Tangle Development Report

## A. Implementation summary

The existing particle rope solver and controls were retained. A JSON level format and loader now create bodies, ropes, obstacles, circular goals, hints, fans, gravity zones, buoyancy, rails, and rigid links. A menu lists unlocked levels and completion states; completing a level unlocks the next, replay is supported, and progress is saved locally. Restart and Levels buttons were added, along with target rings, circular goals, hints, a pause overlay, and completion text. Space, R, Escape, W/S and arrow controls remain; M returns to the menu and N advances after completion. There is no transition animation.

The following additions are experimental, not full production physics:

- **Fans:** rectangular regions apply a configurable force to circles and rope particles using inverse mass, with acceleration capped at 1,500 px/s² per fan to limit instability. They are drawn as blue regions.
- **Gravity zones:** rectangular regions override gravity for circles and rope particles; the last matching zone wins. Direction and magnitude are configurable, including zero. They are drawn in purple.
- **Buoyancy:** a configurable upward force in kg·px/s² is divided by body mass and added to gravity. A buoyant body can pull a connected passenger.
- **Sliders:** a body is projected onto a finite line segment each solver iteration, including after contact resolution. It can be attached to ropes. Horizontal and vertical tracks are supported; the same projection also accepts other straight tracks. Contacts competing with a rail may still penetrate.
- **Rigid links:** a bilateral endpoint distance constraint transmits compression and tension and joins the network graph. Links are not reelable; they are drawn as thicker lavender lines. The link itself has no collision shape.
- **Network index fix:** adding an unconnected object after a rope now assigns it a component immediately, fixing an out-of-range error in the ball-on-rope setup.

### Levels and scripted solutions

These are the ten implemented layouts, in selection order. Each starts outside its goal and passed the automated input sequence in `tests/levels_check.gd`. The names are design labels; mechanics are not necessarily required to achieve the tested solution. None has had a human playtest.

| # | Level | Objective and tested solution |
|---|---|---|
| 1 | First Tug | Lift the target; reel its rope inward. |
| 2 | Swing | Bring the swinging target to a side goal; reel its rope inward. The test does not prove that building momentum is necessary. |
| 3 | Two Strings | Lift the target between anchors; alternate reeling the two ropes. |
| 4 | Passenger | Lift a target connected beneath a carrier; reel the carrier's upper rope. |
| 5 | Around the Wall | Lift the target next to a ledge; reel inward. The tested path does not require wrapping around the wall. |
| 6 | Updraft | Lift the target in an upward fan region; reel inward. |
| 7 | Float | Lift the target with a buoyant carrier and connecting rope; reel the carrier's rope. |
| 8 | Sideways | Bring the target into a side goal in horizontal gravity; reel inward. |
| 9 | On Rails | Lift a target constrained to a vertical rail; reel inward. |
| 10 | Push and Pull | Lift a target using a rigid link connected to a carrier; reel the carrier's rope. The test verifies pulling in this level, not a pushing puzzle. |

These are introductory layouts rather than the requested four complete groups. The remaining named levels, including Counterweight, Round and Round, Moving Target, The Machine, Stretch, Snap, The Hammock, Divide and Conquer and Tangle, are not implemented. There is no proven weaving puzzle. The current levels do not establish the requested depth or balance of a finished puzzle game.

### Achievements

Ten names and IDs are defined in `scripts/progress.gd`. Event checks are wired for First Tug, Getting the Hang of It, Under Pressure, Well, That Didn't Work, Professional Overthinker, NO NO NO NO YES (speed threshold 350 px/s), and Untangled. Untangled requires 20 distinct completions and cannot currently be reached. Stall uses the solver's approximate load and excludes the minimum-length stop; the ten-minute timer counts unpaused simulation time since restart. The first-completion award was tested; the other event thresholds were not exercised end to end. Snap!, Divorce, and The Floor Is String have definitions only and cannot unlock. No achievement notification or list UI is implemented. No definition-only award is triggered automatically.

## B. Completion status

- **Complete (within the tested scope):** local JSON save/reload and sequential unlock logic; first-level win and reset flow; basic force calculations; rail projection; rigid-link compression and extension; ten deterministic scripted goal completions.
- **Partial:** data-driven levels (no string-type or special-object schema for unimplemented features); menu and progression (ten levels, no visual playtest); achievement foundation (seven event checks, one tested, no display); usability (no transitions or animation); fan, buoyancy, gravity zone, slider and rigid-link interactions (isolated checks and introductory scripted levels only); pre-existing rope/network collisions and manual split.
- **Not implemented:** ten additional levels and four requested groups; elastic and automatically breakable strings; sticky objects; rotors and off-center attachments; moving walls; automatic break-triggered network splitting; safe suppression of every newly separated overlap; a verified weaving puzzle; achievement events for snapping, network splitting and rope support; mobile support; human playtesting and FPS profiling.
- **Changed:** goal regions are circles instead of the original rectangle. Levels are stored in a JSON catalog rather than individual scenes. The solver remains the existing position-based solver rather than a new XPBD implementation. The previous single main level has been replaced by a menu and the first ten catalog entries; the original interactive physics scenes remain.

## C. Testing results

Tests were run with Godot 4.6.2 headlessly on the available machine. They are deterministic simulations, not interactive playtests.

- `tests/levels_check.gd`: **10/10** levels reached at least 0.2 seconds of target overlap under scripted reeling, with no initial goal overlap. It stops at first completion and does not establish that every advertised mechanic is necessary.
- `tests/idle_check.gd`: all ten avoided completion over three seconds without input.
- `tests/integration.gd`: actual first-level game logic completed, unlocked level 2, and reset to its initial position. `tests/progress_check.gd` passed sequential unlocking, First Tug award, temporary-file save and reload. Other levels' restart buttons and long-duration achievements were not separately exercised.
- `tests/forces_check.gd`: buoyancy mass response and zone/fan acceleration calculations passed. `tests/slider_check.gd`: rail projection and end clamp passed. `tests/link_check.gd`: link push, pull and connectivity passed. These are narrow tests, not stability or interaction proofs.
- The original `tests/run_tests.gd` passed its five basic checks. The menu, main game, `ball_on_rope`, `forces`, and `slider_link` scenes launched headlessly without script errors in short smoke runs.
- `tests/level_check.gd`: five simulated seconds of First Tug took approximately **1.02 seconds** of headless wall time and produced 3.908 seconds of goal overlap. This excludes rendering and is not FPS. No 60 FPS claim is made; multi-network collision performance was not profiled for this expansion.
- Godot printed a macOS system certificate lookup error on headless runs. The editor also could not save its settings outside the permitted workspace. A first save/reload test exposed JSON numeric type conversion; the loader was fixed and the test then passed. No current script errors were observed in the listed smoke runs.

## D. Known issues

1. **Fast motion can tunnel through geometry.** Reproduce by creating a fast rope or body directed at a thin wall. Contacts are discrete; rope-wall checks sample endpoints and midpoint rather than sweeping. Rope/object and rope/rope contacts are also discrete.
2. **Winch and rope material are approximate.** Hold reel under a large load or wrap rope around an obstacle: force limiting uses smoothed positional corrections, not a true capped winch force. Particle count is fixed, changing deployed length changes particle masses without proper material momentum transfer, and rope length can stretch. Tension colors are estimates.
3. **Splits are not generally safe.** Manually break a connection in `tests/network_splitting.tscn` with B while networks overlap: rope-pair suppression exists, but newly separated rope/object overlaps are not suppressed and rope-pair suppression is coarse. Large corrections are possible. No automatic breakable rope is provided.
4. **Rails, links and contacts can compete.** Put a rail through a wall or a link across a solid obstacle; the iterative projection does not guarantee simultaneous satisfaction. Links have no collision geometry and can pass through walls or ropes. Rotor torque and angular body dynamics do not exist.
5. **Force fields are only lightly tested.** Overlapping zones use last-match precedence, and fans cap acceleration per affected particle. The numerical model does not simulate airflow or displaced fluid. Dense ropes in fans and combinations with contacts have not been stress-tested.
6. **Goals and layout quality need tuning.** The simple tested solutions may bypass intended mechanics; in particular Swing and Around the Wall do not prove their namesake techniques. Keyboard focus, mouse interaction, visual contrast, menus, pause/restart usability and smoothness have not been visually checked.
7. **Achievement coverage is incomplete.** The support, break and split events cannot trigger; long-running and speed-based awards have not been tested. There is no achievement UI. Automatic save writes can fail if `user://` is unavailable; this emits a warning but no user-facing recovery UI.

## E. Important files changed

- `project.godot`: menu startup and progress autoload; fixed physics and renderer settings retained.
- `levels/levels.json`: ten data-driven layouts.
- `scripts/levels.gd`: parses the catalog and populates the existing world.
- `scripts/world.gd`: preserved rope solver with component indexing fix, forces, rails and links.
- `scripts/game.gd`: data-driven game setup, circular goals, controls, rendering and event checks; existing manual physics-test setups retained.
- `scripts/menu.gd`, `scenes/menu.tscn`: title and level-selection screens.
- `scripts/progress.gd`: definitions, progress, unlocks and save/load.
- `tests/levels_check.gd`, `idle_check.gd`, `integration.gd`, `progress_check.gd`, `forces_check.gd`, `slider_check.gd`, `link_check.gd`: automated checks. `tests/level_check.gd` was updated for the new level data.
- `tests/forces.tscn`, `tests/slider_link.tscn`: interactive setups for the added mechanics.
- `README.md`: current controls, structure and limitations. `REPORT.md` remains as the earlier prototype report and is superseded by this report for current status.

No existing solver or test scene was removed.

## F. Recommended next steps

First conduct a human playtest of the ten levels and correct any control or layout problems. Strengthen contact and split handling with swept tests and overlap-safe suppression, then test forces, rails and links under load. Implement elastic and breakable ropes with measurable energy and force limits before building their levels; add the remaining mechanisms one at a time with interaction tests. Design and playtest ten additional puzzles that actually require their introduced techniques, then complete achievement events, transitions, accessibility, and measured rendering/FPS profiling.

## G. Final summary

- **Levels:** 10 implemented and 10 completed by automated scripts; 0 interactively playtested. The requested 20 are not complete.
- **New mechanics:** 5 implemented with narrow automated checks (fans, gravity zones, buoyancy, sliders, rigid links); none comprehensively validated under combined gameplay conditions.
- **Achievements:** 10 definitions; 7 have event checks, of which 1 has an automated award test. Three have no event implementation, and Untangled cannot currently be earned.
- **Overall status:** partial content expansion and experimental physics, with significant requested mechanics and content outstanding.
- **Playable:** the menu and first level run, and all ten levels have scripted solutions; actual interactive playability and balance have not been verified.

---

# Development session — 2026-11-10: Expansion, object force, and multi-selection

This entry records work after the earlier report. The earlier status is preserved above as history; the current status is described here.

## A. Task summary

The requested continuation was to finish mechanics and bring the catalog to 20 playable levels. Subsequent requests added selectable objects, horizontal force, Shift-click multi-selection, and an investigation of intermittent lifting. Twenty layouts now have automated goal-reaching sequences, and the new controls and several experimental mechanics are implemented. This is **not yet a verified finished puzzle expansion**: many new layouts do not require their named mechanics, human playtesting has not occurred, and several mechanics have only narrow tests.

## B. Changes made and architectural decisions

- Existing ordinary rope simulation retained. Six contact iterations remain, with four rope-distance relaxation passes per contact iteration. Do not replace these with direct body movement: they improve propagation along the particle chain while preserving existing contacts and force-limited reeling.
- Diagnosis: the normal-load trace showed the commanded length shortening roughly 92–100 px/s with **zero stalled ticks**, while actual material length lagged the command and the body oscillated. Six distance passes were insufficient to propagate corrections across the chain in a fixed step. Four rope passes per contact pass reduced the measured maximum lag in the test to 9.57 px; it did not eliminate all compliance or prove universal smoothness. No extra global damping was added. Force limiting still uses the prior smoothed positional-correction estimate, so it is an approximate limit, not a measured physical winch force.
- Object controls apply a fixed 350 kg·px/s² per selected movable body in the existing velocity integration. A/D or Left/Right apply opposite forces; both cancel. Mass affects acceleration. A level can set `allow_object_force` to `false`; the default is true. The force is not divided among selected objects.
- Ordinary click replaces selection; Shift-click toggles an individual body or rope; empty ordinary click and Escape clear it. Body hit testing wins over rope hit testing. Selected ropes have a white underlay, selected circles have a white ring and an optional force arrow. Selection uses separate arrays of level-local indices; broken ropes and invalid body indices are pruned after each simulation step, and restart clears both arrays. Indices are stable for the current simulation's supported break operation; arbitrary array compaction/deletion is not implemented.
- Elastic ropes use unilateral XPBD-style compliance on particle distance constraints, with per-step accumulated multipliers. Breakable ropes use a smoothed approximate constraint load and an overload duration; warning color grows before breaking. Breaking rebuilds components and suppresses rope/rope and rope/body overlaps that were already present across the newly split components until separation. The suppression is coarse and not proven safe for all tangled states.
- Sticky circles attach on contact with explicitly marked adhesive rectangles and release when the estimated correction force exceeds a configured threshold. Rotor endpoints are kinematic, fixed-mass attachment points following configurable circular paths. Moving walls follow a sinusoidal linear path using existing discrete contacts. These are simplified experimental mechanisms: rotors do not have torque feedback, sticky detachment uses an approximate force, and moving walls have no swept collision handling.
- The ten added level names are Round and Round, Moving Target, Sticky Situation, Stretch, Snap, The Hammock, Divide and Conquer, Counterweight, The Machine, and Tangle. Their data includes the relevant rotor, moving wall, adhesive, elastic, breakable, network, mass, rail, fan, or zone elements. Their automated solution is reeling the first rope; Tangle's test also uses that rope alone. Several mechanisms are bypassed, and no claim is made that their intended mechanic is necessary. The new object-force control can trivialize or change the difficulty of both old and new levels; no individual manual difficulty review has been performed.
- Snap and Divorce achievement events are now wired to actual automatic break and split events. The Floor Is String is still definition-only. The achievement UI remains absent.
- Existing saves retain the same format and level indices. The original ten level layouts were not redesigned. The title, menu, renderer and local progression are preserved.

## C. Implementation status

- **Complete within automated scope:** object/rope selection, mixed Shift-click selection, per-object force, independent multi-rope reeling, selection pruning after break, default-on force with explicit opt-out, and scripted goal reachability for all 20 layouts.
- **Partial:** smooth lifting (one ordinary-load measurement improved; broader masses, configurations and manual feel remain to be assessed); force-limited stalling (the stress test uses a deliberately low force limit); elastic, breakable, sticky, rotor and moving-wall physics; network splitting and weaving; level quality; achievement events; selection deletion semantics; performance and manual usability.
- **Changed:** direct horizontal object control is now part of the game, superseding the original no-direct-object-control rule. The ten new layouts are simple experimental additions, not the originally requested mechanically rigorous four groups.
- **Not implemented or verified:** physically responsive rotor torque, swept moving-wall contact, full safe split handling under arbitrary overlap, a verified rope-support achievement, the intended distinct solutions for many new levels, polished transitions, full manual playtest, and FPS profiling.

## D. Testing results

Godot 4.6.2, headless; no human playtesting was performed.

- `tests/object_controls.gd`: **13/13 passed** for left/right, mass dependence, release/momentum, selection and switching, empty-click deselection, pause, opposite-key cancellation, restart, slider, sustained wall push and tether response. The first wall test failed because the ball fell past the bottom of the finite test wall; extending the wall corrected the test setup and the rerun passed. This is not proof against high-speed tunneling.
- `tests/multiselection_check.gd`: **10/10 passed** for single and mixed selection, Shift toggles, mixed W+D, moved-object hit testing, break cleanup, restart, independent stall and per-object force. Multi-rope and multi-body cases used deterministic direct simulation, not actual mouse interaction.
- `tests/reeling_check.gd`: **3/3 passed**. In a suspended 1 kg case, after the initial 0.3 s the body did not move down in the sampled interval and the reel stayed above 80 px/s. Maximum actual-minus-commanded length error was 9.57 px. A 1,000 kg load with force limit reduced to 25 stalled before minimum length; a slack swinging case remained finite. The diagnostic `tests/reel_diagnostics.gd` records position, target length, actual material length, reel speed, load and velocity over time. Before the relaxation change it recorded zero stalled ticks despite the visible bobbing, supporting the convergence diagnosis.
- `tests/levels_check.gd`: **20/20 scripted completions**. `tests/idle_check.gd`: no completion in the first three seconds of idle for any of the 20. These do not prove the advertised solutions, required mechanics, fairness, or interactive usability. Only first-level reset and unlock were exercised by `tests/integration.gd`, which passed after updating its typed selection-array setup.
- `tests/rope_types_check.gd`: **3/3 passed** for elastic restoration/reeling and overload break/split. `tests/machinery_check.gd`: **5/5 passed** for adhesive attachment and release, no ordinary-wall attachment, rotor path and wall motion. These are isolated checks, not proof of robust energy conservation or collision handling.
- `tests/force_interactions.gd`: **3/3 passed** for object force with buoyancy/fan/zone, moving another network's object, and a finite connected elastic-rope case. `tests/slider_check.gd`, `tests/link_check.gd`, and the five original `tests/run_tests.gd` checks passed. Force with breakable ropes, sticky constraints under mixed loading, rotor attachments, moving walls, and network splits has not been comprehensively tested. A special test scene exists for each new mechanic, but not all were visually inspected.
- `tests/performance_check.gd`: headless wall time for two simulated seconds was 0.593 s (First Tug), 1.228 s (The Hammock), and 1.310 s (Tangle) on the available machine. This excludes rendering and is not an FPS measurement. Six contact passes plus 24 rope relaxations increase work; no 60 FPS guarantee is made.
- A test harness initially assigned an untyped array to a typed selection array and failed; it was corrected to append an index and the integration test passed. Godot continued to emit the macOS certificate lookup warning in headless runs. No interactive or graphical validation has been claimed.

## E. Known issues and reproduction

All unresolved collision, winch, network, level-design and testing limitations in the earlier report remain unless explicitly superseded here. In particular:

1. **Discrete collisions can tunnel.** Drive a fast object or rope toward a thin or moving wall; contacts are sampled at discrete steps. Object force can make this easier to reproduce. Moving walls can also push through objects at high relative speed.
2. **Puzzle mechanics are often optional.** In Snap, The Hammock, Divide and Conquer, Moving Target and several others, select the first rope and hold W: the automated test reaches the goal without proving a snap, support, split or wall navigation. Selecting the target and holding A/D may produce more shortcuts. These layouts require redesign and actual playtesting before being called thoughtfully solved puzzles.
3. **Force and tension estimates remain approximate.** The higher relaxation count changes the per-iteration correction used for load estimation. Extreme loads, sticking, elastic energy release, split overlap and combinations with fans and moving geometry need stress testing. The existing winch still redistributes mass without material momentum conservation.
4. **Split suppression is incomplete.** Existing overlaps are temporarily ignored until separation, but suppression is pair-wide and a pair that cannot separate may remain ignored indefinitely. It is not a general continuous-contact solution.
5. **Sticky/rotor limitations.** Sticky detachment depends on positional corrections and may vary with timestep or solver order. Rotor endpoints move kinematically and cannot transfer reaction torque to a body. Link shafts have no collision shape.
6. **Selection indices assume stable arrays.** Breaks leave array entries in place and are pruned safely. If a future feature physically removes/reorders bodies or ropes, selected indices can refer to a different entity; use stable IDs or explicitly remap selection before adding such deletion.
7. **Verification gaps.** No interactive tests, visual selection checks, long-duration stress tests, full restart checks for every level, actual FPS measurements, or complete achievement verification. The 15-second rope-support achievement remains unimplemented.

## F. Files changed in this session

- `scripts/world.gd`: player force integration; rope-only relaxation passes; elastic/breakable constraints and break events; split overlap suppression; sticky, rotor and moving-wall behavior.
- `scripts/game.gd`: mixed selection/input, visual indicators, special-mechanic drawings and test setups, break/split achievement events.
- `scripts/levels.gd`, `levels/levels.json`: special-mechanic fields and ten additional level layouts.
- `tests/object_controls.gd`, `multiselection_check.gd`, `reeling_check.gd`, `reel_diagnostics.gd`, `rope_types_check.gd`, `machinery_check.gd`, `force_interactions.gd`, `performance_check.gd`: new automated checks; `tests/integration.gd` updated for selection arrays.
- `tests/elastic.tscn` setup updated via `game.gd`; `tests/breakable.tscn`, `sticky.tscn`, `rotor.tscn`, `moving_wall.tscn` added.
- `README.md`: controls and current level count. No project dependency or save format was intentionally removed.

## G. Recommended next steps

Human-playtest all 20 levels and redesign the new puzzles so named mechanics are necessary or meaningfully useful, while assessing shortcuts introduced by object force. Then prioritize robust swept collisions and split-overlap tests, validate reel behavior across representative loads and obstructions, test elastic energy and sticky detachment under combinations, and profile rendered frame rates. Finish the support achievement only after a reliable definition of sustained support can be measured.

## H. Final summary

Twenty layouts have scripted completions, not a finished or human-tested 20-puzzle campaign. Object force, mixed multi-selection and normal-load lift improvements have passing targeted automated tests. Five newly added special-mechanic categories have narrow tests but need extensive interaction and stability validation. Critical outstanding issues are discrete tunneling, approximate forces/split handling, bypassable puzzle mechanics, unverified achievements and lack of manual playtesting. The project launches and is playable in automated checks; visual and interactive quality remain unverified. The recommended next milestone is an interactive level and collision-quality pass.

---

# Development session — 2026-11-10: Interactive mechanisms and staged puzzles

## 1. Task summary

The request was for five reusable interactive mechanism systems and at least 15 new verified, multi-stage puzzles. This session added an experimental signal-based mechanism layer and **two** new staged levels. Both reach their goals in automated game runs. The requested 15 new levels are **not complete**; two automated solutions are not a substitute for a human puzzle-quality assessment. Existing levels, ordering, save format, selection controls, solver, and Compatibility renderer were retained.

## 2. Changes made

- `scripts/mechanisms.gd` owns level-local named boolean signals. It reads pressure plates and switches, derives timer outputs, animates doors, and routes signals to fans and rotors. `game.gd` advances it once per fixed physics step before the existing world solver; restart constructs a fresh mechanism instance. IDs in level data are the connection points; there is no level-specific branch in the mechanism code.
- Plates sum the mass of movable circles whose bottoms are near the plate top and compare the sum to a configurable threshold. Multiple objects count. This approximates weight rather than measuring contact force, so a transient or vertically moving body may briefly activate a plate, and changing gravity does not affect the threshold.
- Switches detect circle contact and trigger on entry, with toggle and one-shot modes. Timers start on a rising signal, wait a configurable delay, remain active for a configured duration, then reset; they do not retrigger while the source remains held. Active states and a timer countdown are drawn in the game view.
- Doors are sliding rectangles in the existing wall list. They move toward the position dictated by a signal and stop if a proposed step would increase penetration into a movable circle or sampled rope points. This is a preventative check, not a swept collision or full crushing guarantee. Door progress and obstruction have different colors.
- One-way gates use directional discrete contact checks for objects and sampled rope segments. Their arrows show the allowed direction. Directional behavior is experimental and cannot guarantee no tunneling or consistent behavior under fast constraint corrections.
- Fan and rotor bindings enable or disable configured instances. Rotor phase now accumulates while enabled, so a disabled rotor resumes from its stopped angle instead of jumping to a time-derived phase. The mechanism code is intentionally separate from the particle solver; gates integrate with existing contact handling.
- Level selection now labels the existing 20 levels as Foundations and the two added levels as Advanced staged puzzles, without reordering existing IDs. The same sequential unlock and local progress file are used. Existing Untangled achievement semantics (20 completions) remain unchanged.
- Goal visuals, completion overlay, rope and object selection, and controls were retained; no new completion animation or general transition animation was added. Tutorial hints were added for the new layouts.

## 3. Implementation status

- **Complete in narrow automated scope:** pressure threshold and multi-object summing, toggle/one-shot switch state changes, timer delay and reset, signal routing to fan/rotor, basic door motion and stop-on-obstruction, one-way passage of a circle, and two staged scripted completions with restart.
- **Partial:** all five mechanism systems as production-ready physics: contact thresholds and collision behavior are approximate; one-way rope contact, simultaneous multi-network cases and moving obstacles lack thorough verification. Two new level layouts are playable by automated sequences but have not been interactively playtested or balanced. Visual clarity and actual FPS are unverified.
- **Not implemented:** thirteen additional complex puzzles needed to reach the requested minimum of 15 new levels; robust swept collision and general anti-crush guarantees; verified weaving/multi-network puzzles with the requested depth; a comprehensive stress test across rotors, moving walls, breakable connections and simultaneous multi-selection. No feature is represented as thoroughly validated merely because its isolated test passed.
- **Changed:** level 21's pressure plate is defined by mass on its top surface, not a full reaction-force measurement. Timers are edge-triggered; holding the source does not repeatedly restart them. Existing achievement requirements were deliberately not expanded to 22 levels to preserve existing semantics and saved progress.

## 4. Testing results

All checks below were run headlessly with Godot 4.6.2; no interactive playtesting or visual verification was performed.

- `tests/mechanisms_check.gd`: **8/8 passed** for summed masses, door opening, switch/timer delay, sustained contact, timer reset, switch retrigger, body obstruction and one-way circle passage. An initial timer assertion used a full delay-sized step and failed because the timer had correctly reached its delay; reducing that test step produced the passing result.
- `tests/mechanism_interactions.gd`: **3/3 passed** for switch routing to fan and rotor, one-shot behavior, and a closing door stopping at a sampled rope. Its first door test accidentally placed the closed door short of the rope and failed; the test geometry was corrected and the rerun passed. It does not establish continuous rope collision safety.
- `tests/complex_game_check.gd` and `tests/complex_second_game.gd`: both passed staged game-loop completion and restart state checks, using temporary progress files. Each test confirms that the actual game win condition was reached, not merely that a path looked plausible.
- `tests/complex_shortcuts.gd`: for each new level, no goal completion occurred in eight simulated seconds when all movable objects and the rope were selected and a single input (idle, W, S, A, or D) was held. This does not exhaust multi-key or other creative shortcuts. The Lock's one-button check preceded a reduction in its maximum rope length from 650 to 550 px; the staged game completion was rerun after that change.
- Regression: `tests/levels_check.gd` passed **20/20** original level scripts; its scope is explicitly the original 20. `tests/reeling_check.gd` passed all three checks, and `tests/multiselection_check.gd` passed all ten. These checks do not prove general stability with the new mechanisms.
- `tests/complex_performance.gd`, after reducing The Lock's maximum rope length: The Lock used **1.964 seconds** of wall time for two simulated seconds; The Updraft Switch used **1.234 seconds**. These headless numbers include mechanism and world stepping but not drawing, are one run on this machine, and are not FPS measurements. The Lock leaves almost no headroom and may run slowly with rendering or on other hardware.
- The Godot macOS certificate lookup warning continued during headless runs. The main scene and menu also had short headless smoke runs. No graphical FPS or manual feel measurement was made.

## 5. Level verification

| New level | Intended sequence | Actual verification |
|---|---|---|
| 21 — The Lock | Push the blue weight right onto the floor plate; wait for its timer to open the door; select the gold slider and its rope, then hold S + D to lengthen the rope and travel through the opening. | **Automated completion and restart passed.** Plate activation, door opening and 0.2-second goal overlap were observed. Single-input, all-selected checks did not complete in eight seconds. No human playtest. |
| 22 — The Updraft Switch | Push blue into the amber one-shot switch; it enables the fan and moves the shutter; select the gold target and its rope, then steer right while lengthening the rope as the fan lifts it into the goal. | **Automated completion and restart passed.** Switch and door state plus 0.2-second goal overlap were observed. Single-input, all-selected checks did not complete in eight seconds. No human playtest. |

No other new levels were added or claimed verified. The existing 20 remain as recorded in previous entries, including their known shortcut and design limitations.

## 6. Known issues and reproduction

Previously recorded unresolved issues remain. New or directly relevant issues:

1. **Door/gate tunneling and crushing risk:** drive a fast circle or stretched rope at a thin door or move a door toward a rope between sample points. Collision is discrete; proposed-door obstruction samples segment endpoints and midpoint and can miss a contact. A moving wall, rotor or other constraint can also force an object into a door after its pre-check. One-way gates can fail when a constraint correction crosses them within a step. The user should not rely on these mechanisms as production-safe barriers.
2. **Plate activation is approximate:** move a circle rapidly across the plate top or place a heavy body near it in altered gravity. The threshold is mass and proximity, not sustained measured weight. Any overlap under those rules can briefly start an edge-triggered timer.
3. **Timer and binding limits:** timers advance in one pass and source ordering matters for chains of timers; arbitrary signal graphs, cycle detection and invalid-ID diagnostics are not implemented. A pressed plate will not automatically restart an expired timer until released and reactivated.
4. **Performance:** run The Lock with its long rope and a moving door; the measured headless loop was near real time even before rendering. Other combinations with multiple networks, breakage, moving walls and rotors were not profiled.
5. **Level quality and scope:** only two of the requested 15 new levels exist. Their scripted solutions establish reachability but not difficulty, absence of all shortcuts, or puzzle feel. Most of the older levels still allow bypassing their named mechanics, and the new object force can change difficulty.
6. **Visual and interaction gaps:** no interactive inspection was performed, so text clipping, mouse selection, mechanism legibility, screen-reader access, and animation quality are unverified. Moving-door and switch feedback is geometric; switches change color without a separate movement animation.

## 7. Files changed

- `scripts/mechanisms.gd`: new reusable signal state, sensor, timer, actuator and door-obstruction logic.
- `scripts/world.gd`: fan enable state, controlled rotor phase, one-way object and sampled-rope gate contacts.
- `scripts/game.gd`: mechanism setup, fixed-step update, and plate/switch/door/gate/timer rendering.
- `levels/levels.json`: two appended level definitions and their intended solutions; existing indices preserved.
- `scripts/menu.gd`: Foundations and Advanced section labels without changing unlock order.
- `tests/mechanisms_check.gd`, `mechanism_interactions.gd`, `complex_level_check.gd`, `complex_second_check.gd`, `complex_game_check.gd`, `complex_second_game.gd`, `complex_shortcuts.gd`, `complex_performance.gd`: new checks. `tests/levels_check.gd` now explicitly targets the original 20.
- `README.md`: current level count, controls and mechanism notes.

## 8. Recommended next steps

First playtest the two new puzzles and improve The Lock's measured simulation cost. Build swept or otherwise robust contact handling and stress-test doors/gates with ropes and moving geometry before depending on them for more puzzles. Then design, implement and replay at least 13 more genuinely distinct staged puzzles, recording actual intended solutions and checking multi-selection shortcuts. Validate full progression, mechanism reset, visual feedback and rendered frame rate. Preserve previous report entries and do not claim that missing levels or collision guarantees are complete.

**Current summary:** two new automated-completable levels and five experimental mechanism categories are present; the minimum of 15 new levels, production-safe contacts, complete stability/performance verification, and human playtesting remain outstanding. Automated mechanism, regression, restart and limited shortcut tests passed after the test-setup corrections described above. The principal risks are discrete tunneling/crushing and the near-real-time headless cost of The Lock. The next task is an interactive quality pass followed by robust collision work and the remaining staged levels.

---

# Development session — 2026-11-10: Staged-level continuation and mechanism safety

## 1. Task summary and status

The request was to implement and test the 13 staged levels remaining from the prior session, improve mechanism collision safety and performance, and include the report in the response. This session adds **two** staged levels, not the requested 13. There are now four new staged levels out of the requested 15, so **11 remain**. Both added levels have automated completion and restart tests, but neither has been human-playtested. They use related rail-and-door layouts, so their distinctiveness and difficulty still need design review. Existing levels, saved progression and the original particle solver were retained.

## 2. Changes made

- **Double Key** (level 23): a blue weight must contact a one-shot switch to the right, then reverse to contact another on the left. Both signals are required to open the door. The target and its rope then traverse the rail. Added data-driven `all`/`any` boolean logic to the mechanism signal layer; logic is evaluated in listed order after switches/plates and before timers.
- **The Relay** (level 24): move a weight onto the plate to open a timed first door; guide the target through a switch that opens a second door; continue to the goal. This intentionally builds on the earlier Lock layout and should not be mistaken for a fully original spatial design.
- **Door safety:** use the conservative union of current and proposed door rectangles against circles and entire rope segments (rectangle/segment intersection), instead of only sampling segment endpoints and midpoints. Existing rope overlap is compared between positions so a shutter can move out of an overlap. This conservative approach can stop doors unnecessarily; it does not predict all movement of bodies and rope during the subsequent physics step and is not full continuous collision detection.
- **One-way gate safety:** axis-aligned gate normals now include a swept entry-face check for circles moving in the blocked direction. Non-axis-aligned gates and rope contacts retain the prior discrete behavior. Contacts against other walls and moving geometry are unchanged.
- **Performance:** skip the rope/rope spatial grid if fewer than two active rope networks can collide and there are no pending suppressed pairs. The collision path for separate networks remains in place. This does not remove solver iterations or change the force limit.
- Existing levels remain at their existing indices. Progress files and the 20-level Untangled achievement semantics were not changed.

## 3. Implementation status

- **Complete within the reported automated scope:** two staged goal completions and reset checks; `all` signal routing in Double Key; three targeted fast-contact safety checks; single-network broad-phase skip.
- **Partial:** improved mechanism contacts and performance. Axis-aligned circle/gate crossing and a stationary obstacle swept by a door passed targeted tests, but general moving-body/door, moving rope/gate, diagonal gate, multi-network and crush safety remain unproven. Two more levels do not fulfill the remaining 13; the requested distinct set, level balancing and human playtesting remain incomplete.
- **Not implemented:** the remaining 11 staged puzzles, graphical FPS profiling, general swept rope/gate contact and exhaustive stability/shortcut validation.

## 4. Testing and measured results

Godot 4.6.2, headless; no interactive playtesting was performed.

- `tests/double_key_check.gd`: **PASS**. Right switch triggered first, the combined signal stayed false until the left switch triggered, the door opened, the actual game win condition and progression update occurred, and restart reset both switches and the door.
- `tests/relay_check.gd`: **PASS**. The plate activated, the target hit the relay switch, the second door opened, the actual game win condition and progression update occurred, and restart reset the switches and doors.
- `tests/complex_shortcuts.gd -- double` and `-- relay`: each passed five eight-second checks (idle and each of W/S/A/D held alone with both movable objects and the rope selected). These checks do not exclude multiple-key shortcuts or establish puzzle quality. They ran before the final existing-overlap refinement; the full intended replays were rerun afterward.
- `tests/mechanism_safety.gd`: **3/3 PASS**, covering a fast moving door's swept path over a circle, a rope segment across the swept path, and a fast circle crossing an axis-aligned one-way gate in the blocked direction.
- `tests/mechanism_interactions.gd`: **3/3 PASS** after the safety change; existing mechanism tests passed for plate, timer, switch, body obstruction and basic one-way movement. The initial conservative door update caused **The Updraft Switch to fail** because a rope already intersected its shutter. The overlap comparison was changed and `tests/complex_second_game.gd` subsequently passed completion and restart; the rope obstruction and three safety tests also passed again. This fix does not prove all existing overlap cases safe.
- `tests/levels_check.gd`: **20/20** previous baseline scripted level completions passed. `tests/multiselection_check.gd`: **10/10** passed. `tests/reeling_check.gd`: **3/3** passed.
- `tests/mechanism_stress.gd`: one three-second combined scenario with two networks, a rotor, a moving wall, a breakable rope, two selected ropes and two selected objects stayed finite and observed a break. Maximum recorded body speed was 424.7 px/s; wall time was 1.035 s on one run. This is not a comprehensive stability or collision proof and does not establish a frame rate.
- `tests/complex_performance.gd`, headless on the available machine: The Lock took **1.362 s** wall time for two simulated seconds, compared with **1.964 s** recorded in the preceding entry; The Updraft Switch took **0.851 s**, compared with **1.234 s**. Runs were not controlled benchmarks and include no rendering, so the difference is indicative rather than a guaranteed improvement or an FPS measurement.
- Godot continued to emit the macOS certificate lookup warning in headless runs. No new runtime crash was observed in the listed tests.

## 5. Level verification

| Added level | Intended stages | Verification |
|---|---|---|
| 23 — Double Key | Push blue right into one switch, reverse left into the other; after both release the door, select the target and its rope and travel through it. | Automated actual game completion, signal order and restart passed. One-button checks passed. No interactive test. |
| 24 — The Relay | Push blue onto the plate; guide gold through the first door into a switch; continue after the second door opens. | Automated actual game completion, both activation stages and restart passed. One-button checks passed. No interactive test. |

The 11 remaining requested levels do not exist and are not claimed tested. Prior entries describe the earlier two staged levels and the baseline 20.

## 6. Known issues and reproduction

Previously reported unresolved issues remain except the narrow improvements stated above.

1. **Collision safety remains incomplete.** Send a rope quickly through a one-way gate, use a non-axis-aligned gate, or move a body/rope into a door after its pre-step obstruction check: these cases still use discrete or partial checks and may tunnel or penetrate. The door's swept rectangle is conservative, can stop even when the actual path is clear, and its existing-overlap length heuristic is not an exact minimum-translation test. Moving walls retain their prior discrete handling.
2. **Puzzle scope and depth:** only two of the 13 requested remaining levels were implemented. The two added layouts reuse rail/door patterns, and one-button checks do not establish that the levels are genuinely challenging or immune to all multi-key shortcuts. Eleven levels and a full design pass are outstanding.
3. **Signals:** boolean logic is evaluated in listed order, so chained logic must be ordered correctly; cycle detection and missing-signal diagnostics are absent. Plate activation is still a mass/proximity approximation.
4. **Performance and physics:** frame rate with rendering and more interacting networks is unknown. Material momentum, precise tension/force limiting, split overlap suppression, moving-body contacts, elastic and sticky behavior retain the limitations documented earlier.
5. **Verification:** no human playtest or visual inspection was conducted; accessibility, button appearance and difficulty are unverified. The isolated stress test is too small to certify stability.

## 7. Files changed

- `scripts/mechanisms.gd`: signal logic, segment/rectangle intersection, conservative swept-door obstruction.
- `scripts/world.gd`: axis-aligned swept circle/gate handling and single-network rope broad-phase skip.
- `levels/levels.json`: Double Key and The Relay appended without changing existing indices.
- `tests/double_key_check.gd`, `relay_check.gd`, `mechanism_safety.gd`, `mechanism_stress.gd`: new automated tests; `tests/complex_shortcuts.gd` accepts the new level selectors.
- `README.md`: current level count, intended actions and collision limitations.

## 8. Recommended next steps and final summary

Implement and verify 11 more genuinely distinct staged puzzles, with intended multi-stage replay and shortcut tests, then perform a human playtest and redesign the repeated rail/door patterns. Continue with swept rope/gate and moving-body/door tests, conservative-contact refinement, split collision stress tests and rendered FPS profiling. This session delivered two automated-completable stages and targeted safety/performance improvements, not the full requested expansion. The principal risks remain incomplete continuous collision handling and unverified puzzle quality.

### Same-session addendum: Two Weights

After the preceding entry, **Two Weights** was added as level 25. This supersedes that entry's level counts: this session added **three**, the staged expansion now has **five** of the requested 15, and **ten remain**. The project has 25 levels total. Two Weights uses two independently movable weights and two pressure plates on opposite sides; both plate signals open the door. Its intended sequence is to push the left weight right onto its plate, push the right weight left onto its plate, and then select the target and its rope to travel through the door. It shares the existing rail-and-door visual arrangement and has not been interactively playtested.

`tests/two_weights_check.gd` **passed**: the first plate activated while the door remained closed, the second plate activated, the door opened, the actual game win condition and progression update occurred, and restart reset the mechanism. `tests/complex_shortcuts.gd -- weights` passed eight-second idle and individual W/S/A/D checks with all three movable objects and the rope selected. This does not rule out multi-key shortcuts. `levels/levels.json`, `tests/two_weights_check.gd`, `tests/complex_shortcuts.gd`, and `README.md` were updated. All collision, performance, design and human-testing limitations in the preceding entry remain.

---

# Development session — 2026-11-10: Further staged puzzles and collision reliability

## 1. Task summary

The request was to finish the ten remaining distinct multi-stage puzzles, improve collision reliability, and include the full development report in the response. This session adds **three** staged puzzles, not ten. The project now contains 28 levels: the original 20 and eight of the requested 15 staged puzzles. **Seven staged puzzles remain unimplemented.** The new levels have automated replays and restart checks but no human playtest. The existing solver architecture, earlier levels, controls, progression indices, and save format were preserved.

## 2. Changes made

- **Rising Signal** (level 26): push the blue weight left into a safety switch, reverse it onto a plate to power a fan, wait for the lifted target to contact an exit switch, then guide the target through the opened door. The level uses named boolean logic, a fan, a switch, a plate, a door, and rope/object control.
- **Westbound** (level 27): push the blue weight left into a switch, then select the target and its rope and move left through a one-way gate and opened shutter to the goal. The gate constrains return movement; the test does not prove the gate is essential to reaching the goal.
- **Lower the Latch** (level 28): reel out the blue weight's rope until the weight settles on the plate, then guide the target and its rope through the opened door. The two anchors are connected by a rigid link, making the target and weight part of the same collision network. This prevents the otherwise obstructing same-network rope contact and is an intentional use of existing filtering.
- Added a conservative swept-circle check against static axis-aligned wall rectangles. It sweeps the circle's center against a radius-expanded rectangle and preserves tangential displacement. The expanded rectangle has square corners and can block early near a corner; it is not an exact rounded-circle sweep.
- Reused the one-way gate's swept-point handling for rope segment endpoints and midpoints. This improves those sampled points but does **not** sweep the entire moving segment. Existing rope/rope, rope/object and moving-wall contact algorithms remain unchanged.
- All new content uses the existing level catalog and sequential progression; no prior levels were removed or reordered. The 20-level Untangled achievement semantics are unchanged.

## 3. Implementation status

- **Complete within the stated automated scope:** three added level replays, their goal/progression and restart checks, single-key shortcut checks, two fast-circle wall checks and a sampled rope/gate crossing check.
- **Partial:** collision reliability. Swept circle/static-wall and sampled rope/gate behavior are improved in the tested situations, but the solver is not generally continuous. Moving walls, moving doors versus objects after the door pre-check, full rope segments at gates, separate rope networks, and complex contact combinations are not comprehensively protected against tunneling or unstable corrections. The new puzzles are reachable in scripted replays, but their difficulty, distinctiveness and usability have not been manually verified.
- **Not implemented:** seven additional staged levels needed to satisfy the request, exhaustive shortcut validation, human playtesting, rendered FPS profiling, and full continuous collision handling.

## 4. Level verification and intended solutions

| Level | Intended sequence | Result |
|---|---|---|
| 26 — Rising Signal | Move blue left into the safety switch, then right onto the plate; allow the fan to lift gold into the exit switch; select gold and its rope and guide it right through the door. | `tests/rising_signal_check.gd` **PASS**: plate, exit switch, door, actual game completion and a limited restart check. An initial all-selected D-only shortcut **failed the quality check by completing the level**. The safety-switch stage was added; its intended replay and all five eight-second single-key checks then passed. |
| 27 — Westbound | Push blue left into the switch; select gold and its rope, then reel out and push left through the one-way gate and open shutter. | `tests/westbound_check.gd` **PASS**: switch, door, gate crossing, actual game completion and restart. All five eight-second single-key checks passed. The gate's necessity and all multi-key shortcuts remain unproven. |
| 28 — Lower the Latch | Reel out the blue weight's rope onto the pressure plate; select gold and its rope and reel out while pushing right through the opened door. | `tests/lower_latch_check.gd` **PASS**: plate, door, actual game completion and restart. All five eight-second single-key checks passed. The script selects both ropes and all movable objects for its single-key checks. |

A single-key check means idle, W, S, A, or D held individually for eight simulated seconds with all movable bodies and ropes selected. It is not an exhaustive search for multi-key shortcuts. No level was interactively played or visually inspected.

## 5. Testing results

Godot 4.6.2, headless, on the available machine:

- `tests/swept_contacts.gd`: **3/3 PASS** for a fast circle crossing a thin static wall, preservation of tangential displacement, and correction of a sampled rope point crossing a one-way gate. This is not a proof that all segments or moving obstacles are covered.
- `tests/mechanism_safety.gd`: **3/3 PASS** for a fast door over a circle, a door over a rope segment, and a fast circle against an axis-aligned one-way gate.
- The prior 20 baseline level scripts passed **20/20** after the collision change. `tests/object_controls.gd` passed **13/13**; `tests/multiselection_check.gd` passed **10/10**; `tests/reeling_check.gd` passed **3/3**. The previous Double Key, Two Weights and Relay staged replays also passed after the change.
- `tests/complex_performance.gd` measured **1.292 s** wall time for two simulated seconds of The Lock and **0.757 s** for The Updraft Switch in one headless run. These numbers exclude drawing, are not controlled benchmarks, and do not establish FPS or performance of the three new levels.
- Godot printed the existing macOS system certificate lookup warning during headless runs. The initial Rising Signal single-input check failed as described above; its amended level passed the rerun. No human playtesting, visual inspection or rendered-FPS measurement occurred.

## 6. Known issues and reproduction

All unresolved limitations in prior entries remain unless explicitly narrowed here.

1. **Incomplete continuous collision:** move a rope segment rapidly through a thin static wall between endpoint/midpoint samples, push moving rope through a one-way gate between sampled points, or drive a body into a moving wall. Such contacts remain discrete or sampled and can tunnel. Door pre-checks cannot anticipate every later movement during the same tick.
2. **Conservative corners:** move a circle diagonally close to a wall corner. The radius-expanded rectangle has square corners and can stop it slightly before an exact circular collision would occur.
3. **Constraint competition:** combine rails, a closing door and connected ropes. Iterative position projections can conflict, causing jitter or penetration; the new check is not an anti-crush guarantee. Existing door overlap handling and split suppression remain approximate.
4. **Puzzle completeness and balance:** only three of the ten requested levels were added. Seven are missing. Westbound's gate is present but its necessity has not been established; Lower the Latch reuses a rail-and-door layout. Eight-second single-input tests do not rule out all multi-selection shortcuts.
5. **Unverified gameplay and performance:** no actual visual playtest, comprehensive interaction stress testing, frame-rate measurement, accessibility review, or full run through progression was performed. Earlier known limitations involving winch force, rope material momentum, achievements, plate mass approximation, and signal ordering still apply.

## 7. Files changed

- `scripts/world.gd`: conservative static-wall swept-circle handling and sampled rope/gate swept-point handling; the existing XPBD/PBD solver and broad-phase structure remain.
- `levels/levels.json`: Rising Signal, Westbound, and Lower the Latch appended at indices 25–27, including intended solutions and hints.
- `tests/swept_contacts.gd`, `tests/rising_signal_check.gd`, `tests/westbound_check.gd`, `tests/lower_latch_check.gd`: new automated tests.
- `tests/complex_shortcuts.gd`: selectors for the new levels and enumeration of all movable objects and ropes.
- `README.md`: updated level count and intended routes. Existing report history remains above this entry.

## 8. Recommended next steps and final summary

Design and verify the remaining seven genuinely different staged puzzles, then conduct a human playtest of all staged content and review alternative solutions. Prioritize full-segment and moving-geometry collision tests, constraint-conflict handling, and rendered performance profiling before relying on doors or gates as guaranteed barriers. Three new levels and targeted swept-contact improvements are present and passed the described automated tests; the requested ten-level expansion and complete collision reliability remain unfinished. The project is runnable in headless checks, while its interactive quality is unverified.

---

# Development session — 2026-11-10: Object-only controls and Snappy Fun Lab

## A. Task summary

This experiment replaces direct rope selection in normal gameplay with selection of movable objects. W/S controls all active reelable ropes attached directly to any selected object; A/D still applies force to selected bodies. The existing particle solver, 28 level layouts, mechanism systems, save format, progression and achievements remain. A separate five-scenario Fun Lab compares the previous Legacy tuning with a stronger Snappy preset. Campaign levels deliberately remain on Legacy until the experiment is evaluated. No human playtest or graphical inspection was performed.

## B. Changes made

- Ordinary click selects one movable object; Shift-click toggles objects; an empty click or Escape clears selection. Fixed anchors cannot be selected. Rope hit-testing and rope-selection outlines were removed. Every fixed physics tick derives a unique list of active, reelable ropes whose endpoint is selected, so a rope attached to two selected bodies is reelled once. Broken ropes are excluded; fixed rigid links are not in the rope list. A level may specify `reelable: false` for a rope. Reeling still uses each rope's length bounds and approximate load limit, with independent response per rope.
- Selected objects keep white rings and directional force arrows. Active attached ropes have a subtle translucent glow behind their tension color, with a red glow for a stalled reel. These are action indicators, not selectable rope highlights.
- `TangleWorld.PRESETS` defines the tunings. **Legacy:** 100 px/s reel speed, 3,500 kg·px/s² approximate reel limit, 350 kg·px/s² horizontal force, 0.999 per-step velocity damping. **Snappy:** 200 px/s, 8,750 approximate reel limit, 700 horizontal force, 0.9995 damping. Both retain the same six contact passes and four rope relaxations. The constants are px, kg and seconds; the existing winch load remains an approximation. Collision restitution was not changed.
- At an initial 250 px/s Snappy setting, a 1,000 kg overload reached minimum rope length before the smoothed load estimate stalled it. Snappy now also throttles shortening of non-elastic ropes when measured deployed material is substantially longer than the commanded rest length, allowing the iterative solver time to respond. This is a strain-based safeguard, not a calibrated maximum-force winch. The reel speed was then lowered to 200 px/s because the fixed-input comparison showed less overshoot than at 250. Legacy behavior is unchanged by that safeguard.
- Fun Lab is available from the main menu and defaults to Snappy. Five separate configurations are selectable: Pendulum, Smooth Lift, Multi-Object Network, Rope Collision, and Elastic Launch, using the existing elastic solver. P or the Preset button switches Legacy/Snappy and reconstructs the same initial geometry and velocities; [ and ] or the test buttons switch scenarios. R restarts and Space pauses. Lab is separate from campaign progression.
- Level hints and stored intended-solution text were updated where they directed players to select a rope; level geometry and mechanics were not redesigned. A scan found levels **3 Two Strings** and **20 Tangle** have more than one reelable rope attached to the same movable object. Their strings can no longer be reeled independently. Both reached their goals in automated game-loop tests with all attached ropes reeling, but the original coordination challenge is simplified and alternatives need design review. Other levels were not exhaustively reviewed for trivialization.

## C. Implementation status

- **Complete within automated scope:** object-only selection, Shift-click toggling, attached-rope derivation and deduplication, preset selection/reset in Fun Lab, all five lab setups, selected-object indicators, campaign Legacy default, and scripted completion of the 28 existing levels.
- **Partial:** Snappy feel and lift smoothness, stalling under different obstacles and masses, elastic launch quality, rope collisions at higher speed, usability at varied render rates, selection cleanup after true deletion/reindexing, and gameplay difficulty. The Snappy strain safeguard is heuristic and has only narrow tests. Tests verify out-of-range selection cleanup; the engine has no supported body-deletion/reindexing API, so stable identity across array compaction is not implemented.
- **Changed:** the suggested 250 px/s reel speed was reduced to 200 px/s after comparison; restitution remains unchanged. Independent reeling of two ropes connected to the same selected object is no longer available, by design. Preset switching is exposed in Fun Lab, not as a campaign setting.
- **Not implemented or verified:** a general no-tunneling guarantee, interactive feel tests, graphical FPS measurements, an automated quality review of all alternative solutions, body deletion with stable IDs, collision restitution tuning, and the seven staged levels still missing from the previous expansion request.

## D. Testing results

Godot 4.6.2, headless on the available machine. No interactive playtest occurred.

- `tests/object_only_lab.gd`: **22/22 PASS** for preset selection and reset, object/rope selection behavior, direct-connection mapping, a shared rope counted once, non-reelable exclusion, simultaneous push/reel, independent stall, selection toggling, clearing, fixed anchors, pause/restart, out-of-range pruning, five lab configurations and relative push strength.
- `tests/object_controls.gd`: **13/13 PASS** for directional force, mass dependence, momentum after release, selection, cancellation, pause/restart, a slider, a wall and a taut rope. `tests/multiselection_check.gd`: **5/5 PASS** for multiple object selections, simultaneous attached-rope reeling, toggle, broken rope exclusion and reset. These are fixed-step simulated inputs, not physical mouse/keyboard playtests.
- `tests/campaign_replays.gd`: **20/20** original campaign levels reached their goals through object selection under Legacy. The eight staged-level game-loop replays (`complex_game_check`, `complex_second_game`, `double_key_check`, `relay_check`, `two_weights_check`, `rising_signal_check`, `westbound_check`, `lower_latch_check`) also passed with object selection. This establishes these scripted routes, not quality, absence of shortcuts or every possible mechanism interaction.
- `tests/snappy_stress.gd`: after the strain safeguard and final 200 px/s tuning, **7/7 PASS**: the 1,000 kg load stalled before minimum length (observed length 113.49 px, smoothed load 15,823.36); the heavier body accelerated less; all five lab scenarios remained finite for two simulated seconds of sustained combined input. Earlier at 250 px/s without the safeguard, that same overload test **failed** by reaching its 40 px minimum. The final five-scenario run took 3.750 seconds wall time for ten total simulated seconds, headless; this is not an FPS result.
- `tests/preset_compare.gd`: same 1 kg suspended setup and fixed inputs. At 0.51 s, Legacy's body was at y=249.1 px and Snappy's at y=183.4 px (smaller y is higher). No downward-velocity or stall ticks were observed in the sampled interval before the minimum length for either preset. Across the full two-second run, maximum actual material length minus commanded length was 13.29 px for Legacy and 21.52 px for final Snappy; at the initial 250 px/s experiment it was 29.64 px. Snappy continued oscillating after reaching minimum length. These measurements show a faster response and greater overshoot, not proof that its feel or oscillation is acceptable.
- `tests/swept_contacts.gd`: **3/3 PASS** for the existing targeted wall/gate checks. They do not establish no tunneling through all walls or ropes, particularly at Snappy speed. Menu, main scene and Fun Lab had short headless smoke runs.
- An initial typed-array assignment in the new lab produced runtime errors; it was fixed and smoke/tests reran without that error. The existing macOS system certificate lookup warning appeared in headless Godot output.

## E. Known issues and reproduction

All unresolved issues in prior entries remain unless explicitly narrowed above.

1. **Possible tunneling and constraint conflicts:** at Snappy speed, move a rope rapidly through a thin wall or another rope, or drive objects against moving doors; the solver still has discrete or sampled cases and can miss contacts. No general no-tunneling guarantee is made.
2. **Snappy overshoot and winch approximation:** reel a suspended object quickly to its minimum length and watch it continue oscillating. The faster preset has greater measured material-length error than Legacy, and the strain safeguard can throttle reeling for non-load reasons such as sharp bends or initialization transients. Elastic ropes do not use that guard. The smoothed tension estimate is not an exact force measurement, and rope material momentum is not conserved when length changes.
3. **Campaign design change:** in Two Strings and Tangle, selecting the common movable endpoint reels both ropes; the former ability to choose one independently is gone. Both scripted routes complete, but the puzzles are less selective and their difficulty has not been human-reviewed. Earlier levels already have documented shortcuts.
4. **Selection identity:** invalid indices are pruned, but physically deleting/reordering entries in `world.bodies` can make a selected index point at a different object. Add stable IDs or explicit remapping before supporting body deletion.
5. **Visual, feel and performance gaps:** no human has checked selection rings, arrows, lab layout, stall feedback, satisfaction, elastic launch, or different render frame rates. Headless timings do not prove 60 FPS. There is no collision-restitution tuning or high-speed comprehensive stress suite.
6. **Expansion backlog:** seven of the 15 requested staged puzzles remain missing. Earlier limitations for plates, doors, gates, network splitting, achievements and signal ordering still apply.

## F. Files changed

- `scripts/world.gd`: configurable Legacy/Snappy tuning and Snappy strain-based reeling throttle; existing solver retained.
- `scripts/game.gd`: object-only selection, attached-rope mapping, action feedback, Fun Lab scenarios and preset controls.
- `scripts/levels.gd`: optional per-rope `reelable` flag.
- `scripts/menu.gd`, `scenes/fun_lab.tscn`: entry point and separate lab scene.
- `levels/levels.json`: hints and intended-solution wording updated for object selection; no level layout intentionally changed.
- `tests/object_only_lab.gd`, `preset_compare.gd`, `snappy_stress.gd`, `campaign_object_check.gd`, `campaign_replays.gd`: new automated checks. Existing staged-level replays, `object_controls.gd`, and `multiselection_check.gd` were adapted to object-only selection.
- `README.md`: updated controls, preset values and lab instructions. Previous development report history remains above.

## G. Recommended next steps

Human-playtest both presets in all five lab scenarios, especially the Snappy lift after it reaches minimum length, elastic launches and rope crossings. Tune or replace the strain-based throttle using a more reliable force/constraint estimate without excessive damping; test high-speed contacts and render-frame independence. Revisit Two Strings and Tangle for object-only play, assess shortcuts across the campaign, and implement stable object identity before adding deletion. Continue the seven outstanding staged puzzles after the control and physics experiment is evaluated.

## H. Final summary

Object-only selection, unique attached-rope control, Legacy/Snappy presets and a five-scenario Fun Lab are implemented and pass targeted automated checks. All 28 existing levels reached their goals in scripted Legacy game-loop tests. Snappy is faster in the measured lift but has greater overshoot; the heavy-load safeguard passed one stress case after an initial failure. Continuous collision safety, human-assessed feel, rendering performance, robust deletion and complete puzzle content remain outstanding. The project is runnable in headless checks; interactive playability and polish are not verified. The next milestone is a human Fun Lab comparison followed by high-speed collision and winch-tuning work.

---

# Development session — 2026-11-10: Motion Puzzles level-design experiment

## A. Task summary

The request was for up to 12 genuinely enjoyable new levels, with verified intended solutions and provisional quality evaluations; fewer were explicitly acceptable if quality could not be established. This session adds **two** experimental Elegant puzzles. Both have automated game-loop completions and restart checks. No human playtest or visual inspection was available, so their actual fun, readability and fairness remain unverified. Ten of the requested 12 design-focused levels were not created. Existing levels, controls, solver, mechanics, save format and progression indices were retained.

## B. Changes made

- Appended a **Motion Puzzles · Snappy** section in level selection after the existing 28 levels. The two new levels opt into the existing Snappy preset through level data; previous levels remain Legacy. `game.gd` reads an optional `preset` when constructing a level. No physics constants or solver algorithms changed.
- Added **The High Arc** and **Elastic Return**, each with a central physical idea, a hint and an intended solution in `levels/levels.json`. Both are marked Elegant. No Combination or Advanced levels were finalized.
- A Combination prototype, **Pendulum Relay**, was tried: swing a heavy ball into a rail slider to hit a switch, then move the target through a shutter. Its first target path was blocked by cross-network rope contact; connecting the fixed anchors made the replay finish. A further check showed the player could directly push the slider, bypassing the pendulum. An attempted sticky latch did not attach as expected and did not prevent that shortcut. The prototype was removed rather than shipping it as a validated puzzle; its quality and latch design need further work.
- Existing goal, selection and mechanism visuals were retained; no impact effects or completion animation were introduced.

## C. Implementation status

- **Complete within automated scope:** two appended level definitions, a chapter label, per-level selection of the existing preset, successful intended-control replays and restart checks for both levels.
- **Partial:** design quality, challenge, clarity, accessibility, movement feel, alternative solutions and difficulty progression. The proposed numerical scores below are provisional reasoning from layouts and automated traces, not ratings derived from people playing.
- **Not implemented:** ten more levels to reach 12; the requested four Elegant, five Combination and three Advanced distribution; human playtesting and graphical FPS measurements; extensive shortcut exploration. Prior known physics and collision limitations remain.
- **Changed:** the new chapter explicitly uses Snappy; earlier campaign levels continue to use Legacy. Existing save indices and the original 20-level achievement condition are unchanged.

## D. Level verification

### 29 — The High Arc

- **Central idea:** build a lateral swing, then reel upward so the target clears a wall and reaches a goal beyond it.
- **Intended solution:** select gold, hold right to build motion, then press W while it rises; release and let the arc carry it into the goal. The tested sequence pressed right at the start, added W at 0.6 s and reached the goal around the first rise.
- **Actual verification:** level loaded in the real game scene; `tests/motion_arc_check.gd` used input actions and observed the actual win/progression update and a restart that restored initial position and cleared selection. Automated completion **passed**. An eight-second test of idle and each of W, S, A and D alone did not reach the goal. This is not an exhaustive multi-key shortcut search.
- **Provisional designer evaluation (1–5):** clarity **4** (visible wall and goal); discovery **3** (the wall suggests an arc but the timing is not self-evident); motion **4** (trace shows a pronounced rise); responsiveness **4** (Snappy produces quick displacement); fairness **3** (timing and collision behavior have not been hand-tested); pacing **4** (the scripted solution is short); originality **3** (a familiar but readable pendulum setup). Scores are hypotheses, not fun measurements.
- **Remaining issues:** actual user timing tolerance, visual legibility, other combined-key shortcuts and whether the wall collision feels fair are untested. The first attempted goal at x=430 was unreachable by the tested sequence; it was moved closer to x=390 before the passing replay.

### 30 — Elastic Return

- **Central idea:** pull the target away from an elastic anchor, release input, and let stored energy return the target across the scene to the goal.
- **Intended solution:** select gold, hold left for about 0.75 s, release, and let the elastic rope carry it right into the goal. The automated trace reached a minimum x of about 230 px and entered the goal after release.
- **Actual verification:** level loaded in the real game scene; `tests/elastic_return_check.gd` used input actions and observed win/progression after release and a reset to the initial state. Automated completion **passed**. Idle, W, S and A alone did not complete in eight seconds. **Known shortcut:** holding D alone eventually completed at approximately 7.93 s, bypassing the pull-and-release idea. An earlier goal position also allowed W alone; moving the goal reduced that shortcut, but the D-only route remains. It is documented rather than blocked by artificially disabling controls.
- **Provisional designer evaluation (1–5):** clarity **3** (elastic rope marker and hint explain the idea, but stored energy is not explicitly visualized); discovery **3** (pull-and-release is an experiment); motion **4** (the trace shows a clear reversal and return); responsiveness **3** (the existing elastic solver can feel soft); fairness **3** (release timing tolerance is untested); pacing **4** (scripted return completes in a few seconds); originality **3** (a compact elastic timing interaction). Scores are provisional and do not represent human enjoyment.
- **Remaining issues:** the D-only shortcut is easy to discover and may undermine the central idea. A redesign should use physical geometry or a different starting configuration rather than disabling direct object control. Elastic energy behavior and visible feedback need human review.

## E. Testing results

Godot 4.6.2, headless, on the available machine; no interactive playtesting was performed.

- `tests/motion_arc_check.gd`: **PASS** for actual input-driven completion and restart. The first goal placement failed and was adjusted before the final pass.
- `tests/elastic_return_check.gd`: **PASS** for input-driven completion after releasing left and for restart. `tests/motion_shortcuts.gd -- elastic`: idle/W/S/A did not complete in eight seconds; **D-only completed**, a known shortcut. At the initial goal placement W-only also completed; the final goal is the revised position.
- `tests/motion_shortcuts.gd`: all five single-input/idle runs for The High Arc did not complete in eight seconds. These are limited checks, not a proof against alternative solutions.
- `tests/object_only_lab.gd`: **22/22 PASS** after the level-loading change. `tests/complex_game_check.gd`: the existing Lock staged completion and restart passed. These are selective regression checks, not a rerun of every prior level in this session.
- `tests/motion_performance.gd`: one headless run took **0.567 s** for two simulated seconds of The High Arc and **0.414 s** for Elastic Return. Rendering is excluded; these are not FPS measurements. The macOS system certificate lookup warning continued during Godot headless runs.
- The removed Pendulum Relay prototype reached its goal in one automated replay after a network adjustment, but the intended central interaction was bypassable by directly pushing its slider; its attempted sticky latch check failed. It is not counted as a delivered or verified level.

## F. Known issues and reproduction

All unresolved issues from earlier entries remain, including discrete rope/obstacle contacts, approximate winch tension and material momentum, network splitting and deletion identity, and missing prior staged content.

1. **Elastic Return shortcut:** select gold and hold D for approximately eight seconds; the target can reach the goal without pulling left and releasing. This may reduce discovery and requires level-design revision.
2. **Physics and feel:** the new chapter uses the experimental Snappy setting. Reeling to minimum length can overshoot and oscillate; fast ropes can tunnel through some contacts. No manual feel, collision or stability assessment was performed for either new puzzle.
3. **Scope and pacing:** only two of 12 requested design-focused levels exist; both are Elegant. Combination and Advanced level variety and a proper difficulty curve are still absent. The earlier staged-level expansion also remains incomplete as recorded above.
4. **Progression/access:** the new chapter follows the existing 28 levels under the existing sequential unlock rule. The tests set the level index directly and did not play through the entire campaign. The Untangled achievement retains its earlier 20-level condition.
5. **Unverified usability:** hints, object selection rings, goal contrast, menu layout, scene transitions, and actual rendered frame rates have not been visually checked in this session.

## G. Files changed

- `levels/levels.json`: appended The High Arc and Elastic Return, with descriptions, Snappy preset, hints and intended solutions. Earlier indices were not changed.
- `scripts/game.gd`: reads the optional level-specific preset before creating bodies and ropes.
- `scripts/menu.gd`: adds the Motion Puzzles chapter label after level 28.
- `tests/motion_arc_check.gd`, `elastic_return_check.gd`, `motion_shortcuts.gd`, `elastic_trace.gd`, `motion_performance.gd`: new automated replays, shortcut probe, diagnostic and timing check. The rejected Pendulum Relay test files and data were removed.
- `README.md`: updated count and new-chapter instructions. Existing report history is preserved above.

## H. Recommended next steps

Conduct a human playtest of these two puzzles and tune timing, readability and fun based on observed behavior. Redesign Elastic Return to make the pull-and-release relationship more valuable without restricting controls, and revisit the Pendulum Relay prototype with a physically meaningful way for the impact to matter. Only then build and verify additional distinct Combination and Advanced levels, preserving short execution and forgiving solutions. Continue collision and performance work before relying on fast or complex rope contacts.

## I. Final summary

**Two levels created; two reached their goals in automated intended-solution tests; two require human playtesting and potential revision.** The delivered replay and restart tests passed, one initial goal placement failed and was revised, and Elastic Return retains a confirmed D-only shortcut. Ten of the requested 12 levels are not implemented. The project remains runnable in headless checks; interactive playability and enjoyment are unverified. The recommended next task is human playtesting and redesign of the shortcut before expanding the chapter.

---

# Development session — 2026-11-10: Complete Motion Puzzles chapter

## A. Task summary

The user requested that every level in the previously requested 12-level design batch be made. The Motion Puzzles chapter now contains **all 12 levels**, with the requested distribution of four Elegant, five Combination and three Advanced. Ten were added in this session; the first two were created in the preceding session. Each has an automated input-driven completion and restart replay. The chapter uses the existing Snappy preset and object-only controls. No human playtest or graphical inspection was performed; reaching the goal in a script does not establish that a puzzle is fun or that its mechanics are necessary.

The existing 28 campaign levels, their indices, controls, save format, progression and achievement logic were preserved. No solver change is included in the final result. Two conservative collision broad-phase optimizations were tried to improve the more complex levels but produced worse timings in a headless run and were reverted. Level geometry, not solver behavior, was adjusted to reduce The Knot's measured cost.

## B. Changes made and level verification

Levels 29–40 are listed below in chapter order. Each **loaded, reached the actual 0.2-second goal condition, updated temporary progression, and passed a restart check** in a headless game-loop replay. The target was finite and did not complete during a two-second idle check for each level. In a separate four-second test with all movable objects selected, none completed by holding W, S, A or D alone. These checks are narrow and are not a proof against combined-input or longer-duration shortcuts. The earlier eight-second test established a D-only shortcut for Elastic Return.

| ID | Level / category | Central idea and tested route | Known concern |
|---|---|---|---|
| 29 | **The High Arc** / Elegant | Push the target right, then reel during the arc to clear a wall. | A short scripted route passes; timing tolerance and visual feel are untested. |
| 30 | **Elastic Return** / Elegant | Pull left, release, and let the elastic rope return the target right. | Holding D alone eventually wins at about 7.93 seconds; this bypasses the intended return. |
| 31 | **Domino Swing** / Combination | Swing the heavy body into a slider and switch, then move the target through the shutter. | The player can directly select and push the slider; the pendulum is not required. |
| 32 | **The Catch** / Elegant | Let the target contact a rope in a separate network, then reel the blue carrier to lift it toward the goal. | The script observes rope contact and goal completion, but does not prove sustained support or judge the catch's feel. |
| 33 | **Rebound** / Elegant | Push into a wall, release and reel as the rope carries the target back left. | The solver has no new restitution; the return is mainly rope/gravity response, not a verified elastic wall bounce. |
| 34 | **The Split** / Advanced | Reel a fragile tether until it breaks, push blue into a switch, then move the released target through the door. | Connectivity changes were observed, but a puzzle requiring newly enabled rope collisions was not established. |
| 35 | **Counterbalance** / Combination | Reel a heavier carrier to lift its connected passenger, then push the target across. | This is a carrier-and-tether lift rather than a demonstrated pulley counterweight; similar earlier layouts exist. |
| 36 | **The Detour** / Combination | Move blue left to a switch, reverse to a second switch, then guide the target through the door. | Closely related to the earlier Double Key layout; novelty is limited. |
| 37 | **Clockwork** / Combination | Put blue on a plate to start a timed door, then guide gold past a moving wall. | The replay completes, but it does not establish that the moving wall changes the solution. The underlying moving-wall contact remains discrete. |
| 38 | **The Elevator** / Combination | Trigger the safety switch and plate; a fan and rotor operate while the target rises on a rail and activates a shutter. | The replay confirms the signals, door and goal, not that the rotor is necessary. It resembles the earlier Rising Signal setup. |
| 39 | **The Transfer** / Advanced | Catch the target on a first network, reel its carrier, then move it into contact with a second rope and the goal. | The replay observes contact with both ropes and completion; it does not establish a stable handoff or sustained support. Headless simulation was slower than real time in one measurement. |
| 40 | **The Knot** / Advanced | Extend each blue tether onto a sticky plate; guide gold through a first door and relay to open the second. | It reuses the earlier Two Weights/Relay structure. Adhesion strengths are high, and multi-network physics was near or slower than real time headlessly. |

The new Combination and Advanced levels also add staged content after the eight earlier staged levels. Some named elements are not proven causally necessary, so this report does not equate their count with 15 fully validated complex puzzles.

## C. Implementation status

- **Complete in automated scope:** 12 level data entries in the requested 4/5/3 category distribution; menu integration and sequential unlock/save checks; 12 successful real-game input replays and restarts; two-second idle checks; four-second individual-input shortcut probes.
- **Partial:** the requested quality bar, distinctiveness, meaningful use of every mechanism, difficulty progression, fairness, visual clarity and performance. Several entries reuse earlier staged layouts or have identified bypasses. No fun or satisfaction claim is supported without human playtesting.
- **Not verified:** exhaustive shortcuts or multi-selection solutions; full-playthrough progression through all 40 levels; 60 FPS; collision reliability under every configuration; rotor necessity in The Elevator or collision-filter necessity in The Split. The seven earlier staged-level backlog items have not been added as a separate set of seven; the new chapter's eight Combination/Advanced entries provide additional staged layouts but several need design work before being considered equivalent in quality.
- **Changed:** The Knot's tether anchors were moved closer to its weights and its rope maxima shortened after a physics-only performance measurement exceeded real time. The intended sequence still passed afterward. Existing levels and solver tuning were not intentionally changed.

## D. Designer quality evaluation

These 1–5 scores are provisional judgments from the arrangements and automated traces, **not human playtest scores**. C=clarity, D=discovery, M=motion, R=responsiveness, F=fairness, P=pacing, O=originality. Low scores identify levels needing revision rather than implying that a passing replay makes them fun.

| Level | C | D | M | R | F | P | O | Main reason for uncertainty or low score |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| The High Arc | 4 | 3 | 4 | 4 | 3 | 4 | 3 | Clear wall/goal; actual timing feel untested. |
| Elastic Return | 3 | 2 | 4 | 3 | 3 | 4 | 3 | Pull/release motion is visible in the trace; D-only shortcut. |
| Domino Swing | 4 | 2 | 4 | 3 | 3 | 3 | 3 | Directly pushing the slider bypasses the swing. |
| The Catch | 3 | 3 | 4 | 3 | 2 | 3 | 4 | Rope contact is observed; catch stability and clarity untested. |
| Rebound | 4 | 2 | 3 | 4 | 3 | 4 | 2 | Return is primarily rope swing, not a measured bumper rebound. |
| The Split | 4 | 3 | 3 | 4 | 3 | 3 | 3 | Break is tested; changed rope-collision behavior is not used. |
| Counterbalance | 3 | 2 | 3 | 4 | 3 | 4 | 2 | Similar earlier carrier lift; not a demonstrated pulley. |
| The Detour | 4 | 2 | 2 | 4 | 3 | 3 | 2 | Similar to Double Key; movement is mostly switch travel. |
| Clockwork | 4 | 2 | 3 | 4 | 2 | 3 | 2 | Moving wall's importance and timer fairness unproven. |
| The Elevator | 3 | 2 | 3 | 3 | 2 | 3 | 2 | Rotor importance unproven; setup resembles Rising Signal. |
| The Transfer | 3 | 3 | 4 | 2 | 2 | 2 | 3 | Both rope contacts are observed; performance and handoff feel uncertain. |
| The Knot | 3 | 3 | 3 | 2 | 2 | 2 | 3 | Multi-stage setup but high physics cost and reused mechanisms. |

## E. Testing results

Godot 4.6.2, headless; no human playtesting, visual inspection or rendered FPS measurement was performed.

- Twelve actual game-loop replays passed completion/progression and restart checks: `motion_arc_check`, `elastic_return_check`, `domino_swing_check`, `catch_check`, `rebound_check`, `the_split_check`, `counterbalance_check`, `detour_check`, `clockwork_check`, `elevator_check`, `transfer_check`, and `the_knot_check` under `tests/`. The Knot's final, shortened-tether geometry was rerun successfully after its first arrangement failed because a weight left the plate. A later proposed anchor placement also blocked the target and failed; the final lower-anchor geometry passed.
- `tests/chapter_idle_check.gd`: **12/12** targets stayed finite and did not complete during two seconds of idle simulation. `tests/chapter_shortcuts.gd`: no W/S/A/D-only completion in four seconds with all movable bodies selected, including a rerun for final Knot geometry. The already known Elastic Return D-only completion takes longer than that window and remains a confirmed shortcut.
- `tests/chapter_progress.gd`: sequential chapter unlock and local save/reload passed with a temporary file. This simulates prior completions; it is not a full interactive playthrough.
- Targeted replays initially found failures: The Transfer's first bridge designs trapped the target; the final arrangement contacted both rope networks and reached the goal. Rebound's initial goal was unreachable by its replay; moving the goal produced a pass. The Split first passed through its goal too quickly to accumulate 0.2 seconds; its goal was repositioned near the rail end and the replay passed. These changes are reflected in the final level data.
- `tests/chapter_performance.gd`, one headless physics-only run before the final Knot shortening: The High Arc **0.564 s**, Elastic Return **0.402 s**, Domino Swing **1.766 s**, The Catch **1.015 s**, Rebound **0.479 s**, The Split **0.111 s**, Counterbalance **0.576 s**, The Detour **1.305 s**, Clockwork **1.532 s**, The Elevator **1.237 s**, The Transfer **3.370 s**, The Knot **5.844 s** for two simulated seconds each. After shortening The Knot's tethers and rerunning `tests/knot_performance.gd`, it measured **2.422 s** for two simulated seconds. Runs exclude drawing and are not FPS measurements; Transfer and final Knot were slower than real time in these particular headless loops.
- The existing macOS system certificate lookup warning appeared in Godot headless output. It did not prevent the listed tests.

## F. Known issues and reproduction

Prior unresolved issues remain, including approximate winch forces and material momentum, discrete/sampled rope contacts, moving-door and gate limitations, network split suppression, stable selection identity, and Snappy overshoot.

1. **Slow multi-network levels:** run The Transfer or The Knot. The measured headless physics loop exceeded real time in the runs above, even before rendering. Frame rate and actual behavior on target machines remain unverified.
2. **Elastic shortcut:** select gold in Elastic Return and hold D for roughly eight seconds to reach the goal without the pull-and-release route.
3. **Bypassed central interaction:** in Domino Swing, directly select and push the slider into the switch instead of swinging the heavy body. The earlier attempted sticky latch did not prevent this and was not shipped.
4. **Weak or repeated designs:** Detour, Clockwork, Elevator and Knot reuse parts of earlier staged puzzles. Rotor necessity, moving-wall necessity, sustained rope transfer and post-split collision use have not been demonstrated. These levels are implemented and reachable, not certified as genuinely enjoyable or mechanically deep.
5. **No comprehensive shortcut or playtest coverage:** a four-second single-key probe is limited. A player may find faster combined-key paths, and no actual human has evaluated difficulty, clarity, timing tolerance, accessibility, or satisfaction.

## G. Files changed

- `levels/levels.json`: ten new Motion Puzzle entries appended after the two from the prior session; final positions, hints, categories and intended solutions recorded as data.
- `tests/domino_swing_check.gd`, `catch_check.gd`, `rebound_check.gd`, `the_split_check.gd`, `counterbalance_check.gd`, `detour_check.gd`, `clockwork_check.gd`, `elevator_check.gd`, `transfer_check.gd`, `the_knot_check.gd`: new completion/restart replays.
- `tests/chapter_idle_check.gd`, `chapter_shortcuts.gd`, `chapter_progress.gd`, `chapter_performance.gd`, `knot_performance.gd`: idle, shortcut, progression and timing checks. Existing motion-level replays were extended to assert restart.
- `README.md`: current 40-level count, chapter routes and known limitations. Earlier report history remains above this entry.

## H. Recommended next steps

Human-playtest the complete chapter, beginning with the slow Transfer and Knot levels. Revise Domino's direct-slider bypass and Elastic Return's D-only route without disabling ordinary controls. Give Split an interaction that actually depends on changed network collision filtering; make the Clockwork wall and Elevator rotor demonstrably consequential; redesign repeated staged layouts for stronger originality. Profile rendered frame rates and improve multi-network collision performance, then continue the general high-speed collision and solver-stability work documented earlier.

## I. Final summary

**Twelve of twelve requested Motion Puzzle levels are now created and reached their goals in automated game-loop replays; all twelve passed restart and limited idle/shortcut checks.** All twelve require human playtesting; at least six have specific design or performance concerns listed above. One confirmed longer-duration shortcut remains. The project is runnable in the tested headless environment, but no claim of human-verified enjoyment or 60 FPS is made. The next milestone is the playtest and revision pass, especially for the slow multi-network levels and bypassable mechanics.

---

# Development session — 2026-11-10: Experimental Gameplay Lab

## A. Task summary

The request was for a separate, accessible lab with Pulse, Squeeze and Interlock, plus a fair comparison of their gameplay. All three scenes are implemented in a shared experimental scene and each reached its goal in an automated input replay. Pulse's release-to-restore behavior is isolated to its experiment; campaign progression, save data, levels and normal controls were not intentionally changed. Squeeze has a confirmed shortcut that bypasses reeling, so its intended requirement that the player deliberately reshape the network is **not established**. No human playtest occurred, and subjective enjoyment cannot be determined from these results.

## B. Changes made

- Added `scenes/experimental_lab.tscn`, accessible through **Experimental Gameplay Lab** on the main menu. The on-screen arrows or [ and ] switch experiments; R restarts and Menu returns to the title. Completion is local to the lab and does not call campaign completion or achievement APIs.
- Added `levels/experiments.json`, loaded through the existing level construction path. It contains the three arrangements, hints, goal regions and Snappy preset. The original campaign level catalog and solver were not rewritten.
- **Pulse:** while W is held, selected objects' directly attached ropes contract through the existing force-limited world step at a configurable 160 px/s. When W is released, previously engaged ropes increase their deployed rest length toward the initial value at a configurable 150 px/s. Lengthening introduces slack and does not directly push endpoints. Ropes selected later can contract while earlier released ropes restore. On-screen CONTRACT/RELEASE text distinguishes the phases. The experimental branch is not used in campaign or the existing Fun Lab.
- **Squeeze:** three movable connected circles begin with a vertical span larger than a 70 px opening; two flexible ropes can be retracted via gold. A zero-gravity region makes the starting shape visible and removes gravity as an implicit folding input. The intended replay compacts, selects all three, and pushes the network through the opening toward the goal.
- **Interlock:** the target is tethered in one network, and a second network has a movable rope endpoint. Moving blue right while extending its rope changes the obstacle's path; gold can then travel toward its goal. The setup starts as a route obstruction, not a topologically knotted pair. Rope/rope contact and network filtering are the existing implementations.

## C. Implementation status

- **Complete within automated scope:** lab menu entry, three selectable/restartable setups, separate local completion, Pulse contraction and automatic restoration, and three intended-input replays reaching their goals. Tests also confirm temporary progress is not changed by completion.
- **Partial:** Squeeze as a required reeling/shape puzzle; Interlock's general collision reliability and true topological depth; Pulse's rhythm/fun value; visual comprehension and interaction quality; exhaustive shortcuts, performance and human playtesting.
- **Changed:** Interlock is a mutually obstructing route rather than an initially topologically interwoven knot. Squeeze's goal is near the right boundary, so the tested push settles against that boundary to accumulate the goal dwell.
- **Not verified:** human enjoyment, no-tunneling guarantees, all input/selection combinations or mobile controls. Existing solver limitations remain.

## D. Experiment results and provisional comparison

All scores are **provisional designer hypotheses**, not measured player enjoyment. The first six columns rate higher as better; Frustration rates **1 = low, 5 = high expected frustration**. They are based on the scripted behavior and known limitations only.

| Experiment | Control simplicity | Responsiveness | Clarity | Discovery | Satisfaction | Replayability | Frustration | Rationale and limitations |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Pulse | 4 | 4 | 3 | 3 | 3 | 3 | 2 | One hold/release gesture visibly changes commanded length and the replay reaches the goal after release. Whether its rhythm feels better than standard reeling is untested by people. |
| Squeeze | 3 | 4 | 3 | 2 | 2 | 2 | 3 | The compact-and-cross replay works, but simply pushing the target or all objects right also wins. The current puzzle therefore does not prove that deliberate reeling or spatial planning is required. |
| Interlock | 3 | 3 | 3 | 4 | 3 | 3 | 4 | Target-only S+D became obstructed near the other network; moving blue first opened the tested route. The initial setup is not a true knot, and contact predictability at other speeds is unproven. |

### Pulse

- **Interaction and solution:** select gold; push right, hold W to shorten its rope, then release W so the rope extends while the target swings over the wall into the goal.
- **Tests:** `tests/experiments_replay.gd -- 0` passed contraction, observed extension after release, actual goal completion, unchanged temporary progression and reset. `tests/pulse_cycles.gd` passed three cycles: rest length 210 px contracted to approximately 183.5–183.8 px and returned to 210 px each time; experiment navigation rebuilt its state. `tests/experiment_shortcuts.gd -- 0` did not complete during five-second idle, target-W, target-D, all-D or all-W+D trials.
- **Limitations:** the replay establishes one press/release solution, not that repeated rhythm is necessary for the puzzle or that the interaction feels immediate or satisfying. The existing Snappy strain/force estimates remain approximate.

### Squeeze

- **Interaction and solution:** select gold and reel both attached ropes to compact the three-body network; Shift-select the two blue bodies and push the group through the opening. `tests/experiments_replay.gd -- 1` passed the rope-length checks, observed all three bodies beyond the barrier, actual goal completion, unchanged temporary progression and reset. The replay's per-tick circle-versus-passage-wall check reported a maximum 0.00 px penetration at sampled end-of-step positions; it does not prove continuous collision safety.
- **Confirmed shortcut:** `tests/experiment_shortcuts.gd -- 1` reached the goal with target-only D and with all-selected D, without reeling. The ropes and body contacts naturally rearrange the network while it is pushed. All-selected W+D also completed, but includes reeling and is a valid alternative rather than evidence of a bypass. The level meets an automated reachability test but **does not meet the requested requirement that deliberate rope retraction/extension be necessary**.
- **Attempted revision:** adding a fixed rigid cross-link prevented the simple folding but the attempted rotation-and-cross replay became stuck at the passage; that revision was reverted. The current flexible-rope setup was kept playable and is explicitly partial rather than adding an invisible control restriction.

### Interlock

- **Interaction and solution:** select blue, hold S+D to move its rope endpoint to the right, then select gold and use S+D to pass into the goal. `tests/experiments_replay.gd -- 2` passed endpoint movement, target movement past the original obstruction, actual completion, unchanged temporary progression and reset.
- **Obstruction check:** `tests/interlock_baseline.gd` applied S+D to gold alone for eight simulated seconds. It did not win; gold ended around x=412.81, the blue endpoint moved to x=436.49, and the closest sampled distance between the two ropes reached 4.00 px (the combined rope diameter). This supports that the other network obstructed the tested route, but does not establish every collision is stable or that the networks are topologically interlocked. Five-second idle, W-only, D-only and all-selected W+D trials did not win.
- **Limitations:** the existing rope solver is discrete in important cases. Longer or faster manipulations can tunnel, snag or inject energy, and no exhaustive alternative-route or separation proof was performed.

## E. Tests and measurements

- The three `tests/experiments_replay.gd -- 0/1/2` runs passed their specified goal, reset and isolation checks. The Squeeze replay passed after moving the goal nearer the boundary; the earlier goal was crossed too quickly to satisfy the 0.2-second dwell. The Pulse replay passed after moving its goal far enough that the tested completion occurred after release; its first placement completed before the release stage.
- `tests/pulse_cycles.gd` passed three repeated contraction/restoration cycles and navigation/reset. `tests/pulse_isolation.gd` passed a campaign check: after W release, the campaign rope held its shortened 205.47 px command rather than returning to its initial 230 px length.
- `tests/object_only_lab.gd` passed its 22 checks and the existing Lock staged completion/restart replay passed after integration. This is selective regression testing, not a replay of the entire campaign in this session.
- `tests/experiment_shortcuts.gd` exposed the Squeeze target-only and all-selected D shortcuts described above. Pulse and Interlock's reported five-second trials did not reach their goals; `tests/interlock_baseline.gd` separately tested target-only S+D for eight seconds.
- `tests/experiments_performance.gd` reported Pulse **0.585 s**, Squeeze **0.440 s**, and Interlock **2.052 s** wall time for **up to** 240 fixed ticks. Squeeze completed early in its measurement, so its duration is not directly comparable. These are one headless run, exclude rendering and do not measure FPS. Interlock's measured loop is approximately real time before rendering and needs profiling.
- Godot 4.6.2 printed the existing macOS certificate lookup warning in headless runs. No interactive playtest or visual check was performed.

## F. Known issues and reproduction

All unresolved issues in earlier report entries remain.

1. **Squeeze bypass:** select only gold and hold D. In the five-second test, gold reached the goal without reeling because the flexible network folded and followed through the passage. Selecting all bodies and holding D also completed. The intended deliberate rope-shape challenge is not yet verified.
2. **Discrete network contact:** move the Interlock ropes rapidly through each other or toward walls. Existing segment contacts are not fully swept and may tunnel or inject energy. The tested path is not a general no-tunneling guarantee.
3. **Pulse force and material approximations:** hold W against a heavy obstruction or repeatedly reel around geometry. Existing tension estimation and the Snappy stretch safeguard are approximate; deployed rope mass changes without full material momentum conservation. Restore adjusts commanded material length, not a separate physical winch spool.
4. **Goal and performance:** Squeeze's tested goal dwell is achieved near the right boundary; Interlock's headless timing leaves little time for rendering. Neither layout has been visually or interactively balanced.
5. **Existing backlog:** seven of the earlier separately requested staged puzzles were never added as a distinct set, and prior level-design, collision, achievement and stable-selection-ID limitations remain documented above.

## G. Files changed

- `scenes/experimental_lab.tscn`: isolated experimental entry scene.
- `levels/experiments.json`: the three data-driven experiments and configurable Pulse rates.
- `scripts/game.gd`: experiment loading, local completion, navigation, Pulse hold/release behavior and feedback, while preserving existing campaign branches.
- `scripts/menu.gd`: main-menu entry.
- `tests/experiments_replay.gd`, `experiment_shortcuts.gd`, `interlock_baseline.gd`, `pulse_cycles.gd`, `pulse_isolation.gd`, `experiments_performance.gd`: replays, probes, isolation and timing checks.
- `README.md`: lab access and control instructions. No prior level or solver file was removed; earlier report history remains above.

## H. Recommended next steps

Human-playtest Pulse and Interlock first: Pulse offers the clearest reduction in control complexity, while Interlock's baseline demonstrates a physical obstruction that the staged move resolves. Rebuild Squeeze's geometry so actual rope-length adjustment is needed without invisible control restrictions, then replay and test shortcuts again. Before using Interlock for a larger game, strengthen swept rope contacts and profile rendered performance. Compare the three ideas with players under the same instructions rather than treating these provisional scores as evidence of fun.

## I. Final summary

Three experiments are implemented and each reached its goal in an automated replay; Pulse's repeated restore and campaign isolation also passed. Squeeze's intended requirement remains incomplete because two simple D-only shortcuts were confirmed, and Interlock's no-tunneling behavior is not guaranteed. The lab is runnable in headless tests, but no interactive quality or satisfaction claim is made. Recommended next task: human-test Pulse and Interlock and redesign Squeeze around a physically necessary rope-length change.

---

# Development session — 2026-11-10: Campaign layout audit and targeted redesign

## A. Task summary

The request was to audit all existing campaign levels, redesign weak geometry without changing the physics or controls, and verify intended solutions and simple strategies. All **40 levels were audited** with the target selected and W held for up to 15 simulated seconds. **16 of 40** completed under that test, all in the first 20. Two weak levels were redesigned under their original IDs; the other 38 were preserved. This is a partial overhaul, not a claim that the remaining weak levels are good. A complete pre-change geometry record, including objects, anchors, ropes, goals, obstacles, mechanisms and available hints/solutions, is in `reports/LEVEL_AUDIT.md`; the original data is preserved in `reports/levels_before_overhaul.json`.

## B. Changes made

- **Level 1 — First Tug:** the old arrangement had one target directly below its anchor and a goal directly above it; target-only W completed in 1.02 simulated seconds. The new layout adds a movable blue switch object, a closed sliding shutter between target and goal, and a low stopper that keeps blue from blocking the shutter. Push blue left into the switch, then select gold, push right and reel to swing through the open route. The shutter and goal are positioned so the closed shutter blocks the direct contraction route. Existing mechanisms and Legacy tuning are used. This is more complex for a first level and requires usability review.
- **Level 3 — Two Strings:** the old centered goal and symmetric anchors let both attached ropes pull the target into the goal in 0.71 seconds. The new left anchor, farther side goal, low wall and rope maxima make an indirect route possible: select gold, extend both ropes, push right along the lower route, then reel while pushing to rise over the wall. The tested solution reaches the goal at approximately 4.68 seconds including the extension stage. Both strings are still controlled together as required by the existing object-only controls.
- No other level data, level title/ID, core physics, tuning, control, achievement or save format was changed. A programmatic comparison against the snapshot found exactly IDs 1 and 3 changed and all 40 titles/indices retained. Existing single-W-based test scripts were updated or scoped to the 18 unchanged early levels; the staged replacements are covered by `tests/overhaul_replays.gd`.

## C. Implementation status

- **Complete within tested scope:** baseline target-only W audit of all 40 levels, detailed baseline geometry inventory, two data-only redesigns under existing IDs, actual game-loop solution and restart replays for both, and the listed 15-second shortcut checks.
- **Partial:** the overall overhaul, design quality, alternate shortcuts, difficulty progression, collision safety and user experience. Thirty-eight levels were preserved, including **18 confirmed simple hold-W solutions**: 14 remaining target-W wins and four unchanged early levels whose tested solution is selecting another movable object and holding W. No human playtesting occurred.
- **Not implemented:** redesigns of the remaining weak layouts, exhaustive per-object/multi-key exploration for all 40 levels, and rendered performance/feel validation. A level failing the target-W test is not automatically interesting.

## D. Level audit and verification

The table records original target-only W behavior and the current disposition of every ID. “Hint only” means the original data did not contain a full intended sequence. For unchanged levels 2, 4–20, the existing single-object-W replay passed again this session; for unchanged levels 21–40, prior-session replays are recorded in earlier report entries but were not repeated in full this session. Every level loaded and advanced one fixed step this session. The full original geometry and explicit untested fields are in `reports/LEVEL_AUDIT.md`.

| ID and original name | Original hold-W observation | Current state | Original documented intent or hint | Current verification | Shortcut / remaining issue |
|---|---|---|---|---|---|
| 01 First Tug | target W completed | redesigned | Hint only: Select the gold circle, then hold W or Up. | Current staged replay passed | Current 15-second matrix: none of the tested strategies won. Redesigned: open a shutter with blue, then swing gold through. |
| 02 Swing | target W completed | preserved | Hint only: Reel out and in as the circle swings. | Current unchanged-level replay passed | Target W wins.  |
| 03 Two Strings | target W completed | redesigned | Hint only: Select gold to reel both connected strings together. | Current staged replay passed | Current 15-second matrix: none of the tested strategies won. Redesigned: extend both strings, move right, then reel over the low wall. |
| 04 Passenger | target W did not complete | preserved | Hint only: Select blue and reel in; it carries the gold circle. | Current unchanged-level replay passed | Another object W wins.  |
| 05 Around the Wall | target W completed | preserved | Hint only: Reel in to lift clear of the obstacle. | Current unchanged-level replay passed | Target W wins.  |
| 06 Updraft | target W completed | preserved | Hint only: The blue region applies an upward force to circles and rope. | Current unchanged-level replay passed | Target W wins.  |
| 07 Float | target W did not complete | preserved | Hint only: Select blue and reel in to help it lift gold. | Current unchanged-level replay passed | Another object W wins.  |
| 08 Sideways | target W completed | preserved | Hint only: Purple regions redirect gravity for both circles and rope. | Current unchanged-level replay passed | Target W wins.  |
| 09 On Rails | target W completed | preserved | Hint only: The gold slider can travel only along its rail. | Current unchanged-level replay passed | Target W wins.  |
| 10 Push and Pull | target W did not complete | preserved | Hint only: Reel the rope to lift the blue circle and its linked passenger. | Current unchanged-level replay passed | Another object W wins.  |
| 11 Round and Round | target W completed | preserved | Hint only: The anchor moves around its circular track; reel while it turns. | Current unchanged-level replay passed | Target W wins.  |
| 12 Moving Target | target W completed | preserved | Hint only: Time your lift as the wall moves aside. | Current unchanged-level replay passed | Target W wins.  |
| 13 Sticky Situation | target W completed | preserved | Hint only: Pink surfaces catch sticky circles; strong force can release them. | Current unchanged-level replay passed | Target W wins.  |
| 14 Stretch | target W completed | preserved | Hint only: The purple-marked string stretches and stores energy. | Current unchanged-level replay passed | Target W wins.  |
| 15 Snap | target W completed | preserved | Hint only: The ! rope turns red as its overload timer fills. | Current unchanged-level replay passed | Target W wins.  |
| 16 The Hammock | target W completed | preserved | Hint only: The lower green bridge and the target rope are separate networks. | Current unchanged-level replay passed | Target W wins.  |
| 17 Divide and Conquer | target W completed | preserved | Hint only: The fragile connector changes network membership when it snaps. | Current unchanged-level replay passed | Target W wins.  |
| 18 Counterweight | target W did not complete | preserved | Hint only: The heavier circle needs more force to accelerate. | Current unchanged-level replay passed | Another object W wins.  |
| 19 The Machine | target W completed | preserved | Hint only: The target follows its rail while its anchor turns. | Current unchanged-level replay passed | Target W wins.  |
| 20 Tangle | target W completed | preserved | Hint only: Select gold to reel both ropes; use air and gravity to steer. | Current unchanged-level replay passed | Target W wins.  |
| 21 The Lock | target W did not complete | preserved | Push the heavy blue circle right until it rests on the plate against the low stop.; Once the door opens, select the gold target; hold S and D to travel along the rail to the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 22 The Updraft Switch | target W did not complete | preserved | Push the blue circle into the amber switch.; Select the gold circle and push right as the fan lifts it through the open shutter to the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 23 Double Key | target W did not complete | preserved | Push the blue circle right into the right switch.; Reverse it and push left into the other switch, opening the door.; Select gold; hold S + D to move along the rail through the doorway. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 24 The Relay | target W did not complete | preserved | Push blue onto the pressure plate to start the first timed door.; Select gold and guide it right through the amber switch.; The switch opens the second door; continue right to the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 25 Two Weights | target W did not complete | preserved | Push the left weight right onto the left plate.; Push the right weight left onto the right plate; the two plates open the door.; Select the target; hold S and D to move through. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 26 Rising Signal | target W did not complete | preserved | Push blue left into the safety switch, then right onto the floor plate to power the fan.; Allow the fan to lift gold into the amber exit switch, opening the door.; Select gold, then reel out and push right into the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 27 Westbound | target W did not complete | preserved | Push blue left to strike the switch and open the shutter.; Select gold, then reel out and push left through the gate and shutter into the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 28 Lower the Latch | target W did not complete | preserved | Select the blue weight and reel it out until blue settles on the plate.; Select gold, then reel out while pushing right through the open door. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 29 The High Arc | target W did not complete | preserved | Push the target right to build a swing.; Reel in during the rising arc so it clears the wall and overlaps the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested.  |
| 30 Elastic Return | target W did not complete | preserved | Push gold left to stretch the elastic rope.; Release the controls and let the stored energy carry it back across to the goal. | Prior-session replay passed; current load smoke only | Known D-only win. D-only completion was observed previously. |
| 31 Domino Swing | target W did not complete | preserved | Select the heavy suspended ball and push it into the slider to strike the switch.; Select gold and hold S + D to pass the opened shutter and reach the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Directly pushing the slider bypasses the intended pendulum. |
| 32 The Catch | target W did not complete | preserved | Allow the target to land on the rope from the separate network.; Select the blue slider and reel to raise the supporting rope, then nudge gold toward the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Prior rope contact passed; sustained support unproven. |
| 33 Rebound | target W did not complete | preserved | Push gold right into the wall.; Release the push and reel in as it rebounds left toward the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Wall bounce is not established; rope drives the return. |
| 34 The Split | target W did not complete | preserved | Select gold and reel until its fragile tether breaks.; Push blue right into the switch to open the door.; Select gold and push it right along the rail into the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Network split tested; collision-filter necessity unproven. |
| 35 Counterbalance | target W did not complete | preserved | Select blue and reel in to lift the target through their connecting string.; Select gold and push right to swing the pair toward the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Carrier lift resembles an earlier level. |
| 36 The Detour | target W did not complete | preserved | Push blue left, away from the goal, to hit the left switch.; Reverse and push it right into the second switch.; Select gold and hold S + D to pass through the door. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Switch layout resembles Double Key. |
| 37 Clockwork | target W did not complete | preserved | Push blue onto the plate to start the timed door.; Select gold and hold S + D, passing the door and moving wall before the timer ends. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Moving-wall necessity unproven. |
| 38 The Elevator | target W did not complete | preserved | Push blue left into the safety switch, then right onto the pressure plate.; The activated fan and rotor raise the target on its rail. Gold triggers the shutter and rises into the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Rotor necessity unproven. |
| 39 The Transfer | target W did not complete | preserved | Allow gold to land on the first network’s rope.; Reel the first blue carrier and push gold toward the second rope and the goal. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Both rope contacts observed; handoff/performance need work. |
| 40 The Knot | target W did not complete | preserved | Select the left blue weight and use S + D to move it onto its plate.; Select the right blue weight and use S + A to move it onto the other plate.; Select gold and use S + D to cross the first door, trigger the relay and pass the second door. | Prior-session replay passed; current load smoke only | Other inputs not systematically tested. Multi-network performance and high-strength adhesive need work. |

### Redesigned-level quality assessment

Scores are provisional designer judgments from geometry and automated traces on a 1–5 scale, **not human playtest results**. Categories are Clarity, Discovery, Geometry, Interaction, Satisfaction, Fairness and Variety.

| Level | Clarity | Discovery | Geometry | Interaction | Satisfaction | Fairness | Variety | Explanation |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| First Tug | 3 | 3 | 4 | 3 | 3 | 3 | 3 | Switch and shutter create a separate first decision and the target must swing through; a switch in level 1 may be less clear for a new player. No interactive feedback is available. |
| Two Strings | 3 | 4 | 4 | 4 | 3 | 3 | 4 | Slack, wall height and anchor placement are consequential to the tested route. The one-second-scale timing and object-only reeling of both ropes need human fairness testing. |

## E. Testing results

All tests were headless on Godot 4.6.2; **no interactive playtesting or visual inspection occurred**.

- `tests/overhaul_audit.gd` ran actual game physics and goal detection with the target selected and W held for up to 15 simulated seconds for each original level. **40/40 ran with finite targets; 16 triggered completion**. Individual results are retained in `reports/audit_w_0.json`, `_10.json`, `_20.json` and `_30.json`. W completion is an audit finding, not a failed test.
- Before integration, both candidates were tested in the actual game loop for idle, target W, every other movable object W, all W, all S/A/D, all W+A/W+D/W+S for 15 simulated seconds. First Tug additionally tested target S/A/D and target W+A/W+D/W+S. **None of the listed trials completed either final candidate.** Two Strings has only one movable object, so its all-object trials are identical to target-only trials. Results are in `reports/candidate_strategies_1.json` and `reports/candidate_strategies_3.json`. These do not rule out timed or other creative shortcuts.
- `tests/overhaul_replays.gd`: **2/2 passed** staged input, actual completion/progression and restart. `tests/overhaul_campaign_check.gd`: **40/40** levels loaded, advanced one step, had finite targets and had not completed at that point. `tests/chapter_progress.gd`: sequential unlock and temporary-file save/reload passed.
- Existing regression scripts: `tests/campaign_replays.gd` **18/18** unchanged early-level replays; `tests/levels_check.gd` **18/18** unchanged rope-based replays; `tests/campaign_object_check.gd` passed redesigned Two Strings and unchanged Tangle; `tests/integration.gd` passed new First Tug unlock/restart; `tests/object_controls.gd` **13/13**; and `tests/pulse_isolation.gd` passed. These do not replay all 40 levels' intended routes after this change.
- Candidate iteration was not blindly accepted: the first wall layout for First Tug failed the intended replay; a switch-and-shutter revision initially blocked its own moving door, and a stopper/switch reposition fixed the tested path. The initial Two Strings timed sequence failed to clear its wall; anchor, wall and timing adjustments produced the tested pass. An earlier First Tug wall-only candidate was completed by all-selected W+D in 1.42 seconds and was replaced.
- `tests/overhaul_performance.gd`: First Tug **0.631 s** wall time and Two Strings **1.465 s** wall time for two simulated seconds each, in one headless run without rendering. This is not an FPS measurement. The recurring macOS system certificate lookup warning appeared in Godot headless runs.

## F. Known issues

All unresolved physics, collision, performance, achievement and experiment limitations in earlier entries remain. In particular:

1. **Most of the early campaign is still weak.** Select the target and hold W in levels 2, 5, 6, 8, 9, 11–17, 19 or 20; the baseline run completed. In 4, 7, 10 and 18, an unchanged-level replay selected another object and held W to complete. These 18 are priorities for the next geometry pass.
2. **Unverified difficulty and clarity.** Both redesigned routes pass at fixed input timings, but no human has checked discoverability, visual legibility, recovery, or whether First Tug is too complex for level 1. The matrix does not exclude all timed or multi-object shortcuts.
3. **Existing collision limits persist.** Fast ropes, moving obstacles, split networks and competing constraints can still tunnel, jitter or inject energy. The redesign does not change these systems. Prior performance reports identify slow multi-network levels, particularly Transfer and Knot.
4. **Unchanged layouts are not certified.** Levels that failed target-only W may still be trivial or confusing, and only one-step loading plus historical replays—not a new full playthrough—was performed on all unchanged later levels. Known prior issues such as Elastic Return's D-only shortcut and Domino Swing's direct-slider bypass remain.

## G. Files changed

- `levels/levels.json`: geometry, hints and solutions for IDs 1 and 3 only.
- `reports/LEVEL_AUDIT.md`, `reports/levels_before_overhaul.json`, `reports/audit_w_*.json`, `reports/candidate_strategies_*.json`, `reports/overhaul_candidates.json`: baseline inventory, snapshot and measured shortcut outcomes.
- `tests/overhaul_audit.gd`, `overhaul_shortcuts.gd`, `overhaul_candidate.gd`, `overhaul_two_candidate.gd`, `overhaul_search.gd`, `overhaul_replays.gd`, `overhaul_campaign_check.gd`, `overhaul_performance.gd`: new or updated audit, candidate, verification and timing tools. Future audit runs write `current_w_*.json` rather than overwriting the retained baseline.
- `tests/integration.gd`, `campaign_object_check.gd`, `campaign_replays.gd`, `levels_check.gd`, `level_check.gd`: updated or scoped to the new staged paths and unchanged levels.
- `README.md`: audit reference. Core solver and game controls were not changed. Earlier report history remains above.

## H. Recommended next steps

Human-playtest First Tug and Two Strings first, revising onboarding, timing and legibility based on actual observations. Then redesign the remaining 18 confirmed single-W early layouts in small, varied groups, testing target/other/all-object input matrices and staged solutions before integration. Audit longer and multi-key shortcuts in later levels, and continue collision and rendered-performance work without changing the fundamental controls.

## I. Final summary

**40 levels audited; 2 redesigned; 38 preserved; 20 verified by game-loop solution replays in this session (the two redesigns plus 18 unchanged early levels).** The other 20 loaded and have prior-session replay evidence but were not fully replayed this session. At least **18 unchanged levels still have a confirmed single-object hold-W solution**; other trivial paths remain possible. Both new solution/restart tests and the stated shortcut checks passed; candidate attempts that failed were refined as described. The project is runnable headlessly and preserves progression, but the campaign-wide quality overhaul and human playtesting remain incomplete. Next: playtest these two designs and continue the remaining early-level redesigns.

---

# Development session — 2026-11-10: Traveling Ramp, Borrowed Pulley and Rope Deflector prototypes

## A. Task summary

The request was to test the central physical interaction of each of three concepts before building a playable puzzle, keep the work outside campaign progression, and preserve normal controls and physics unless a real bug required correction. Three focused physics tests were run first. Their observed interactions then informed three small playable prototypes in a separate menu-accessible scene. All three reached their goals in automated input replays. No campaign level data was changed, no object control was disabled, and no user playtesting occurred. Stowaway and Indirect Slingshot remain concepts only.

## B. Changes and architectural decisions

- **Physics Prototypes** is a separate scene reachable from the main menu. Its arrows or [ / ] select a prototype, R restarts, and Menu returns. It inherits the existing object selection, Shift-click, W/S reeling and A/D force controls. Completion is local and does not call the campaign progression/achievement APIs.
- Prototype geometry is stored separately in `levels/physics_prototypes.json`. Borrowed Pulley's rope is initialized along a visible polyline above a pillar, with its particle previous positions equal to initial positions. This is an initial configuration, not a scripted force or per-frame position animation. Its two visible rails constrain the driver horizontally and the light target vertically using the existing slider mechanic.
- The initial pulley physics test exposed a genuine contact defect: rope segments entered the inside of the pillar at corners even though the sampled particles did not penetrate. An **opt-in** `precise_segment_walls` correction was added to `world.gd`: when enabled, segment interiors receive an additional rectangle-contact position correction within the existing iterations. It is enabled only for the Borrowed Pulley prototype. The default is false, so campaign levels retain their prior contact path. This is a discrete positional correction, not swept continuous collision detection or a general no-tunneling guarantee.
- No switches, hidden goal gates, artificial impulses or disabled direct object controls were added to force the solutions. The deflector physics test initially tried a preset test velocity; the final test and playable replay start at rest and use a short real D input instead.

## C. Implementation status

- **Complete within targeted automated scope:** three separate-network/obstacle interaction demonstrations, three corresponding goal replays, prototype navigation and reset, and progress-state isolation.
- **Partial:** general pulley collision safety, steady load behavior, friction/energy behavior, difficulty, shortcut resistance, general rope deflection and all visual/human evaluation. Passing a single configured simulation is not proof that the solver is reliable for all masses, speeds or shapes.
- **Changed:** Borrowed Pulley uses an already-routed starting rope and existing rails; it does not test the harder action of casting an initially straight rope around an obstacle. The deflector's supporting rope has fixed ends, so its test does not yet ask the player to reshape that network.
- **Not implemented:** Stowaway and Indirect Slingshot, full swept rope collision, player playtesting and campaign integration.

## D. Prototype and physics results

### 1. Traveling Ramp

- **Central interaction:** a rope joining a fixed anchor to a movable blue carrier belongs to a different network from the unconnected gold object. Gravity places gold on the rope; reeling blue raises the endpoint and changes the rope's slope.
- **Minimal test:** `tests/prototype_interactions.gd -- ramp` passed. It observed separate network IDs, contact while the rope was being reelled for 139 fixed ticks, a 93.5 px change in the rope midpoint between the sampled positions, and gold's horizontal velocity changing from +233.9 to −324.4 px/s. This shows contact and a direction change in this setup, not a general friction or energy-conservation proof.
- **Playable replay:** `tests/prototype_replay.gd -- 0` waited for contact, selected blue, and held W. The rope changed shape, gold entered the goal, restart cleared selection and the in-memory campaign/achievement arrays stayed unchanged. The W phase took about 2.35 simulated seconds after a 1.5-second initial wait.
- **Known shortcut/limitation:** `tests/prototype_shortcuts.gd -- 0` found that selecting gold and holding A also completes within five seconds; the intended ramp manipulation is not required. Idle, target-W, target-D and all-selected W+D did not complete in the same five-second window. Enjoyment and readability are untested.

### 2. Borrowed Pulley

- **Central interaction:** a rope starts routed over the pillar. Selecting the left blue driver and holding A pulls its end left; tension around the pillar lifts the lighter gold body on a vertical rail.
- **Minimal test and defect:** `tests/prototype_interactions.gd -- pulley_baseline` with the original discrete contact path failed the strict segment check: 119 segment/step samples entered the pillar's interior, with maximum intersecting segment length 0.79 px, despite zero recorded particle penetration. This is a sampled corner-penetration finding, not a claim that a rope passed entirely through the pillar. The command deliberately exits with failure.
- **Opt-in repeat:** `tests/prototype_interactions.gd -- pulley` passed its five-second sampled check with zero segment intersections against the pillar inset by 0.1 px, zero recorded particle penetration, finite state, about 72 px of net driver displacement and 95.6 px of maximum load rise. The particle index nearest one corner changed from 11 to 14, consistent with material sliding around that corner. The load oscillated: although it rose, it ended near y=255 px after starting at y=260 px, so the test does **not** demonstrate a steady hoist or guarantee no snagging under other conditions.
- **Playable replay:** `tests/prototype_replay.gd -- 1` selected blue and held A, observed more than 20 px of lift and no sampled segment crossing before gold's actual goal completion, and passed restart/progress-state checks. The tested goal was reached after about 1.14 simulated seconds.
- **Known shortcut/limitation:** target-only W also completed within five seconds, as did all-selected W+D. The prototype therefore demonstrates tension redirection but does not require the player to use the blue driver. The optional contact fix is not continuous collision detection; fast motion or different geometry can still tunnel or inject energy.

### 3. Rope Deflector

- **Central interaction:** gold begins in a separate network above a fixed-ended rope. A brief D input accelerates gold; it contacts and travels along the rope, then leaves it with a redirected trajectory.
- **Minimal test:** `tests/prototype_interactions.gd -- deflector_input` passed with real force input from rest. Gold contacted the rope for 44 sampled ticks across approximately 0.38 of its segment-index span, then separated by more than 40 px. Its sampled vertical velocity changed from +116.1 px/s before contact to −84.7 px/s after leaving. This demonstrates the requested collision/slide/release in this specific configuration, not a general no-sticking or no-tunneling property.
- **Playable replay:** `tests/prototype_replay.gd -- 2` used a 0.5-second D push, observed 44 contact ticks, a 0.38 rope-span change, separation from the rope, goal completion at about 1.49 simulated seconds, and reset/progress-state isolation.
- **Known shortcut/limitation:** holding target-D continuously also completes within five seconds; a brief D push is the intended action, but timing is not required by that simple check. All-selected W+D also completed. The rope ends are fixed and the player cannot tune the deflector angle in this first prototype.

## E. Testing and observed performance

All tests ran headlessly with Godot 4.6.2. No human playtest or visual inspection was performed.

- The three targeted tests `prototype_interactions.gd -- ramp`, `-- pulley` and `-- deflector_input` passed after the pulley contact correction. `-- pulley_baseline` intentionally fails the strict segment check as described above. The first deflector geometry/velocity attempt slid on the rope but did not leave it; it was revised before the passing input-driven configuration.
- `tests/prototype_replay.gd -- 0`, `-- 1`, and `-- 2` passed actual goal detection, relevant physical-stage checks, restart and in-memory campaign/achievement state checks. `tests/prototype_navigation.gd` passed next/previous wrap behavior, selection reset and confirmation that the extra contact mode is enabled only for Pulley.
- `tests/prototype_shortcuts.gd`: ramp target-A completed; pulley target-W and all-W+D completed; deflector target-D and all-W+D completed. Other listed individual trials did not reach their goal in five seconds. These are limited probes, not exhaustive shortcut analysis.
- Regression: `tests/overhaul_campaign_check.gd` loaded and advanced all **40/40** campaign levels; `tests/overhaul_replays.gd` passed the two redesigned campaign paths; `tests/object_only_lab.gd` passed **22/22**; `tests/swept_contacts.gd` and `tests/mechanism_safety.gd` each passed **3/3**. This is selective regression coverage, not a full human campaign replay.
- `tests/prototype_performance.gd`, one headless run: Traveling Ramp **1.287 s wall / 2.000 s simulated**; Borrowed Pulley **0.455 s / 1.150 s** until goal; Rope Deflector **0.524 s / 1.725 s** until goal. The simulated durations differ and rendering is excluded, so these are not comparative FPS results.
- The recurring macOS certificate lookup warning appeared in headless Godot output. No current script error was observed in the final listed runs.

## F. Known issues and reproduction

Earlier unresolved issues remain, including sampled/discrete rope contacts, approximate winch forces and material momentum, split-network suppression, stable selection IDs, existing level shortcuts and unverified rendering performance.

1. **Pulley contact is not universally safe.** Move the rope quickly or alter the pillar/rope geometry; the opt-in segment correction is positional and discrete. Even the passing test only samples the end of each fixed step and allows 0.1 px at the pillar boundary. The original contact path remains vulnerable to corner penetration as demonstrated by `-- pulley_baseline`.
2. **Pulley oscillation and pre-routing.** Hold A after the load reaches the goal or try larger masses. The tested load rises and falls substantially; the prototype is not a stable hoist, and it begins already wrapped around the pillar.
3. **Intended interactions are bypassable.** Select gold and hold A in Traveling Ramp, or select gold and hold W in Borrowed Pulley. Both can reach their goals without the intended blue-control sequence. Rope Deflector completes with a sustained D rather than requiring a short impulse.
4. **Deflector and network constraints.** The deflector rope has fixed anchors; the user cannot yet set its angle. Contact at other speeds and geometries can still tunnel, snag or inject energy.
5. **No subjective validation.** Timing, readability, satisfaction, visual layout, goal fairness, input accessibility, mobile behavior and rendered frame rate have not been assessed by a player.

## G. Files changed

- `scripts/world.gd`: opt-in segment-interior wall contact correction for the demonstrated pulley corner-penetration bug; default collision behavior remains unchanged.
- `scripts/physics_prototypes.gd`, `scenes/physics_prototypes.tscn`: separate prototype navigation, rendering, local goal detection, and optional initial rope path construction using the existing controls/solver.
- `levels/physics_prototypes.json`: three prototype arrangements, starting path, hints, presets and goal regions; no campaign entries were edited.
- `scripts/menu.gd`: entry to the prototype scene.
- `tests/prototype_interactions.gd`, `pulley_geometry_search.gd`, `prototype_replay.gd`, `prototype_navigation.gd`, `prototype_shortcuts.gd`, `prototype_performance.gd`: focused physics demonstrations, design probe, input replays, isolation/navigation, shortcut and timing tests.
- `README.md`: prototype access, intended actions, limitations and later concepts. Previous development-report entries are preserved above.

## H. Recommended next steps

Playtest all three prototypes with the user before choosing one for further work. Investigate a physically necessary ramp or pulley action that does not disable direct controls; allow the deflector rope to be repositioned and test whether the change affects the outgoing path. Develop full continuous/swept rope-versus-obstacle contacts and test loading/unloading, varied masses and momentum before relying on a pulley in campaign puzzles. Keep Stowaway and Indirect Slingshot as concepts until separately requested.

## I. Final summary

Three focused interactions and three playable experimental goal replays passed targeted automated tests, with a real pulley corner-penetration defect requiring an opt-in correction. The baseline pulley strict check failed as expected, and the first deflector attempt failed to release before revision. The interactions are verified only for the tested configurations; there are known simple goal shortcuts, possible contact instability and no human fun assessment. The project remains runnable in headless checks and the campaign was not modified. The next milestone is user playtesting followed by stronger rope collision and prototype design work.

---

# Development session — 2026-11-10: Prototype gameplay review and redesign proposals

## A. Task summary

The user reported that the three Physics Prototypes fail the gameplay test because holding a single direction can complete each. They requested geometry-based redesigns without changing controls, force strengths, or adding arbitrary restrictions, and explicitly asked to review the proposed decisions **before implementation**. This entry records the existing evidence and the proposals. No prototype, campaign level, physics or control implementation was changed in this session; the proposed redesigns are **not implemented or verified**.

## B. Failure analysis and proposed decisions

### Traveling Ramp

- **Why the current layout fails:** gold starts at (300, 150), while the goal is centered at (250, 200) with radius 30. A leftward push followed by gravity can carry the unconnected target into that nearby goal without manipulating blue's rope. The previous `prototype_shortcuts.gd -- 0` run confirmed target-only A completion within five seconds.
- **Proposed physical decision:** place the target on an initially low, approximately level rope, with the goal on a visibly higher landing. The player must decide when to raise the blue endpoint while gold is supported, then let gold travel toward the landing without overshooting. The intent is that horizontal target force alone cannot supply the required elevation from the initial configuration; the changing support height and slope should do useful work.
- **Why it matters:** selecting and reeling the blue carrier changes the target's available height and the direction in which gravity carries it. The layout must allow direct pushes as alternatives but avoid putting the goal on their immediate fall path. This is a design hypothesis; actual interactions, reaching the landing and single-input alternatives have not been tested.

### Borrowed Pulley

- **Why the current layout fails:** the target is one endpoint of the routed rope and constrained to a vertical rail directly beneath the goal. Selecting blue and holding A follows the entire intended lift with no further decision. The previous test also showed target-only W can shorten the same rope and reach the goal, bypassing blue.
- **Proposed physical decision:** keep a routed rope over the pillar, but attach its lifted end to a blue carrier rather than directly to gold. Gold is a separate, freely controllable object resting on that carrier. Put the landing and goal laterally away from the lift path. The player pulls the other endpoint to raise the carrier while keeping gold aboard, then decides when to transfer gold sideways onto the landing. W on gold remains available but has no rope to reel; A/D still works normally.
- **Why it matters:** the pulley creates elevation and a temporary moving support; the subsequent transfer has a reason beyond waiting for the rope to lift directly into the goal. The carrier/object contact, safe rope wrapping and the absence of single-key bypasses are unverified. Existing rope and body contacts may not support this arrangement reliably.

### Rope Deflector

- **Why the current layout fails:** gold starts at (230, 120), the rope is fixed, and the goal at (670, 270) lies on the trajectory produced by sustained D. The prior `prototype_shortcuts.gd -- 2` run confirmed target-only D completion. Although a shorter D input also demonstrated sliding and release, the level never asks the player to choose the rope's shape or release moment.
- **Proposed physical decision:** put the goal above the target's starting height and make one end of the deflecting rope a visibly movable carrier. The player positions that end to set a contact slope, then switches to gold and gives it a push so it meets the rope and leaves toward the elevated goal. Horizontal force remains unrestricted; the geometry should require a vertical trajectory change unavailable from horizontal force and gravity alone.
- **Why it matters:** the player chooses the surface angle before launch, then reads the outgoing motion; changing the angle should produce measurably different exit velocities. This is not established until the existing solver is tested with the movable endpoint and controls, including all-selected A/D and W/S combinations. It must not depend on tunneling or energy injection.

## C. Implementation and verification status

- **Complete:** inspection of the current prototype data and prior test results; documentation of proposed decisions and their reasons.
- **Not implemented:** all three proposed layouts and their playable solutions. No new simple-input, stability, goal-reachability or human-playtest results exist for the proposals.
- **Prior automated evidence only:** the current Traveling Ramp had target-only A completion; current Borrowed Pulley had the intended driver-A completion and a target-only W shortcut; current Rope Deflector had target-only D completion. These are previous-session results, not newly executed tests. The previous interaction measurements and collision caveats remain in the preceding report entry.
- **Scope:** no campaign level, prototype layout, control, force or solver was modified. The only file changed in this session is this report.

## D. Planned verification after review

For any approved redesign, first check the central contact in isolation, then replay the intended actions through the actual game loop to goal and restart. Compare target-only and all-selected A/D/W/S and common simultaneous combinations over a documented interval; inspect whether the obstacle, ramp adjustment or pulley support actually contributes to the observed route. Track wall/rope penetration, network contact, finite positions and elapsed time. Treat all failures and shortcuts as results, not as grounds for hidden restrictions. No claim of fun will be made without user playtesting.

## E. Known issues and recommended next steps

The currently shipped three prototypes retain their known one-input solutions and previously documented discrete rope collision, pulley oscillation, pre-routing, fixed deflector and performance limitations. The newly proposed ramp, loose target/carrier pulley and movable deflector are hypotheses only: the geometry could still be bypassed, fail to support the target, tunnel, or be unrewarding. The next step is to review the three player decisions before implementing or testing candidate layouts. Existing report history remains unchanged above.

---

# Development session — 2026-11-10: Ramp and deflector redesign trials

## Scope and status

The user approved experimental implementation of Traveling Ramp and Rope Deflector, while postponing Borrowed Pulley and all campaign changes. Two candidate layouts were constructed as isolated test fixtures and exercised with the existing world solver and the actual prototype game loop. **Both candidates are rejected for promotion to the playable prototype menu:** each has an unintended continuous two-key shortcut. The original three menu experiments, Borrowed Pulley, all campaign levels, physics, forces and controls remain unchanged. These candidates demonstrate interactions but do not meet the requested gameplay standard. No human playtest or fun assessment was performed.

## Traveling Ramp

The candidate uses a separate flexible support rope between a fixed point at (180, 110) and a movable endpoint on a vertical rail at x=600. Gold starts above the rope at (400, 120); its goal is (230, 110), radius 30. The planned decision is to watch gold roll down the initially sloped support and reel its right endpoint upward while the target has acquired momentum, reversing the slope and carrying it back toward the goal. The rope belongs to a different network from gold.

- **Intended path, verified in the actual prototype game loop:** wait 1.0 s, select blue, hold W for up to 3 s; goal detection completes at 4.18 s. The isolated fixed-step solver saw rope contact during the path. These results demonstrate one replay, not general reliability.
- **Counterfactual:** an isolated test raising the endpoint immediately did not reach the goal in 8 s; waiting 2 s before raising it also failed. With otherwise identical reeling, starts at 0.75, 0.875 and 1.0 s completed; 0.5, 1.125, 1.25, 1.5, 1.75 and 2.0 s did not. This sampled timing sensitivity risks frustration; it does not establish the full range of solutions.
- **Rejection:** select blue and gold together and continuously hold W+A. In the actual game loop this completed in 1.88 s, without waiting for or responding to gold's physical state. The test does not prove every player will find it, but it directly violates the intended state-dependent decision.
- **Other shortcut probes:** idle; target-only A, D, W, S, W+A, W+D, S+A, S+D; blue-only W or S; and both-selected A, D, W, S, W+D, S+A and S+D did not complete within 8 simulated seconds. These probes do not rule out other shortcuts.

## Rope Deflector

The candidate adds a movable rail endpoint to the separate rope and uses a short ledge to hold gold until launched. Gold starts at (130, 180), blue starts at (560, 300), and the goal is (535, 345), radius 15. The player can change the endpoint height by reeling its attached ropes. The proposed route lowers blue with S, selects gold and gives a short D push, allowing the gold object to hit and leave the rope.

- **Interaction:** with the endpoint lowered for 1.5 s, a 0.5 s D push sent gold into the rope near (428, 371), with measured velocity approximately (343, 473) px/s. The overlap probe recorded separation near (495, 380), velocity approximately (295, -278) px/s. Afterward gold moved toward (534, 347), where it also encountered the movable endpoint. The test observes a departure under this sampled collision test; it is not a guarantee against tunneling or sticking in other circumstances.
- **Angle comparison:** with the same launch but the endpoint raised, gold was near (499, 161) at 3.0 s; with it lowered, near (534, 347). The raised case had not cleanly departed the rope by 6 s in that probe. These positions show substantially different paths, not a validated range of outgoing trajectories at every angle.
- **Intended path, verified in the actual prototype game loop:** select blue, hold S for 1.5 s, select gold, hold D for 0.5 s and release. Goal detection completed at 3.08 s. Isolated replays using S durations of 0.5, 0.75, 0.875, 1.0, 1.125, 1.25, 1.5, 1.75 and 2.0 s before the same launch also completed.
- **Rejection:** select blue and gold together and continuously hold S+D. The actual game loop completed in 2.51 s without requiring the player to observe the rope angle or choose a launch moment. An isolated fixed-step replay completed in 2.24 s. The two paths are not claimed to have identical intermediate states.
- **Other shortcut probes:** idle; target-only A, D, W, S, W+A, W+D, S+A, S+D; blue-only W or S; and both-selected A, D, W, S, W+A, W+D and S+A did not complete within 8 simulated seconds. Holding D on gold alone also failed for 30 simulated seconds, though it passed within 12.4 px of the goal center and therefore merits further investigation. These probes do not rule out other shortcuts.

## Tests, errors and limits

All timing uses a 1/120-second physics step and the existing local goal rule requiring 0.2 s of continuous overlap. The actual game-loop probes selected objects through `select_at`, pressed the existing input actions and called the prototype's physics process; separate probes called the same world solver directly. No scripted object velocities, altered forces, disabled controls or modified physics were used. The fixture replays are automated, not interactive playtests. The sampled comparisons are limited to the listed starts, contacts and inputs; no frame-rate measurements, extensive collision-stability audit or visual inspection were performed. Godot 4.6.2 printed the existing macOS system-certificate lookup error in headless runs; the listed probes otherwise completed without observed script errors.

## Files changed

- `tests/fixtures/traveling_ramp_candidate.json`, `tests/fixtures/rope_deflector_candidate.json`: rejected candidate configurations, retained for reproducible investigation; they are not wired into the menu or campaign.
- `tests/ramp_candidate_probe.gd`, `tests/deflector_candidate_probe.gd`: sampled support and angle/contact diagnostics.
- `tests/prototype_redesign_probe.gd`: isolated solver shortcut and solution probe, with optional selection and duration arguments.
- `tests/prototype_redesign_scene_probe.gd`: replays intended and shortcut paths through the prototype game loop and selection/input handling.
- `tests/prototype_redesign_timing_probe.gd`: sampled reeling-time sensitivity.
- `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; prior history preserved.

## Known issues and next steps

Neither redesign meets the requirement that a player make a meaningful physical-state decision: the continuous combination shortcuts above are reproducible. The ramp's observed successful window is also narrow. The old menu prototypes retain their previously documented single-key shortcuts. The deflector's proximity to the blue endpoint and the goal raises further readability and contact-reliability questions, and it has not been assessed by a human. Do not promote these candidates without a new design and fresh physics, shortcut and player testing.

For a future Borrowed Pulley concept, investigate a rope wrapped around a fixed corner that lets the player redirect a moving object's momentum, choosing when tension transfers through the bend and when the rope peels free, instead of hoisting a carrier to a landing. Whether the existing discrete contacts can support that interaction remains completely untested; no Borrowed Pulley work was performed in this session.

---

# Development session — 2026-11-10: Glancing Blow physical-challenge experiment

## Design before implementation

The proposed challenge was to move a free gold object into a goal above it in a zero-gravity chamber. Ordinary horizontal force on gold cannot directly supply the vertical displacement, and gold has no attached rope to reel. A blue object begins off to one side and is attached to a fixed anchor by a flexible rope. The intended discovery was that a short horizontal push gives blue momentum while the tether bends its path; a glancing collision can transfer upward momentum into gold. The intended decision was when to release the push so the tethered body meets gold at a useful angle and speed. The open arrangement was intended to make the collision and its consequences readable, with no added gates, switches, artificial movement or control restrictions. Interest and satisfaction remain unverified by a person.

## Implementation and status

One candidate, **Glancing Blow**, was implemented as an isolated data fixture and exercised through the existing physics and prototype game loop. Its zero-gravity region is (0, 0)–(800, 420); the fixed anchor starts at (350, 100), blue at (200, 250), gold at (480, 210), and the goal at (520, 120), radius 25. Blue's rope starts at length 213, with normal reeling enabled. There are no new obstacles. All controls and forces are unchanged.

The first alignment placed gold at (480, 240). The measured blue collision was nearly horizontal and failed to provide useful upward motion. Gold was moved 30 px upward to align the same glancing-collision idea; no obstacle was added and no solver change was made. The revised layout produced the physical interaction and a successful intended replay, but **failed the puzzle-quality requirement**: selecting blue and holding D continuously also completes the goal. It was therefore not added to the playable prototype menu or campaign. The fixture remains for reproducible inspection, not as an approved playable puzzle.

## Actual test results

All results below are automated, using Godot 4.6.2 and 1/120-second physics steps. No human playtesting, rendered FPS test or subjective assessment was performed.

- **Intended replay, actual prototype game loop:** select blue, hold D for 0.25 s, then release. Blue makes contact with gold and goal completion occurs at approximately 3.15 s. This is one deterministic replay; it does not establish that the timing is pleasant or generally robust.
- **Interaction and counterfactual:** with the tether, the brief push caused blue to contact gold and gold's y coordinate reached -2.28 px during a six-second run. In the same isolated solver setup with the rope removed only for that test, blue missed gold and gold stayed at (480, 210). This establishes a tether-dependent contact for the tested input, not a proof that all other direct routes are impossible.
- **Rejected shortcut, actual game loop:** select blue and hold D. The same goal completes at approximately 1.42 s. The solver-only shortcut probe also found blue S+D completes at 1.45 s. These continuous inputs do not require the player to judge the release or collision state.
- **Other held inputs, solver-only 8-second samples:** idle; gold-only A, D, W, S, W+A, W+D, S+A, S+D; blue-only A, W, S, W+A, W+D, S+A; and both objects selected with A, D, W, S, W+A, W+D, S+A or S+D did not complete. Gold-only A did contact blue, so direct object control can still create interactions; the samples are not an exhaustive impossibility proof. Runs stop upon completion and otherwise last 8 simulated seconds.
- **Collision observation:** with the 0.25-second push, first proximity contact was around 1.78 s at blue (459, 238), gold (480, 210). Gold subsequently rose to about (508, 156) at 3 s. The physical solver is discrete; this does not prove safe collision behavior for all speeds or geometries.
- **Errors:** the headless runs printed the recurring macOS system-certificate lookup error. During test-script development two GDScript type-inference parse errors were encountered and corrected; the final listed probes ran. No new game crash was observed.

## Known issues and limitations

1. **One-key completion:** select blue and hold D; the candidate completes without the planned release decision. Holding S+D also completes. This is a fundamental design failure, not merely a missing shortcut test.
2. **Open upper boundary:** in longer probes gold and blue can travel above y=0. The zero-gravity region ends there, so gravity changes outside it; that continuation was not designed as part of a puzzle and is not suitable evidence of a clean chamber.
3. **Reachability is not a quality claim:** the measured goal overlaps, timing, trajectory transfer and counterfactual do not establish legibility, fairness, fun or universal stability. No exhaustive search of player inputs was performed.
4. **No playable promotion:** the new candidate is test data only. Existing prototype demonstrations and campaign content remain as they were; prior known shortcuts remain unresolved.

## Files changed

- `tests/fixtures/momentum_transfer_candidate.json`: isolated candidate layout and zero-gravity data.
- `tests/momentum_transfer_probe.gd`: push-duration and collision trajectory diagnostics.
- `tests/momentum_transfer_shortcuts.gd`: 8-second held-input solver probes and short-push replay.
- `tests/momentum_transfer_scene.gd`: intended and held-D replays through prototype selection, input and game-loop goal detection.
- `tests/momentum_transfer_counterfactual.gd`: compares the same short push with and without the tether in the test world.
- `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; previous history is preserved.

## Recommended next steps

Preserve the successful glancing-collision demonstration, but do not promote this layout. Revisit the challenge from a new physical relationship that makes the relevant state or timing observable and consequential even under continuous inputs; do not patch this layout with extra obstructions. Before proposing another candidate, account for chamber boundaries and test direct-control alternatives. A human should assess any future candidate only after its intended interaction, completion and obvious shortcuts have been verified.

---

# Development session — 2026-11-10: Sideways analysis and three design proposals

## Scope

Inspected the current campaign data and game/physics code, then ran targeted automated replays of Sideways through the actual game loop. No level, physics, control, prototype or campaign data was changed. The concepts below are proposals only: none has been implemented, solved, shortcut-tested or playtested. The user's positive assessment of Sideways is a human gameplay observation; the analysis below distinguishes measured behavior from interpretations and design hypotheses.

## Verified Sideways implementation

Sideways is currently the eighth item in `levels/levels.json`. It contains one fixed anchor at (300, 65) and one movable gold target at (300, 300), radius 16, default mass 1 kg. A single ordinary, flexible reelable rope connects them, initial length 235 px, minimum 85 px and maximum 330 px. The level adds no special walls or other bodies. The standard floor and left/right world walls remain. The goal is centered at (380, 210), radius 35. A win requires the target center to come within 51 px of the goal center (target radius plus goal radius) for 0.2 s; the target initially starts about 120.4 px from the goal center.

The purple field is a rectangle from (180, 80) to (530, 410), with gravity (450, 0) px/s²: rightward, with no downward gravity inside. The fixed anchor starts above the field, while the target begins inside it. Outside the field the default gravity is (0, 700) px/s². Gravity is chosen separately by position for each movable body and each interior rope particle, so the rope can simultaneously span regions with different acceleration. The field replaces default gravity; it does not add rightward gravity on top of downward gravity.

The level uses the Legacy preset: base reel speed 100 px/s, with force-dependent shortening and the specified length bounds; horizontal player force is 350 kg·px/s². For the 1 kg target inside the field, held A applies 350 px/s² left against the field's 450 px/s² right, yielding 100 px/s² right before constraint and collision effects; D adds to the rightward acceleration. Selection is object-based: selecting gold makes its one attached rope reel with W/S, while A/D applies horizontal force. Releasing a key leaves the existing motion and rope length to evolve under the simulation.

## Actual replays and interpretation

The following used `scenes/main.tscn`, selected gold through the game selection function, used the normal input actions and called the level physics loop at 1/120 s. Progress was redirected to a temporary file. Held-input trials ran for up to 10 simulated seconds, ending upon a win. They are deterministic automated samples rather than interactive human playtests.

| Continuous input | Observed result |
| --- | --- |
| Idle | No win within 10 s; at 10 s gold was approximately (525, 141). |
| W | Win at 0.625 s, gold about (387, 206), rope length 173 px. |
| A | Win at 1.12 s, gold about (384, 237), rope length 235 px. |
| S or D | No win within 10 s. |
| W+A | No win within 10 s. |
| W+D | Win at 0.57 s. |
| S+A | Win at 5.48 s. |
| S+D or W+S | No win within 10 s. |

For example, with no input, at 1 s gold was approximately (492, 207), moving right and upward, and by 2 s it was approximately (488, 25), outside the purple region and moving back downward. With W, at 0.5 s gold was approximately (356, 228) with rope length 185 px, and subsequently met the goal rule. With S, the rope reached its 330 px maximum and the target settled near the field's right edge rather than the goal within the sampled interval. The A-only win is consistent with the field still exerting a net rightward acceleration while the rope redirects motion upward, although the full trajectory also depends on rope constraints and momentum.

**Important distinction:** the player's account establishes that active adjustment can be enjoyable; the measured starting layout does **not** require ongoing decisions for every completion. Both W alone and A alone win from the tested starting state. The prior report already recorded the W shortcut; this session confirms it and also finds the A-only path. No claim is made that the shortcuts diminish the user's play experience or that held-input testing measures fun.

The design ingredients that plausibly support engaging active play are: the rope converts sideways acceleration into a curved path; W and S change the reachable arc and tension; A and D can oppose or reinforce the field; momentum makes the result depend on the current position and velocity; and leaving the field changes acceleration again. These are grounded in the implementation and the sampled paths. Whether any particular moment is satisfying or cognitively meaningful remains a design interpretation, not an automated test result.

## Proposal 1 — The Watershed

**Physical problem:** guide a tethered target toward a goal near the meeting line of two neighboring horizontal-gravity regions, one pushing right and the other left. A fixed anchor lies above and to one side, so the field boundary cuts through the target's available rope arc. The target and portions of the rope can experience different fields at once.

**What the player learns and does:** the boundary is not a wall: crossing it reverses the horizontal acceleration and can drain or redirect the target's sideways momentum. Extend to enter the other field on a wide arc, use a short horizontal correction when crossing, and retract as the target approaches the useful part of the arc. Depending on the current position and velocity, S creates room for the crossing, W changes the arc, and A/D can oppose or assist the current field. The meaningful decision is whether the target is approaching the boundary with enough momentum to cross or should first build a different arc.

**Why this could be interesting:** the player reads a moving force boundary and a changing tether shape instead of performing a sequence of locks. The intended anti-shortcut property is that neither a fixed rope length nor continuous contraction follows the goal arc under both field directions. This is a hypothesis: no coordinates, completion route, feasibility, trajectory comparison or held-input results have been established. Adjacent-zone boundaries and rope particles under different accelerations require testing.

## Proposal 2 — The Floating Counterpart

**Physical problem:** place a heavy gold target and an upward-buoyant blue object in a short rope chain connected to a fixed anchor. The goal lies off to one side, where the blue object's upward pull and gold's downward weight can create a controllable arc rather than simply raising the target into the goal.

**What the player learns and does:** buoyancy acts on blue while gravity acts on both bodies, so their tension and relative positions change as the rope lengths change. Selecting gold reels the gold–blue rope; selecting blue reels both ropes attached to blue under current object-only controls. The player could lengthen the link to let blue move ahead, shorten it when the bodies form a useful angle, and apply a horizontal push to one body to bias the coupled motion. Retraction, extension and selection affect leverage differently as the bodies exchange height and momentum.

**Why this could be interesting:** the player manages a moving partner and a coupled system whose shape is also the mechanism. The intended requirement is to use the changing relationship between the two bodies, rather than hold a single direction until the target drifts into the goal. This is unverified: an automatic lift or single held input may solve an actual layout, and buoyancy, mass, reeling both ropes on blue, and achievable trajectories must all be checked before claiming a puzzle exists.

## Proposal 3 — Wind in the Line

**Physical problem:** an anchored rope and its gold endpoint begin mostly outside a narrow fan region; an intermediate section of rope can enter the airflow while gold stays outside. The goal is positioned so airflow on the rope, together with the target's momentum, can bend the route toward it.

**What the player learns and does:** the fan acts on rope particles as well as bodies, so deployed rope can catch the airflow and transmit a pull to gold even without the target entering the fan. Extend to expose more of the line, use horizontal movement to place the bowed rope in the current, then retract or let it move as its tension changes. The player would decide when there is enough bend and velocity to redirect gold and when reeling would remove the useful exposed section.

**Why this could be interesting:** the object being manipulated is the rope's distributed shape, and the force is applied at a different place from the goal. The intended geometry would make direct pushing and one fixed held input miss, while allowing multiple physically understandable trajectories. These are design hypotheses, not guarantees: fan forces are applied per particle by the existing solver, so force scaling, exposure, stability, actual success and shortcut resistance need focused testing. The concept requires no new fan or rope physics.

## Recommendation

Review the three concepts before implementation. For any chosen concept, first demonstrate its central interaction under existing controls, verify a real solution and compare alternatives; report any automatic route or unstable behavior rather than patching it with arbitrary obstacles. No proposed design can honestly be said to rule out predetermined single-input trajectories until it has an actual layout and has been tested. The only file changed in this session is this appended development-report entry; previous history is preserved.

---

# Development session — 2026-11-11: In-game level editor

## 1. Task summary

The requested priority was an in-game visual editor using the existing Tangle simulation, with local custom-level storage and no campaign changes. An editor scene, editing model, visual canvas and isolated playtest were added and connected to the main menu. Headless interaction and simulation checks pass for the specific cases below. **The editor is partial and has not been interactively GUI-tested**; it should not yet be considered fully verified or complete against every requested feature. The existing game physics, campaign level data, progression and achievements were not modified.

## 2. Changes made and architecture

- `Level Editor` opens a blank design. A dropdown selects object, target, anchor, goal, rope, elastic, breakable, rigid-link, wall, adhesive, moving-wall, fan, gravity-zone, slider, rotor, plate, switch, door, gate or signal-connection tools. Canvas code handles clicks, dragging, rectangle resizing, two-click rope creation, selection, Shift multiselection, deletion, duplication, grid, snapping, wheel/pinch zoom and middle/Space drag pan. The inspector exposes context-specific numeric fields, rope type, switch mode and physics preset. Rope density and thickness are explicitly identified as unavailable.
- The editor model owns a data dictionary independent of the live simulation and snapshot-based undo/redo. Object deletion remaps rope/link endpoints and removes their connections; trigger and bound mechanism deletion also updates the directly associated editor signals. A trigger can be connected to multiple doors, fans and rotors; edit-mode dashed lines indicate bindings. Mechanisms use the existing named-signal implementation and are not physical ropes.
- Playtest deep-copies the design and constructs the real `TangleWorld` through `Levels.populate` and `TangleMechanisms.configure`; normal game selection and movement code run in an isolated `game.gd` subclass with local goal detection. Editor-only object gravity scales, initial velocities and per-rope reel speed/force are applied to the resulting existing solver objects. Reset rebuilds that simulation; return discards it and reveals the untouched design. The playtest scenario does not call campaign progression/achievement completion. **Do not write simulated positions or rope breakage back into the editor model.**
- Custom files are versioned JSON wrappers (`format: tangle-custom-level`, version 1) in `user://custom_levels`. New, Save, Save As, Load, file rename/duplicate and confirmed delete UI were added. File names are restricted; load checks the wrapper, version, size, target, goal, endpoints and a range of object, region, rope and mechanism shapes before replacing the design. The editor can import campaign entries and supported Experimental Gameplay Lab entries such as Squeeze as separate copies. Pulse is omitted because its special automatic rope-release behavior is not implemented by the generic playtest.
- Documentation and a short in-editor help dialog describe controls and limitations. The Compatibility renderer and core world solver remain unchanged.

## 3. Implementation status

- **Partial, implemented with targeted automated coverage:** canvas object placement, drag, rectangle creation/resizing, two-click rope creation, deletion with endpoint cleanup, undo/redo, JSON save/load, import of a Sideways copy, real-world playtest, reset/return, selected force and rope settings, field/fan/moving-wall setup, and a plate driving a door/fan/rotor. The tests use synthetic input events or direct scene methods, not a person operating the GUI. Real `user://` access in an unrestricted end-user session and every file-manager dialog remain unverified; the file round-trip test used an isolated temporary directory.
- **Partial, implemented but not comprehensively tested:** other tools and inspector fields, elastic/rigid-link authoring, sticky surfaces, slider/rotor manipulation, switches/gates, multiselection/duplicate, mouse-wheel/pinch zoom and pan, signal deletion/remapping, save-as and file-management dialogs, import of all other campaign and supported experiment configurations, and malformed-file validation. Imported mechanisms are preserved, but timer and logic authoring are not exposed. Not every malformed nested configuration is guaranteed safe.
- **Not implemented:** adjustable rope density/thickness, configurable outer world boundaries, automatic alignment guides, visual authoring of timers/logic, and a visual path-drag handle for tracks or moving mechanisms (their coordinates/offsets are editable numerically). There is no explicit goal-placement cursor preview before clicking. Editable rope compliance is exposed rather than a separately calibrated stiffness unit. Custom-level UI does not provide a standalone level browser outside the editor.
- **Changed/limited:** campaign data can be loaded as a copy, but level-specific behavior outside the generic data loader is not guaranteed to match the original. Pulse is intentionally excluded. The editor uses a compact dropdown toolbar and a single inspector rather than the suggested fixed tool palette. No campaign level was generated or modified.

## 4. Testing results

Godot 4.6.2 headless runs, all final listed runs exited with zero failures:

- `tests/level_editor_check.gd`: 19 checks passed: synthetic canvas target/anchor/goal placement, rope creation, drag, undo/redo, field/fan/moving-wall creation, rectangle resize, temporary-directory save/load, playtest creation, forced rope break and restoration, object deletion/undo, Sideways data copy, and invalid JSON/unsupported-version rejection without changing the current design. This is not an interactive GUI test; breakage was explicitly triggered by the test rather than induced by tension.
- `tests/level_editor_mechanism_check.gd`: 10 checks passed: one plate linked to door/fan/rotor, initialization of gravity scale/velocity and rope settings, world fields and moving wall, plate signal and outputs, movement of the wall, and rejection of bad rope endpoints/gravity vectors.
- `tests/level_editor_playtest_check.gd`: 6 checks passed: a copied Sideways level ran through normal input to its goal, reset returned to the initial target position, the editor's unsaved design survived, and in-memory campaign progress/achievements and campaign source data remained unchanged.
- `tests/overhaul_campaign_check.gd`: 40/40 campaign entries loaded and advanced one fixed step; this is not a complete campaign replay. `tests/object_controls.gd`: 13 existing control checks passed. A separate validator pass accepted all 40 current campaign entries as editor copies.
- Godot printed the existing macOS system-certificate lookup error during headless runs. Initial development included corrected GDScript parse errors and an initial two-check save/load comparison failure caused by JSON numeric type conversion; the corrected final tests passed. A separate invocation without an explicit log path crashed while attempting to open a sandbox-inaccessible `user://` log; later runs with `/tmp` log paths succeeded. No rendered FPS or physics performance measurement was taken.
- **GUI testing blocker:** automatic computer-use review did not approve access to the open Godot application and supplied no further reason. Consequently no actual mouse/keyboard interaction in a rendered game window was verified. Headless synthetic canvas events cannot establish visual usability, correct native popup layout, accessibility or trackpad behavior.

## 5. Known issues and reproduction

1. **GUI usability unverified:** open the editor in a rendered window and inspect toolbar/inspector sizing, popups, hit testing, tooltips, keyboard focus and trackpad navigation. Automated checks do not establish that these are comfortable or correct.
2. **Unsupported requested settings:** selecting a rope shows that density and thickness remain fixed; there is no control for outer boundary size or alignment guides. These require further design/implementation rather than pretending the solver supports per-rope properties.
3. **Import fidelity limitations:** import a level whose behavior relies on non-data-driven scenario logic; its copy may differ in playtest. Pulse is deliberately absent. Timers/logic are preserved if imported but cannot be visually edited.
4. **Persistence and validation need broader testing:** malformed JSON, unsupported version, bad endpoints and bad gravity were rejected in isolated tests; other nested mechanism values and native file-management flows were not exhaustively tested. Existing unsaved design can be replaced by Load/import after the user confirms the relevant dialog; there is no general dirty-state warning on every navigation path.
5. **Normal physics limitations remain:** contacts are partly discrete; rope collisions, high forces, fan scaling, moving-wall stability and split-network handling retain previously documented limitations. The editor does not solve or conceal these issues. No large-level performance or 60 FPS claim was measured.

## 6. Files changed

- `scripts/menu.gd`: adds the Level Editor menu entry.
- `scenes/level_editor.tscn`, `scripts/level_editor.gd`: editor screen, toolbar, inspector, file and import dialogs, selection, signals and playtest entry.
- `scripts/editor_canvas.gd`: edit-mode drawing and pointer interactions.
- `scripts/editor_model.gd`: design data, validation, versioned custom files and undo/redo.
- `scripts/editor_playtest.gd`: isolated playtest using existing game/world/mechanism code.
- `tests/level_editor_check.gd`, `tests/level_editor_mechanism_check.gd`, `tests/level_editor_playtest_check.gd`: targeted automated editor and playtest coverage.
- `README.md`: editor workflow and known limitations.
- `TANGLE_DEVELOPMENT_REPORT.md`: this dated entry, appended without deleting history. Godot also generated script UID sidecar files for newly introduced scripts.

## 7. Recommended next steps and project status

First perform a real rendered GUI session: create and reposition objects, connect/edit all rope types, draw and resize regions, save/load in the actual user directory, import Sideways and Squeeze, playtest and reset, and exercise multiselection, keyboard shortcuts, dialogs and trackpad navigation. Fix any discovered layout, focus or input problems before declaring the editor production-ready. Then add boundaries and alignment guides, expand import/mechanism validation and visual authoring, and decide whether a safe solver extension for per-rope density/thickness is appropriate. Profile larger custom levels before claiming 60 FPS.

**Overall status:** the project remains runnable in the listed headless checks; an editor with meaningful creation and real-physics playtest workflows is implemented, but full GUI usability and several requested capabilities remain unverified or incomplete. Final checks passed for the covered cases; interactive GUI testing remains blocked by the computer-use approval result. No new campaign levels were added.

---

# Development session — 2026-11-11: Snappy everywhere and elastic-rope tuning

## Task and changes

The user requested removing the Legacy preset everywhere and then reported that elastic ropes did not seem to work. The runtime now uses Snappy for every new world, campaign level, Fun Lab setup, experimental level, physics prototype and editor playtest. The Legacy preset definition and the Fun Lab/editor preset selectors were removed. The existing `set_preset` entry point accepts old names but resolves them to Snappy, so older custom files still load. Editor-import normalization writes Snappy into the in-memory design; existing files are not silently rewritten. The Traveling Ramp prototype and its retained test fixture now request Snappy. No campaign geometry, progression or achievements were modified.

Snappy retains its existing parameters: reel speed 200 px/s, approximate force 8750, player force 700 and per-step damping 0.9995, including its ordinary-rope reeling safeguard. Explicit custom per-rope speed and force settings remain effective, and Pulse retains its explicitly configured contraction and release rates; those are individual mechanics/settings rather than an alternative preset.

The elastic solver already produced a restoring force, but an editor-created 100 px rope with the former default compliance of 0.00005 stretched only to 106.9 px in the new half-second normal-push test and did not pass that test's rebound threshold. The default for newly created elastic ropes and elastic ropes without an explicit compliance was changed to 0.0003; the Fun Lab/test-scene elastic examples use the same more visible setting. In the same editor playtest, the rope reached 139.4 px and moved back after the push was released. The existing elastic constraint algorithm was not replaced. Explicitly configured compliance values in existing campaign levels and saved custom levels are preserved. The elastic inspector now explains that higher compliance stretches more and offers **Use stretchy default**, which sets the selected rope to 0.0003 with undo support. Existing custom ropes must be selected and changed explicitly if their saved setting is too stiff. The reel-force inspector increment was corrected so that it can represent Snappy's default 8750 accurately.

## Actual tests

All listed tests ran automatically and headlessly with Godot 4.6.2; there was no interactive GUI playtest or new rendered FPS measurement.

- `tests/snappy_only_check.gd`: passed all seven checks: new-world default and old-name fallback; all 40 campaign levels, five Fun Lab setups, three Experimental Gameplay Lab levels and three Physics Prototypes reported Snappy; blank/editor-imported older data normalized to Snappy.
- `tests/preset_compare.gd`: Snappy, older preset name and unknown-name requests all resolved to the same Snappy tuning.
- `tests/elastic_editor_check.gd`: eight checks passed: actual editor-created elastic type, 139.4 px peak from a 100 px rest length, recoil, rest length unchanged by stretching, reeling reduces rest length, unsimulated design survives playtest, explicit saved compliance remains intact and missing compliance receives the new default. Before the change, the visible-stretch and recoil checks failed at 106.9 px peak.
- `tests/rope_types_check.gd` passed elastic restoration/reeling and breakable-network checks. `tests/elastic_return_check.gd` passed the existing Elastic Return goal/restart replay. `tests/snappy_stress.gd` passed the existing overload, mass and five two-second finite-state checks; one headless timing was 3.817 s wall time for 10 s simulated across five scenes, not an FPS measurement.
- `tests/overhaul_campaign_check.gd` passed 40/40 initial campaign load/physics-step checks. `tests/campaign_replays.gd` passed 18/18 after the Sideways replay was updated from a continuous W hold to a 0.1 s W tug. `tests/overhaul_replays.gd` passed 2/2 after the Two Strings replay was updated: extend first, then hold right and reel immediately, releasing reel after one second. The old Two Strings input sequence did not complete under Snappy; changing the test records a newly verified route, not a level-layout modification.
- Object-control and object-only Fun Lab checks passed; editor canvas/file and mechanism checks passed; the editor Sideways copy reached its goal with the revised short tug and preserved unsaved state and progression. The three prototype goal replays and three Experimental Gameplay Lab replays passed; the Traveling Ramp separate-network interaction test still passed under Snappy.
- The macOS system-certificate lookup warning appeared in headless output, as in prior sessions. No new GUI test was performed.

## Known effects and limitations

- **Sideways now has a passive completion:** in an actual game-loop replay with no input, the target reached its goal at approximately 3.34 simulated seconds under Snappy. Its former held-W solution no longer completed within a ten-second sample; a short W tug did. This directly affects a level the user identified as enjoyable. It is a consequence of the requested preset change, not evidence of a design improvement. The level was not altered; it needs user playtesting and, if desired, a separately authorized design review.
- The former Two Strings replay failed after the preset change; an alternative verified input sequence passed. Other levels may also behave or feel differently even if their sampled replay passed. The 20 later campaign levels received initial-load coverage rather than complete new solution replays, and no broad shortcut or human-fun claims are made.
- Existing explicit elastic compliance values—including those in prior saved custom levels and some campaign levels—are intentionally unchanged and can still feel stiff. Higher compliance can produce large oscillations or displacement; the tested default is not a guarantee of stability for all masses, lengths, or frame rates. Existing discrete collision, split-network and editor GUI limitations remain.
- Test fixtures and prior reports describing Legacy trajectories are historical; their exact trajectories are not expected to reproduce with the new global tuning. Previously documented issues remain unless expressly retested above.

## Files changed and next steps

Changed `scripts/world.gd`, `scripts/game.gd`, `scripts/levels.gd`, `scripts/physics_prototypes.gd`, `scripts/editor_model.gd`, `scripts/editor_playtest.gd`, `scripts/level_editor.gd`, `levels/physics_prototypes.json`, `README.md`, and the replay/diagnostic tests and Traveling Ramp test fixture. Added `tests/snappy_only_check.gd` and `tests/elastic_editor_check.gd`. This entry is appended to `TANGLE_DEVELOPMENT_REPORT.md` without deleting history.

Next, playtest Snappy Sideways and the other formerly Legacy campaign levels, especially for unwanted automatic completion or new force/collision problems; preserve the requested universal tuning unless the user directs otherwise. Try new and existing elastic ropes in the actual editor UI, including heavier objects and varying compliance. Interactive editor verification remains outstanding.

---

# Development session — 2026-11-11: L breaks selected breakable strings

## Changes made

Pressing L on a non-repeating key-down checks each active rope once and calls the existing `TangleWorld.break_rope` on breakable ropes directly connected to any selected body. This includes a rope connected to an unselected endpoint; a rope shared by two selected bodies is visited once. Ordinary and elastic ropes, rigid links, remote ropes, already-broken ropes and an empty selection are unaffected. The existing break method disables the rope, rebuilds connected components and applies the existing overlap-suppression behavior; no position or velocity is assigned by the new action. In campaign gameplay, a manual break awards Snap, and Divorce only when the actual connected component splits, matching the existing automatic-break achievement conditions. Editor playtests and other non-campaign scenarios do not award these campaign achievements.

L is handled as an unhandled gameplay key press, ignores key echoes, releases and Ctrl/Command/Alt-modified shortcuts, and checks for a focused visible text field. The shared game input handler also serves editor playtests and the prototype scene. The gameplay and prototype help text, editor playtest help and README describe the action. Edit-mode design data is not changed by breaking a playtest rope.

## Implementation status

**Complete within the automated test scope:** direct and multi-object selection behavior; ordinary/elastic/rigid exclusion; reusing existing break and network update; immediate position/velocity preservation; campaign and editor restart; editor save/load and unchanged design; existing achievement conditions; key-repeat/shortcut and text-field guards. **Partial:** rendered UI layout and real keyboard/focus behavior have not been interactively tested; the headless tests use synthetic key events and direct scene operations. No new rope physics, reeling or selection system was introduced.

## Tests performed

All tests ran with Godot 4.6.2 headlessly. The command pattern was `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/<test>.log --script res://tests/<test>.gd`.

- `manual_break_check.gd`: 28 checks passed, zero failed. These cover one and multiple attached breakable ropes, multiple selected bodies including Shift-click selection, a shared rope with exactly one observed break call, remote breakables, ordinary/elastic/rigid exclusions, empty or irrelevant selection, repeated presses, key repeat/release/Ctrl filtering and focused text input. They also cover a moving taut rope, actual campaign Snap-level L and restart, campaign Snap/Divorce achievement behavior including a redundant connection that must not award Divorce, and an editor-created rope through save/load, playtest, L, restart, return, and save/reload. Test files were written to isolated `/tmp` directories.
- Momentum check: immediately before and after L, the moving body's position, velocity and prior position compared exactly equal. For the following 60 fixed physics steps its position and velocity matched a separately initialized world released by calling the pre-existing `break_rope` directly, within 0.0001 px / px/s. This is an automated comparison for one swinging setup, not an exhaustive stability or human-feel assessment.
- `rope_types_check.gd`, `multiselection_check.gd`, `object_controls.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd`, `overhaul_campaign_check.gd`, and `snappy_only_check.gd` passed. The campaign check loaded and advanced 40/40 levels one step; it was not a full campaign replay.
- An initial test-harness run failed because an untyped array was assigned to a typed selection; the harness was corrected and the final checks passed. Headless Godot continued to print the previously reported macOS system-certificate lookup error. No new physics-performance or FPS measurement was made.

## Files changed

- `scripts/game.gd`: L handling, selection-filtered manual breaking, campaign achievement handling and gameplay help text.
- `scripts/physics_prototypes.gd`: L help text in the prototype's separately drawn HUD.
- `scripts/level_editor.gd`: editor help text for playtest control.
- `README.md`: documents the new control.
- `tests/manual_break_check.gd`, `tests/manual_break_world.gd`: targeted behavior, momentum, restart and editor-persistence checks; the latter counts calls to the existing break method.
- `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; prior history remains.

## Known issues and next steps

No new reproducible breakage or momentum regression was observed in the listed tests. A real rendered gameplay and editor session is still needed to verify help-text readability and native key/focus interaction; previous computer-use access to the Godot window was not approved. Existing discrete rope collision, overlap-suppression, physics stability, editor usability and Snappy Sideways limitations documented in earlier entries remain unresolved. Further test multi-network releases with dense overlapping ropes and a range of masses and speeds if expanding the mechanic's use.

---

# Development session — 2026-11-11: Ramps and death pits

## Task summary and implementation

Added finite sloped terrain and target-only death-pit regions to the existing data-driven level, world and visual editor systems. Existing campaign data was not edited or regenerated. Both features can be authored in the editor, saved/loaded as additive optional fields, and exercised in the existing physics playtest. Automated tests passed for the specific cases below; interactive GUI testing remains outstanding.

A ramp is a triangular solid wedge defined by two distinct, non-horizontal and non-vertical endpoints. Its slope is the segment between them, and its finite underside is at the lower endpoint's height. The game and editor draw that exact triangle. The existing position-based solver now resolves circle contacts against the triangle, sweeps moving circles against its sides/corners, checks full rope segments for current triangle intersections and sweeps sampled rope points. A circle already embedded in a ramp is projected out with its previous position adjusted by the same correction, avoiding an artificial launch in the tested case. The ramp is finite: no additional collision geometry fills the area beneath it beyond the visible triangle.

Death pits are non-solid rectangles. The shared game loop checks only the target circle's swept path against the actual rounded rectangle (not merely its expanded bounding box); exact tangency is treated as safe within numerical tolerance. Failure takes priority over goal completion, stops the current simulation, displays `FAILED · R restart`, and R/Reset rebuilds the original state. Ordinary and buoyant non-target bodies do not trigger failure. A pit whose rectangle crosses the built-in floor line at y=420 removes the corresponding floor section, merging overlapping gaps; pits elsewhere do not remove floor. The editor preview shows those floor sections.

The editor adds Ramp and Death Pit tools. Drag the Ramp tool between endpoints; select and drag its handles to change size/incline or drag its body to move it. Drag Death Pit to draw a rectangle and use the usual selection, move and resize handles. Both support deletion, undo/redo and save/load. Ramp endpoint and pit rectangle validation rejects malformed or degenerate data. Existing files omit the new arrays and continue loading; the versioned custom-level wrapper remains version 1 because the fields are optional.

## Implementation status and important limits

- **Complete within tested scope:** editor creation/movement/resize/reversal/delete/undo, save/load, real solver and editor playtest integration, two slope orientations, a floor seam, gravity, buoyancy, reeling a connected target uphill, connected bodies, sampled rope contact, target-only failure, fast horizontal hazard crossing, boundary/corner non-entry, R restart and a ramp-to-pit path.
- **Partial:** general collision robustness, rope contact at extreme speeds, rendered editor interaction and real-world performance. The game uses circular bodies with translational physics and no angular rotation or static-friction model. Consequently objects slide, rather than physically spin, and a very shallow slope only approximately rests over the tested interval; a true frictional rest/rolling simulation was not implemented. Changing this would require broader physics design.
- **Changed:** pits that cross the default floor carve a floor gap; otherwise they are standalone regions. Existing user-created solid walls are not automatically cut by a pit.
- **Untested:** interactive mouse/keyboard use and visual appearance in an actual rendered Godot window; high-speed moving rope-segment interiors across all ramp geometries; arbitrary chains of ramps, moving walls or dense ropes; high-mass and extreme-force stability; and rendered FPS. Prior computer-use access to Godot was not approved. Targeted tests do not establish that tunneling or unexplained impulses can never occur.

## Actual tests

Tests used Godot 4.6.2 headlessly. Test commands followed `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/<name>.log --script res://tests/<name>.gd`.

- `ramp_pit_physics.gd`: 17 checks passed. A circle slid downhill in both slope orientations; a nearly flat frictionless slope kept it near rest over one second; buoyancy acted against the underside; initial overlap was corrected without the measured artificial launch; circles moving at 40,000 px/s were stopped from crossing the tested top and underside; a pushed body crossed a floor/ramp seam; a steep ramp stayed finite; reeling pulled a body uphill; two connected bodies crossed onto a ramp; full-segment clipping detected a narrow triangle between midpoint samples; and pit tests covered edge/corner non-entry, fast horizontal/falling crossing and a tangent. Maximum measured post-step body/ramp overlap in the standard slope case was approximately 0.00002 px; the buoyant underside test peaked at 148.6 px/s. These are sampled scenarios, not universal bounds.
- `ramp_rope_check.gd`: passed; a sagging 35-segment rope contacted a ramp, with maximum sampled particle penetration approximately 0.0032 px and maximum particle speed 393.5 px/s in that two-second test.
- `ramp_pit_gameplay.gd`: 33 checks passed. Synthetic editor pointer events placed, resized, reversed, moved, deleted, undid and saved/loaded ramps and pits. Real playtest steps covered floor gap generation, target falling or crossing quickly, R restart, boundary tangency, ordinary and buoyant non-target traversal, suspended and rope-attached targets, buoyant carriage over a pit, sliding from a ramp into a pit, overlapping goal precedence, no campaign completion on failure, gaps between ramps, and invalid geometry rejection. This is not an interactive GUI test.
- Existing `object_controls.gd`, `multiselection_check.gd`, `rope_types_check.gd`, `manual_break_check.gd`, `level_editor_check.gd`, `level_editor_mechanism_check.gd`, `level_editor_playtest_check.gd`, `swept_contacts.gd`, `mechanism_safety.gd`, `force_interactions.gd` and `snappy_only_check.gd` passed. `overhaul_campaign_check.gd` loaded and advanced 40/40 campaign levels one step; this is not a full campaign playthrough.
- A single sequential headless timing with one 35-segment rope and 120 physics steps (one second simulated) took 0.245 s without a ramp and 0.618 s with one ramp. This shows additional collision cost in that case; it excludes rendering and is not an FPS measurement or a 60 FPS guarantee.
- During development, a deliberately embedded buoyant body initially received a large positional-correction velocity; the overlap handling was adjusted and the targeted no-launch check passed. An editor script initially had GDScript type-inference parse errors that were corrected. The recurring macOS system-certificate lookup error appeared in headless output. No other new crash was observed.

## Known issues and reproduction

1. **No rotational or static-friction dynamics:** put a circle on a shallow ramp; it can drift slowly instead of resting indefinitely, and it has no angular spin. This follows the pre-existing body model and does not satisfy a full rigid-body rolling simulation.
2. **Initially embedded bodies are repositioned:** place an object inside the solid triangle and start playtest. It is projected to the nearest surface; the tested correction avoids adding that displacement as velocity, but the initial position visibly changes. Place objects outside the terrain for predictable starts.
3. **Fast/deep rope contact remains approximate:** current segment penetration is clipped against the whole triangle, but motion between steps is swept at segment endpoints and midpoint. A rapidly moving long segment can still cross a very narrow ramp between sweep samples; collisions involving many ropes, ramps and moving walls are not fully proven safe. Existing world collision and network-splitting limitations remain.
4. **Pit sweep follows the target's start-to-final chord for a physics step:** after complex collisions the true within-step path can differ from that chord. The targeted high-speed and tangent tests passed, but all collision combinations are not guaranteed.
5. **Interactive GUI remains unverified:** use the editor to inspect endpoint-handle visibility, preview geometry, touchpad behavior, failure overlay and R restart in a rendered window. Synthetic canvas events do not prove visual usability.

## Files changed and recommended next steps

- `scripts/terrain.gd`: shared wedge geometry, circle contact/sweeps, complete-segment clipping and hazard intersection helpers.
- `scripts/world.gd`: ramp data and integration into existing circle/rope collision passes; death-pit storage.
- `scripts/levels.gd`: additive ramp/pit loading and built-in floor-gap construction.
- `scripts/game.gd`, `scripts/editor_playtest.gd`, `scripts/physics_prototypes.gd`: failure state, reset, goal precedence and rendering.
- `scripts/editor_model.gd`, `scripts/editor_canvas.gd`, `scripts/level_editor.gd`: editor tools, handles, visualization, validation and persistence.
- `tests/ramp_pit_physics.gd`, `tests/ramp_pit_gameplay.gd`, `tests/ramp_rope_check.gd`: targeted automated checks.
- `README.md`: editor instructions, explicit triangle/floor-gap rules and limitations. `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; earlier history is preserved.

Next, perform a rendered editor and gameplay playtest, then profile realistic multi-ramp/multi-rope scenes and extend continuous segment collision coverage. Decide separately whether true angular rotation and static friction are desired. The project remains runnable in the listed headless checks; no campaign level was changed.

---

# Development session — 2026-11-11: Fan visual overhaul

## Changes made

Replaced the plain fan-region treatment with a shared procedural fan drawing: four rotating blades, a hub, two housing rings, small fasteners and a directional airflow arrow. The surrounding translucent rectangle still denotes the existing airflow region. The rotor and housing are **visual symbols only**: the pre-existing fan has no physical housing or collider. The editor inspector and README now state that the symbol and airflow region are non-solid.

Gameplay, editor playtesting, the visual editor and the prototype renderer use the same `scripts/fan_visual.gd` drawing helper. The arrow and housing position are derived from the existing force vector; blade angular speed scales with its magnitude and is capped for readability. A zero-force fan has zero blade speed. Visual phase is kept outside the world and level data, advanced using frame delta, and retained when a fan is disabled so it resumes from the same angle. Gameplay pause, failure and completion freeze animation. The edit canvas previews unbound fans running and signal-bound fans in their default untriggered/off state. Editor selection outlines, resize handles, and existing force-region editing remain in place. No fan force, field range, collision geometry, level data, solver or gameplay balance was deliberately changed.

## Implementation status

- **Complete within automated scope:** shared vector drawing calls in gameplay/editor, four-blade/hub/housing geometry, force-direction arrow geometry, active/inactive visual state, strength-dependent speed, frame-rate-independent phase update, preview of linked fans, preserved selection/resize/drag, existing fan-containing campaign level loading, and no observed physics changes in the specific comparisons below.
- **Partial:** actual rendered appearance, readability at normal zoom and complete graphics performance have not been visually inspected. The automated headless renderer executes drawing callbacks but does not provide a rendered image. The editor's linked-fan preview intentionally represents the default untriggered state, not a running mechanism simulation.
- **Not changed:** fan data format, force calculation, range, object/rope interaction, collision behavior and campaign level data. The fan symbol does not add physical geometry.

## Tests performed

Godot 4.6.2 was run headlessly. Command pattern: `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/<name>.log --script res://tests/<name>.gd`.

- `fan_visual_check.gd`: 21 checks passed, zero failed. The helper's active/inactive draw callbacks ran; editor and gameplay canvas draw paths executed; arrows followed five sampled force directions inside the region; speed changed with strength; equal elapsed time produced equal phase at different frame subdivisions; an inactive fan held its angle and resumed; paused gameplay froze it; editor fan selection, drag and resize worked under synthetic events; an edited force changed preview direction; a linked fan remained still until its switch activated in editor playtest; the editor design remained unchanged; animation left fan configuration, the empty wall list and an independently simulated body's motion unchanged; and all five existing fan-containing campaign levels loaded. These tests did not inspect rendered pixels or establish visual quality.
- `force_interactions.gd`, `forces_check.gd`, `mechanism_interactions.gd`, `level_editor_check.gd`, `level_editor_mechanism_check.gd`, `ramp_pit_gameplay.gd`, `manual_break_check.gd` and `snappy_only_check.gd` passed. `overhaul_campaign_check.gd` loaded and advanced 40/40 campaign levels one step; it was not a full replay.
- In one headless run, 20 fan animation-state updates averaged approximately 0.0169 ms/frame over 3,000 calls, with drawing excluded. `fan_visual_performance.gd` measured 300 dummy-renderer draw callbacks: approximately 0.0008 ms/callback with zero icons and 0.8843 ms/callback drawing 20 icons. These are single local CPU/script measurements, exclude real GPU/rendering cost and are not FPS or a general no-regression guarantee. A separate headless image-read probe confirmed that the dummy renderer did not supply pixels.
- The recurring macOS system-certificate lookup error appeared in headless logs. The headless image-read probe also logged a dummy-renderer null-texture error; no new gameplay crash was observed. No interactive GUI or rendered-pixel test was performed; prior computer-use access to Godot was not approved.

## Known issues and next steps

The actual appearance, arrow legibility at small fan sizes, selection-handle visibility over the symbol, smoothness on real hardware, and visual cost in fan-heavy scenes still require a rendered editor/gameplay session. On very small regions there may be insufficient room for a distinct arrow; no claim is made that every size is visually readable. Existing rope, ramp, hazard, collision and editor limitations in earlier entries remain unresolved. Next, visually inspect representative horizontal, vertical, diagonal, active and switch-disabled fans at normal zoom, then profile a rendered fan-heavy scene if needed.

## Files changed

- `scripts/fan_visual.gd`: shared procedural fan geometry, drawing and visual phase helpers.
- `scripts/game.gd`: gameplay fan drawing and visual-only animation state.
- `scripts/editor_canvas.gd`: editor fan drawing, preview state and visual animation.
- `scripts/physics_prototypes.gd`: shared fan drawing in that scene's custom renderer.
- `scripts/level_editor.gd`, `README.md`: clarify that fan visuals/airflow are non-solid and document preview behavior.
- `tests/fan_visual_check.gd`, `tests/fan_visual_performance.gd`: targeted automated behavior and headless drawing-timing checks.
- `TANGLE_DEVELOPMENT_REPORT.md`: this appended dated entry; previous history is preserved.

---

# Development session — 2026-11-11: Physics performance

## Task summary and changes

The user reported that the game becomes laggy easily. Profiling identified rope constraints and repeated collision checks, especially rope/ramp checks and split-network overlap scans, as major headless physics costs. `scripts/world.gd` was optimized without reducing the six solver iterations, four rope relaxations, rope particle count, force limits, or collision radii.

- Cache rope endpoint/interior inverse masses and elastic compliance for the duration of a physics step, and use the same in-place constraint math without repeated helper calls and dictionary lookups.
- Use conservative swept bounds and ramp separating-plane checks to avoid narrow-phase wall/ramp tests for segments or bodies that cannot contact them. Ramp bounds/planes are cached only during a physics step; direct collision calls recompute them. Retain the existing sampled sweeps and complete-segment ramp checks for possible contacts.
- Use conservative whole-rope and per-segment bounds for rope/body contacts, recomputing the rope bounds after a contact moves it. Use `Vector4i` rather than formatted strings for rope-pair deduplication.
- In split-network suppression, stop searching after the first confirmed overlap; when the entire rope bounds are disjoint, clear suppression without a quadratic segment-pair scan. The original suppression logic and conditions remain.

No gameplay controls, level data, preset, fan force, collision geometry or campaign content was intentionally changed. The unchanged existing solver limitations in previous entries still apply.

## Measurements

All timings below are single local Godot 4.6.2 **headless** runs using 120 fixed physics steps, with profiling instrumentation enabled and no rendering. The before and after runs used the same deterministic setup and selected inputs. They are not rendered FPS measurements or guarantees for every machine/level; timing varies with load.

| Scenario | Before | After |
| --- | ---: | ---: |
| Sideways | 2.33 ms/step | 0.72 ms/step |
| The Hammock | 5.09 ms/step | 2.09 ms/step |
| The Transfer | 9.49 ms/step | 5.11 ms/step |
| The Knot | 9.45 ms/step | 3.40 ms/step |
| Synthetic five separate rope networks, two ramps | 46.15 ms/step | 7.81 ms/step |

The synthetic ramp case improved by about 83% in this sample. A separate 30-step synthetic test with two overlapping, suppressed 40-segment networks after a split changed from 22.31 to 4.02 ms/step. The 7.81 ms average for the five-network case is still close to the 8.33 ms budget for a 120 Hz physics step, before accounting for rendering and other work; complex custom levels can still lag.

## Testing and actual results

- `performance_profile.gd -- --verify` compared sampled body positions/velocities and rope midpoints, lengths and active states at four ticks in each of the five listed scenarios against a pre-change reference. All samples matched within 0.001; on this run the saved numeric values matched exactly. This is not proof that every possible trajectory is identical.
- `physics_broadphase_check.gd` passed a deterministic set of 25,000 randomized ramp sweeps over shallow, steep and opposing slopes: 8,709 individual and 2,177 moving-segment cases rejected by the filter had zero mismatches against the existing narrow-phase checks. It also verified that split suppression remains during overlap and clears after separation. Tests do not establish continuous collision coverage beyond what the original solver provides.
- Passed headless regression checks: `manual_break_check`, `rope_types_check`, `run_tests`, `ramp_pit_physics`, `ramp_pit_gameplay`, `ramp_rope_check`, `swept_contacts`, all three `prototype_interactions` modes (ramp, pulley, deflector_input), `overhaul_replays` (2/2), `campaign_replays` (18/18), `level_editor_check`, `elastic_editor_check`, `fan_visual_check`, `mechanism_safety`, and `overhaul_campaign_check` (40/40 initial level loads/steps). These are automated tests, not human playtests.
- The final profiling verification also passed after caching ramp bounds. The recurring macOS system-certificate lookup warning appeared in headless output. No new crash or automated test failure was observed in the final runs.

## Files changed

- `scripts/world.gd`: solver weight caching/in-place constraint pass and conservative collision/suppression broad-phase improvements.
- `tests/performance_profile.gd`, `tests/performance_profile_world.gd`: repeatable multi-scenario physics timings and trajectory samples.
- `tests/fixtures/physics_preoptimization_reference.json`: sampled pre-change positions, velocities, rope midpoints/lengths and active states.
- `tests/physics_broadphase_check.gd`: conservative ramp-filter and split-suppression checks.
- `tests/split_collision_performance.gd`: repeatable split-network timing scenario.
- `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; prior history preserved.

## Known issues and next steps

The sampled timings show large physics improvements but do not establish rendered frame rate or confirm the user's particular lag is eliminated. Many interacting networks, moving geometry, very long ropes or more than two ramps may still exceed the physics budget. Graphics, editor UI and the user's actual hardware/workload were not interactively profiled because Godot computer-use access had previously not been approved. The broad-phase tests cover many sampled cases, but do not make the existing discrete rope collisions continuous or eliminate the ramp, split-network, editor, Sideways and other previously documented issues. Next: playtest the previously laggy custom setup on the user's machine, profile a rendered frame with its actual number of ropes and mechanisms, and target any remaining hot path without lowering solver stability.

---

# Development session — 2026-11-11: Object colors

## Changes made

Buoyant objects now use green (`#72d69e`), objects heavier than the default mass of 1 use red (`#ef7575`), and sticky objects use pink (`#ed91b5`). Ordinary movable objects remain blue and ordinary targets remain gold. A target with a special property uses its property color while retaining a gold target outline; the editor now displays that outline as well. For combined properties, sticky takes precedence over buoyant, which takes precedence over heavy. Fixed anchors retain their existing appearance.

A shared color helper is used by level loading, gameplay, prototypes and the editor. Runtime-created objects in the physics labs also derive special colors from their actual properties. Changing mass or buoyancy in the editor updates the preview; toggling sticky now explicitly redraws the canvas. No new object-type data or physics changes were introduced.

Some existing hints and solution text described affected objects as blue. Their color words were corrected in 18 campaign entries and the Borrowed Pulley prototype; the README was updated accordingly. A parsed before/after comparison found no level-data changes outside `hint` and `solution` in those files; all 40 campaign levels and three prototypes remain present.

## Implementation status and testing

**Complete within automated scope:** consistent color mapping in the editor and runtime, special-target distinction, immediate sticky-property preview, and corrected instructions. **Not interactively verified:** actual rendered color appearance and accessibility at gameplay zoom.

Godot 4.6.2 headless tests:

- `tests/object_colors_check.gd`: 15 checks passed, including all requested colors, combined-property precedence, target and anchor handling, level loading, runtime-created objects, editor placement and sticky toggle, playtest consistency and unchanged design data.
- `tests/level_editor_check.gd`, `tests/level_editor_playtest_check.gd`, `tests/force_interactions.gd`, and `tests/fan_visual_check.gd` passed. `tests/overhaul_campaign_check.gd` loaded and advanced 40/40 levels one step; `tests/campaign_replays.gd` passed 18/18 existing sampled replays.
- `tests/performance_profile.gd -- --verify` passed its sampled comparison against the pre-optimization trajectory reference within 0.001. This verifies only the sampled scenarios, not all possible physics.
- The recurring macOS certificate lookup error appeared in headless logs. No rendered FPS measurement or human GUI playtest was performed; prior Godot computer-use access was not approved. Previously documented physics and editor limitations remain.

## Files changed and next steps

`scripts/object_style.gd` defines the common mapping; `scripts/levels.gd`, `scripts/game.gd`, `scripts/physics_prototypes.gd` and `scripts/editor_canvas.gd` apply it; `scripts/level_editor.gd` refreshes the sticky preview. `levels/levels.json` and `levels/physics_prototypes.json` received instruction-text-only color corrections; `README.md` documents the colors; `tests/object_colors_check.gd` exercises the mapping. This entry is appended to `TANGLE_DEVELOPMENT_REPORT.md` without removing history.

Next, inspect the colors and gold target outline in a rendered editor and gameplay session, including combined-property objects and color-vision accessibility. No actual frame-rate or visual-accessibility claim is made from headless tests.

---

# Development session — 2026-11-12: Breakable rigid links

## Changes made

Added an optional `breakable` boolean to existing rigid-link data and runtime links; it defaults to false for backward compatibility. Breakable links use the same fixed-distance solver as ordinary links and have no automatic stress, tension, compression or impact break path. The existing L handler now breaks active breakable ropes and active breakable links directly attached to selected objects, visiting each link once. Manual link breakage calls `world.break_link`, deactivates the original constraint, rebuilds network components and uses the same post-split rope/rope and rope/body overlap-suppression helper as rope breakage. No position or velocity is explicitly changed on release. Campaign link splits award the existing Divorce achievement; a link alone does not award Snap, whose existing condition is breaking a string.

Active breakable links have orange bands over the usual purple link; inactive links no longer render. The editor has a **Breakable Rigid Link** two-endpoint tool and a `Breakable with L` inspector checkbox for converting either way. Selection, deletion, duplication and undo/redo use existing editor flows. Save/load preserves the optional property, and editor playtest rebuilds links from a copied design on restart or return. Help text and README include the extended L behavior. No new keyboard shortcut, level redesign, rope-break rule or alternate link solver was introduced.

## Implementation status

- **Complete within automated scope:** backward-compatible data loading and validation, manual link breaking, mixed rope/link selection and multiselection, fixed-distance tension/compression behavior, network rebuild and existing collision-suppression rules, editor creation/conversion/deletion/undo, local save/load, playtest and restart restoration, and procedural orange markings.
- **Partial:** rendered marking visibility and real keyboard/editor interaction have not been visually or interactively verified. The existing solver is approximate; breakability does not guarantee an exact distance under every conflicting force or collision. The link is never automatically deactivated by stress in the implementation, but tests only sample finite scenarios.
- **Not implemented:** automatic stress-based link failure or destruction effects; neither was requested. A breakable link with two fixed-anchor endpoints cannot be selected for L because the existing selection system does not select fixed anchors. That existing control behavior was intentionally not changed.

## Tests performed

Godot 4.6.2 headless commands used `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/<name>.log --script res://tests/<name>.gd`.

- `breakable_link_check.gd`: 42 checks passed. They cover the ordinary solver's response under extension and compression; sustained 10,000-unit push, buoyancy and a wall contact without auto-breaking; one and multiple links, mixed ropes, shared links, Shift selection, no selection, no eligible connections and repeat/shortcut filtering; L in campaign and editor playtest; both moving endpoints retaining position, prior position and velocity at release; 60 subsequent physics steps matching a separately initialized direct-release world; no remaining constraint after break; released object collision; connected-network rope/rope and rope/body overlap suppression and re-contact; old link data with no flag; editor creation, selecting, both inspector conversions, undo/redo, duplication, delete/undo, save/load, restart and returning to edit. The gameplay draw callback executed with link markings under the dummy renderer; actual pixels were not inspected. File tests used an isolated `/tmp` directory.
- `manual_break_check.gd`, `rope_types_check.gd`, `link_check.gd`, `multiselection_check.gd`, `physics_broadphase_check.gd`, `ramp_pit_physics.gd`, `ramp_pit_gameplay.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd`, and `snappy_only_check.gd` passed. `overhaul_replays.gd` passed 2/2, `campaign_replays.gd` passed 18/18 and `overhaul_campaign_check.gd` loaded/advanced 40/40 levels for one step.
- `performance_profile.gd -- --verify` passed its sampled pre-optimization trajectory comparison within 0.001 for five existing/synthetic scenes. This does not establish equivalence for all possible simulations.
- `breakable_link_performance.gd` measured one headless 600-step sample of nine ordinary links at 0.253 ms/step and nine breakable links at 0.246 ms/step. These are single noisy CPU measurements without rendering, not FPS or a broad performance guarantee. In the sustained-force/wall-contact test the maximum measured distance error was 0.45 px; no automatic break occurred.
- The recurring macOS system-certificate lookup error appeared in headless output. No interactive GUI playtest was performed; previous computer-use access to Godot was not approved. No new crash was observed in the listed runs.

## Files changed

- `scripts/world.gd`: optional runtime link property, explicit manual link break and shared existing split-overlap suppression.
- `scripts/levels.gd`: loads the optional breakable flag, defaulting to ordinary.
- `scripts/game.gd`: extends the existing L action, draws only active links with optional markings, and updates controls text.
- `scripts/link_visual.gd`: shared orange-band drawing.
- `scripts/physics_prototypes.gd`: link drawing and updated controls text in the prototype renderer.
- `scripts/editor_model.gd`: validates the optional boolean.
- `scripts/level_editor.gd`: editor tool, inspector toggle and help text.
- `scripts/editor_canvas.gd`: two-click connection handling and breakable-link preview/label.
- `tests/breakable_link_check.gd`, `tests/breakable_link_spy.gd`, `tests/breakable_link_performance.gd`: targeted behavior, call-count and timing checks.
- `README.md`: documents the new tool and L behavior. `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; previous history preserved.

## Known issues and next steps

Visually inspect the orange bands and selection highlighting at normal zoom, and exercise the tool and L with real keyboard input in a rendered editor/gameplay session. The 42 checks are automated and do not establish visual readability or all possible collision and stress behavior. Existing discrete collision, rope/network suppression, solver approximation, editor usability, performance and other issues from earlier entries remain unless separately verified fixed. If the ability to break links between two fixed anchors is desired, it requires a separate selection/control decision rather than changing the existing selection system implicitly.

---

# Development session — 2026-11-13: Extendable rigid links

## Changes made

Added an `actuator` type within the existing link data structure. Its mutable runtime `length` is the commanded distance; the physical endpoint distance is computed from body positions. W/S changes the command at the configured speed, within minimum and maximum limits, once per directly attached link even when both endpoints are selected. It uses the existing object selection, simultaneous rope controls, network graph and body/collision simulation. It is not breakable by L. Existing ordinary links keep their original constraint path and existing rope physics is unchanged.

Actuators use the existing iterative position solver with a separate signed accumulated correction, limited each physics step to `force * dt²` across all solver passes. The motor can push and pull, including while holding its command. Its finite correction budget permits target/actual mismatch under load; the command remains bounded but can run ahead of the actual distance. This is a force-limited positional approximation, not an exact impulse motor or a guarantee of rigid behavior at arbitrary load. The usual six constraint passes and collision solver are unchanged.

The editor has an **Extendable Rigid Link** two-click tool, inspector fields for initial length, minimum, maximum, speed and force, validation, selection, deletion and undo/redo through existing mechanisms. It initializes length from the endpoint distance and rejects endpoints less than one unit apart. Type and parameters are serialized as link properties; old link data remains valid. Runtime state is reconstructed from the original level on restart and when returning to edit. A procedural purple cylinder, rod and joints follow the actual endpoints in gameplay and editor. README and the gameplay control hint describe the new tool and W/S behavior. No campaign levels were changed.

## Implementation status

- **Complete within automated scope:** adding and controlling actuators, limit validation, mixed selected connections, force-bounded positional correction, editor creation/inspector/selection/deletion/undo, save/load and playtest reset, backward-compatible old links and L behavior.
- **Partial:** visual appearance and manual mouse/keyboard usability have not been checked in a rendered session. Force limiting is approximate in the position solver; physical length may diverge substantially from the command under load, and stability, tunneling and energy behavior are not guaranteed for every mass, geometry, force, frame duration or linkage. Existing position-based collisions and ordinary links may generate correction energy in overconstrained arrangements.
- **Not implemented:** stress-breakable actuators, a separate impulse-based motor, or changes to ordinary links and rope physics. These were outside the requested scope.

## Testing results

Executed with Godot 4.6.2 using `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/tangle-actuator-check.log --script res://tests/actuator_check.gd`: 29 checks passed. These exercised free endpoints, W/S equivalent directions, shared selection, maximum/minimum commands, pushing/pulling/holding, fixed anchor, gravity load, a wall stall, buoyancy, two simultaneous motors, a conflicting triangle, a four-bar diamond and 600 idle steps (peak observed speed rounded to 0.0 px/s in that particular test), mixed rope reeling, L protection, validation, runtime/design separation, restart, synthetic editor clicks, inspector speed with undo/redo, save/load and playtest return. The wall test observed no passage beyond x=330.1, command above 150, actual separation below 135 and final speed below 10 px/s. These are narrow scenarios rather than universal stability or tunneling proofs.

The same Godot command pattern was run for `breakable_link_check.gd` (42 checks), `manual_break_check.gd`, `link_check.gd`, `rope_types_check.gd`, `multiselection_check.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd`, `physics_broadphase_check.gd`, and `campaign_replays.gd` (18/18 sampled replays): all exited successfully. The headless editor import also ran; it logged the recurring macOS certificate lookup error and could not save Godot's external editor settings. The same certificate lookup error appeared during headless tests. No interactive GUI test or visual inspection was performed. No actuator-specific moving rigid-link structure test, long-duration high-force stress sweep, or full campaign completion was performed. No FPS or actuator performance measurements were taken.

## Files changed

- `scripts/world.gd`: actuator creation, command update and force-budgeted constraint branch; ordinary link branch remains as before.
- `scripts/levels.gd`: reconstructs actuators from link data.
- `scripts/editor_model.gd`: validates actuator type, limits, speed and force.
- `scripts/level_editor.gd` and `scripts/editor_canvas.gd`: tool, inspector, selection workflow and visual preview.
- `scripts/link_visual.gd`, `scripts/game.gd`, `scripts/physics_prototypes.gd`: shared procedural drawing and gameplay control hint.
- `tests/actuator_check.gd`: targeted physics, editor and persistence checks.
- `README.md`: usage. `TANGLE_DEVELOPMENT_REPORT.md`: this appended entry; earlier history retained.

## Known issues and recommended next steps

1. Visually inspect the piston artwork and selection outlines and manually test W/S with the editor and gameplay. Headless draw execution cannot establish readability or usability.
2. If a motor is driven against a wall until its target reaches a limit, then reversed, its target must first travel back across the accumulated target/actual gap before the body reverses. This follows the commanded-distance model and may feel delayed; test and consider a separately designed anti-windup behavior if it is undesirable.
3. Actuator constraints are force-limited positional corrections, not an exact physical motor. When forces conflict or an initial design has endpoint spacing far from its specified initial length, constraints can lag, oscillate, or inject energy; the short tests above do not prove stability for all such cases. Existing discrete collision/tunneling limitations continue to apply. Test moving structures, larger force and mass ratios, idle energy, and timing at multiple physics rates before relying on intricate contraptions.
4. The inspector permits temporarily inconsistent settings while editing; save/playtest validation rejects them instead of moving objects. Fixed anchors retain their existing selection restriction. Previously documented unresolved physics, performance, editor and gameplay issues remain unless independently verified fixed.

---

# Development session — 2026-11-13: Saving renamed levels

The editor now remembers the title last saved or loaded. Changing that title and pressing Save creates a separate custom level named from the new title; subsequent saves update the new file. Saving with an unchanged title continues updating the current file, including when Save As chose a filename different from its title. If the new filename already exists (including a collision after filename sanitization), Save reports the conflict and does not overwrite it. Checks use the model's configured directory.

**Status:** Complete within automated scope; rendered interactive testing remains outstanding. Files changed: `scripts/editor_model.gd` tracks the saved title, `scripts/level_editor.gd` chooses and protects the destination, and `tests/editor_save_name_check.gd` covers the behavior. No physics, progression or campaign content was changed.

**Tests:** Godot 4.6.2 headless `--script res://tests/editor_save_name_check.gd` passed seven checks, including preserving the original, repeat saves, existing-name conflicts, loading and Save As aliases. Initial test runs exposed errors in the test's setup and cleanup; after correcting those, all checks passed. `level_editor_check.gd` and `level_editor_playtest_check.gd` also passed. The recurring macOS certificate lookup error appeared; no GUI testing or performance measurements were performed. Previously documented issues remain. Next: verify the save and conflict messages in a rendered editor session.

---

# Development session — 2026-11-13: Light object

Added **Light** to the editor's object tools. It creates a purple object with radius 12 and mass 0.5, compared with the ordinary object's radius 16 and mass 1. The existing mass and radius fields remain editable. A saved `light` flag identifies its purple appearance in both editor and runtime; ordinary pre-existing objects with low mass retain their previous appearance. Sticky, buoyant and heavy color rules take precedence when combined with the light flag. No physics solver or campaign level was changed.

**Status:** Complete within automated scope. Actual rendered appearance and manual editing have not been visually tested. Changes: `scripts/level_editor.gd` adds placement, `scripts/object_style.gd` supplies purple coloring, `scripts/levels.gd` transfers the flag into runtime, `scripts/editor_model.gd` validates it, `tests/light_object_check.gd` exercises it, and `README.md` documents it.

**Tests:** Godot 4.6.2 headless `--script res://tests/light_object_check.gd` passed eight checks for tool availability, size/mass/color, existing appearance, save/load, runtime, playtest and validation. `object_colors_check.gd`, `level_editor_check.gd`, and `level_editor_playtest_check.gd` also passed. The recurring macOS certificate lookup error appeared; no performance measurement was taken. Existing unresolved issues remain. Next: inspect the color and size in the rendered editor and gameplay.

---

# Development session — 2026-11-14: Three link and joint mechanics

## Requested and implemented

- **Breakable extendable rigid link — partial verification:** the editor's Breakable Extendable Link tool creates the existing force-limited actuator with `breakable=true`. W/S drives it; L uses the existing break-link and network-split path. The actuator inspector also toggles breakability. The existing motor solver, its limits, and the orange break bands are reused. No force-based break condition was added.
- **Stationary rigid link — partial verification:** the Stationary Rigid Link tool captures the endpoint offset in world coordinates. The solver applies mass-weighted relative-position corrections, allowing the pair to translate while resisting rotation and separation. Immovable endpoints receive no correction. The link's offset is saved; cyan parallel lines distinguish it. Its stored orientation is captured when created, so moving individual endpoints later in the editor does not update the captured offset; recreate the link to change it.
- **Sliding joint — partial verification:** choose Sliding Joint, click an existing rigid link, then a different body. A three-body closest-point constraint keeps the slider on the finite segment and applies mass-weighted reactions to both guide endpoints. The cyan marker above the body selects the joint; its inspector changes guide or slider. A joint is included in connectivity and deactivates when its guide breaks. Deleting the guide or an endpoint removes affected editor joints and adjusts remaining guide references. Joint, link and body references are validated. Degenerate guides are skipped safely during solving.

The stationary and sliding positional corrections use a per-step, accumulated vector correction limited to 20,000 × dt². This is an approximate bounded positional solver, not a perfect rigid or impulse-based joint. Existing rope, ordinary-link, actuator and global physics parameters remain unchanged. Save data adds optional `sliding_joints`, link `type=stationary` with `offset`, and permits the existing actuator's `breakable` flag. Old levels without these fields normalize as before. No campaign content or keyboard controls were changed.

**Overall status:** all three mechanics are implemented and have targeted headless physics and synthetic editor coverage, but remain partial until interactive visual/editor testing and broader stability testing. They are not asserted to work for every possible interacting mechanism.

## Tests performed

Godot 4.6.2 command pattern: `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/tangle-three-check.log --script res://tests/three_mechanics_check.gd`. Final run passed 30 checks covering actuator extension/retraction, force/impact survival and L, stationary translation/angle/anchor/gravity/buoyancy/rope and both fixed endpoints, finite guide motion, end stops, rotating and translating guides, force feedback, multiple sliders, component changes and guide breakage, editor placement, selectable marker, inspector validation/edit, save/load, playtest break/restart/return, guide deletion, endpoint deletion and invalid references. An earlier abrupt 90-degree guide relocation test failed: the slider overlapped an endpoint and ordinary body collision held it 12 pixels away. A separate gradual rotation test with an initially offset slider passed. These are distinct scenarios; the abrupt endpoint collision remains a limitation.

`actuator_check.gd`, `breakable_link_check.gd`, `manual_break_check.gd`, `link_check.gd`, `rope_types_check.gd`, `multiselection_check.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd`, `editor_save_name_check.gd`, and `physics_broadphase_check.gd` passed. `campaign_replays.gd` passed 18/18 existing sampled replays. `performance_profile.gd -- --verify` passed the five sampled trajectory comparisons within 0.001. Tests were automated; no human interactive playtest or rendered visual inspection was performed. The recurring macOS certificate lookup error appeared in headless logs. No new crash was observed in the final runs.

A single headless `tests/three_mechanics_performance.gd` run with 20 sliders on fixed guides over 600 steps measured 5.069 ms per step, peak slider speed 19.99 px/s, and maximum perpendicular error reported as 0.00 px. This includes the existing body collision work; there was no corresponding baseline, rendered FPS measurement, or performance guarantee. No comprehensive idle energy, high-speed tunneling, collision impact, extreme mass-ratio, or large overconstrained network study was performed.

## Known limitations and next steps

1. Slider and endpoint objects still collide. To reproduce the observed conflict, rotate a guide instantaneously through a slider near an endpoint; the collision can prevent the slider from reaching the exact guide centerline. Endpoint stops similarly can occur before the mathematical endpoint. Test typical moving machinery interactively.
2. Bounded corrections allow offset and alignment error under high load, fast guide motion or incompatible constraints. Existing iterative body collisions and constraints may generate energy or jitter. Stress-test gravity, buoyancy, moving guides and closed mechanisms at several frame rates and mass ratios; do not infer general stability from the short tests.
3. Visually inspect cyan stationary lines, slider selection markers, combined orange/telescoping markings and dense guides. Exercise tool picking, inspector changes, deletion, undo, save, restart and W/S/L using real input. Synthetic GUI events do not establish ease of use.
4. A stationary link preserves its captured offset if endpoints are moved individually in Edit mode; recreate it after changing its intended angle. Existing limitations documented in prior entries remain unresolved unless independently verified.

## Files changed

`scripts/world.gd` adds bounded stationary and three-body constraints and slider connectivity; `scripts/levels.gd` loads new definitions; `scripts/editor_model.gd` validates and remaps joint references; `scripts/level_editor.gd` and `scripts/editor_canvas.gd` provide tools, selection and editing; `scripts/link_visual.gd`, `scripts/game.gd` and `scripts/physics_prototypes.gd` draw the mechanisms. `tests/three_mechanics_check.gd` and `tests/three_mechanics_performance.gd` provide targeted checks and a limited benchmark. `README.md` documents use, and this entry is appended to `TANGLE_DEVELOPMENT_REPORT.md` with prior history intact.

---

# Development session — 2026-11-14: Unified link modifiers and connection caps

**Requested:** independent Breakable, Extendable, Stationary, Sliding Joint and Passive modifiers, composable link physics, Connection Caps, and backward-compatible editor and saves.

**Implemented:** Links now load through one modifier-aware runtime structure. Old breakable, actuator and stationary fields map to their prior behavior; old sliding-joint references still load. The editor presents five modifier checkboxes on each link and supports applying them to multiple selected links. Passive requires Extendable and allows free telescoping within travel limits; W/S does not command it. Stationary with Extendable moves on the captured direction. Sliding attachments retain guide references and detach on guide breakage. The editor adds Connection Cap placement; caps have no gravity, propulsion or collision, are stationary when unattached, and participate in rope/link/sliding constraints using the existing position solver. Save/load stores the cap flag and modifier list. The original campaign data was not edited.

**Status:** Breakable, Extendable, Stationary and Passive combinations, migration and cap placement are implemented and covered by targeted headless checks. Sliding guide combinations and caps with several simultaneous connections remain **partial**: they have code paths but have not received broad physics or visual testing. The editor's multiple-link modifier panel is implemented but was not manually tested. Caps have finite positional constraint weight rather than an ideal massless analytic joint; this is a documented approximation. No separate renderer performance measurement was made.

**Tests actually run:** `tests/unified_links_check.gd` passed eight checks for passive travel/controls, breakage, stationary extension, unattached cap behavior, validation and loading. `tests/actuator_check.gd`, `tests/three_mechanics_check.gd`, `tests/level_editor_check.gd`, and `tests/breakable_link_check.gd` passed after retaining the existing Breakable checkbox label and legacy flag; `tests/campaign_replays.gd` passed 18/18 sampled replays. An intermediate breakable-link run failed its editor checkbox test and was repaired, then rerun successfully. All were Godot 4.6.2 headless `--script res://tests/<name>.gd` runs. A direct `--script res://scripts/world.gd` attempt crashed Godot because that script is not a SceneTree entry point; a later `--check-only` parsed it successfully. The recurring macOS certificate warning appeared. No interactive GUI playtest or FPS measurement was performed.

**Known issues and next steps:** Inspect five-checkbox selection and cap rendering in the actual editor. Test sliding caps carrying several ropes/links, guide motion under load, high mass ratios, and conflicting constraints; correction limits may cause lag and positional error. A cap has no momentum and is intentionally still when unattached. Its effective constraint weight is an approximation, so it is not a mathematical zero-mass junction. Previously documented collision, performance and editor limitations remain. Next milestone: interactive mechanism playtesting and a focused stability sweep for caps on moving, extendable and passive guides.

**Files changed:** `scripts/world.gd` (modifier solver, caps), `scripts/levels.gd` (migration/loading), `scripts/editor_model.gd` (validation), `scripts/level_editor.gd` (checkboxes and cap tool), `scripts/editor_canvas.gd` and `scripts/game.gd` (modifier/cap rendering), `tests/unified_links_check.gd` (targeted checks), `README.md` (editor guidance), and this appended report entry.

---

# Development session — 2026-11-14: Connection Cap physics investigation

**Scope and status:** Investigated and diagnosed the reported Connection Cap drag. No gameplay physics, level data, or Connection Cap implementation was changed. Sustained scissor-lift bouncing remains unresolved because the simplified diagnostic mechanism did not reproduce it.

**Trace:** `scripts/level_editor.gd:80-98` places a cap with radius 3, mass 1 and `cap=true`. `scripts/levels.gd:49-67` calls `add_cap`; `scripts/world.gd:54-56` calls `add_body` with mass 1, giving inverse mass 1 (`world.gd:80-83`). Thus caps are neither zero-mass nor immovable. In `world.gd:231-249`, every cap has its previous position set to the current position, its velocity set to zero, and its gravity/force/position integration skipped. Constraints can still move it: ropes use endpoint inverse masses in `world.gd:285-325`; links use mass-weighted positional corrections in `world.gd:351-386`; sliding joints use a three-body weighted correction in `world.gd:390-417`. The solver performs six iterations (`world.gd:9`, `world.gd:291-335`), with four rope relaxations each, then reconstructs velocities for ordinary bodies but explicitly excludes caps (`world.gd:336-337`). Rope particle motion uses damping 0.9995 and Verlet old positions (`world.gd:16`, `world.gd:264-268`). Caps are excluded from terrain and object collision (`world.gd:477-509`) and rope/body collision (`world.gd:685` onward). Ropes themselves still collide with terrain and separate networks. Each frame therefore treats the cap's constraint displacement as having no carried momentum. Its inverse mass of 1 also makes it react like a 1 kg endpoint during the current frame. This separation between mobility and gravity was implemented incompletely: caps are movable within a step but their motion is forgotten before the next one.

**Measured evidence:** Ran Godot 4.6.2 headless `--script res://tests/cap_diagnosis.gd` at 120 Hz for 240 steps per case. In zero gravity, the same 700-unit horizontal push moved the free body 1351.45 px without connections. With one cap on an 80 px rigid link it moved 11.61 px; with 2, 4 and 8 caps it moved 5.82, 5.81 and 2.91 px. Replacing caps with ordinary 1 kg bodies gave 675.74, 451.09, 302.31 and 202.24 px. In a gravity drop, the free body fell 1351.45 px; with 1, 2, 4 and 8 caps it fell 81.22, 50.41, 5.81 and 2.91 px. The corresponding ordinary-body connections fell approximately 1351.45 px because all objects shared gravity. All sampled positions/velocities were finite. Cap velocity was exactly zero at the end of each case, despite its changed position. These are unbounded diagnostic worlds, not gameplay-level timings.

A fixed-guide sliding test with a cap gave 139.96 px body horizontal displacement and 142.17 px vertical displacement; replacing it with an ordinary slider gave 221.71 px horizontal and 154.67 px vertical displacement. That test also couples the body to a fixed guide, so it cannot isolate all sliding-joint effects. Ran `--script res://tests/cap_scissor_diagnosis.gd` for 1200 steps on a small four-link diamond plus driver. With ordinary joints, mean driver speed over the last 600 steps was 15.22 px/s; with cap joints it was 0.0037 px/s. Both remained finite. The cap structure damped strongly but did not show sustained bouncing. This is not a reproduction of the reported multistage scissor lift. No FPS or performance profile was collected.

**Hypotheses:** A (caps are immovable anchors) rejected: inverse mass is 1 and cap positions do change. B (cap velocity is lost) confirmed by code and measurements. C (incorrect mass-weighted correction) not shown: the formulas use cap inverse mass normally, but removing its velocity each step dissipates motion; the exact source of reported bouncing remains uncertain. D (multiple caps overconstrain) not the sole cause: a single cap produced severe drag in an otherwise simple two-body link. Additional caps increased drag; redundant/conflicting constraints may still add instability in complex designs. E (gravity-free coupled to immobility) partially confirmed: the integration branch couples gravity-free behavior with skipped motion integration and velocity reset, though constraints still move caps.

**Recommended fix, not implemented:** Separate gravity and propulsion exclusion from mobility. Preserve cap velocity or equivalent positional history across steps, while applying zero external acceleration and keeping all collision exclusions. Test whether a constraint-only node with carefully defined inverse weight and history is preferable. Simply setting inverse mass to zero would make caps immovable anchors in the existing solver. Giving caps a small mass is useful as a diagnostic, but would change correction ratios and still need correct velocity handling. Changing constraint weights globally risks altering working ordinary objects and ropes. Start with a cap-only integration/history change, then rerun the diagnostic matrix and a real saved scissor lift; inspect energy, limit errors, and collisions before adopting it.

**Files changed:** Added only `tests/cap_diagnosis.gd` and `tests/cap_scissor_diagnosis.gd` for reproducibility, plus this appended report entry. Existing files were read only. Previously recorded limitations remain.

---

# Development session — 2026-11-14: Connection Cap velocity repair

**Root cause and correction:** Caps had inverse mass 1 and moved through rope, link and sliding constraints, but `scripts/world.gd` cleared their velocity before each step and excluded them from velocity reconstruction afterward. The cap-only integration branch now advances position using the previously reconstructed velocity without applying gravity, buoyancy, fan force or player propulsion. After all constraints, caps use the same `(position - previous_position) / dt * damping` velocity reconstruction as ordinary movable bodies. Cap collision exclusions are unchanged. No ordinary-object integration, solver constants, level definitions, controls or save format were changed.

**Status:** Complete for the identified velocity-loss defect and the tested rigid-link/horizontal scenarios. Partial for complex rope/sliding/scissor behavior: the fix changes those dynamics, and the actual V4 scissor lift has not been tested. The cap remains an approximate constraint node with inverse mass 1, not a true analytic massless junction.

**Before/after measurements:** Godot 4.6.2 headless `tests/cap_diagnosis.gd`, 240 steps at 120 Hz. Zero-gravity horizontal push, displacement in pixels: free object 1351.45→1351.45; one cap 11.61→675.74 (ordinary 1 kg comparison 675.74); two caps 5.82→451.09 (ordinary 451.09); four caps 5.81→282.11 (ordinary 302.31); eight caps 2.91→195.80 (ordinary 202.24). Under gravity, vertical displacement: free object 1351.45→1351.45; one cap 81.22→709.81; two caps 50.41→486.16; four caps 5.81→282.04; eight caps 2.91→195.80. Caps do not themselves receive gravity, so these drops need not match the ordinary-body comparison (about 1351 px). Cap end velocities changed from exactly zero to nonzero values consistent with motion. All measured positions and velocities remained finite.

A separate 240-step zero-gravity test in `tests/cap_velocity_check.gd` gave identical rigid-link displacement with a cap and an ordinary endpoint (675.705 px), with a maximum link error of 0.0 px in both. Rope-connected displacement was 677.11 px with an ordinary endpoint and 722.24 px with a cap; max endpoint separation beyond the 80 px rope length was 67.0 and 79.44 px respectively. Ropes are unilateral, their particles have mass, and the ordinary endpoint collides while the cap does not; this test does not isolate a new rope regression. An unattached cap remained fixed at (220,180) with zero velocity despite gravity, a wall overlap and selected-object push input. The sliding diagnostic changed from cap body displacement (139.96,142.17) to (142.40,112.96) px, compared with ordinary slider (221.71,154.67); the guide and its constraint still affect the result, so this is not evidence of complete sliding parity.

The simplified diamond test (`tests/cap_scissor_diagnosis.gd`, 1200 steps) changed from late mean driver speed 0.0037 to 21.87 px/s for cap joints; the ordinary-joint comparison was 15.22 px/s. All remained finite, with maximum link error below 0.001 px for the cap version. This shows removal of strong damping and a material change in motion, not proof that the actual multistage V4 scissor lift no longer bounces. No FPS or CPU performance measurement was collected.

**Regression tests run:** `unified_links_check.gd`, `three_mechanics_check.gd`, `actuator_check.gd`, `breakable_link_check.gd`, `manual_break_check.gd`, `rope_types_check.gd` and `level_editor_check.gd` all passed. `campaign_replays.gd` passed 18/18 sampled replays. All used `/Applications/Godot-4.6.2.app/Contents/MacOS/Godot --headless --path . --script res://tests/<name>.gd` with local log files. The recurring macOS certificate lookup warning appeared; no new crash was observed in these runs. No rendered interactive playtest was performed.

**Known issues and next steps:** Test the real saved V4 scissor lift before claiming its bouncing fixed. Reproduce by building or loading its multistage cap structure, run it with and without input for several minutes, and measure joint error, speed and energy. A cap still has inverse mass 1 in the solver; many caps therefore contribute effective inertia and can change movement relative to an ideal massless mechanism. Long rope stretch, sliding-guide collisions, extreme mass ratios and conflicting constraints remain subject to existing solver limitations. Next, run focused long-duration V4 and cap-on-sliding-guide tests and inspect the result in the rendered game.

**Files changed:** `scripts/world.gd` contains the two-line cap-specific physics correction and comment. `tests/cap_velocity_check.gd` adds a reproducible rope/link/collision diagnostic. Existing `tests/cap_diagnosis.gd` and `tests/cap_scissor_diagnosis.gd` were rerun without changes. This report entry was appended; earlier history remains intact.

---

# Development session — 2026-11-24: Ramp contact reliability

**Reported issue:** Balls appeared to catch inside ramps or fail to slide when pushed, particularly with extendable rigid links. The user's saved `coolMazeThing` was inspected and tested read-only; no custom level or campaign data was modified.

**Confirmed defect and correction:** `collide_bodies()` processed a body's terrain before resolving its contacts with later bodies. A later body could then push the earlier one inside a ramp, leaving it embedded at the end of the solver pass. A controlled two-ball case measured 3.27 px of ramp penetration after one `collide_bodies()` call. `scripts/world.gd` now records an earlier body's safe position before pair correction and reruns terrain contact only for bodies moved after their terrain pass. It sweeps from that safe position against walls and ramps, applies the existing ramp projection, and restores the original step history for velocity reconstruction. The same case measured 0.0 px penetration afterward. The existing collision shapes, ramp geometry, controls, force tuning and ordinary solver order otherwise remain unchanged.

**Status:** Complete for the reproduced body-contact ordering defect. Partial for the broad complaint: this change does not make all coolMazeThing arrangements slide under every held input. The test with S+D showed the target near x=213.73 for several seconds while the motor target grew from about 387 to 537 px and actual anchor–target distance stayed near 305 px. Ramp penetration in that path was below 0.00004 px. The first slope rises 40 px in 40 px (45 degrees); a later rise is 80 px in 20 px (about 76 degrees). The level also has ramp and wall geometry close together. These observations indicate a force/geometry stall in that path rather than the confirmed penetration bug. Other input sequences and subjective control feel remain untested.

**Tests performed:** Godot 4.7 headless `--script res://tests/ramp_pair_probe.gd`: before 3.27 px, after 0.0 px ramp penetration. `ramp_pit_physics.gd`, `ramp_pit_gameplay.gd`, `physics_broadphase_check.gd` and `actuator_check.gd` passed. `campaign_replays.gd` passed 18/18 sampled replays. `ramp_actuator_probe.gd` and `ramp_contact_scan.gd` sampled ordinary pushing and motorized links over several slopes and start positions; no sampled ramp penetration exceeded roughly 0.00004 px, though steep slopes greatly reduced progress. `ramp_saved_level_probe.gd` loaded the saved coolMazeThing read-only and ran held D, S, S+D and W+D for 600 steps each; the S+D path reached x=510.56 eventually but paused for long intervals at the first and third rises. These are automated physics tests, not interactive playtesting. No rendered FPS or CPU performance measurement was collected. The recurring macOS certificate lookup warning appeared; no new crash was observed.

**Known issues and next steps:** With a steep ramp and a motor that pushes partly downward, holding D or S+D may reach a physical stall despite no penetration. Reproduce in coolMazeThing by holding S+D from the initial state and observing the target near the first ramp around x=214; the motor target increases while actual distance lags. This fix does not change that balance. Test the level interactively and consider level geometry or targeted motor contact behavior only after identifying the desired motion. Recheck cases with several overlapping bodies, a ramp touching a wall, and high-speed motor impacts; the new final terrain pass can leave a small body–body overlap for the next solver pass. Existing unresolved physics limitations remain.

**Files changed:** `scripts/world.gd` contains the targeted contact-order correction. `tests/ramp_pair_probe.gd` is a regression test; `tests/ramp_actuator_probe.gd`, `tests/ramp_contact_scan.gd`, and `tests/ramp_saved_level_probe.gd` are reproducible diagnostics. This report entry was appended without removing history.

---

# Development session — 2026-11-26: Breakable strings require L

**Change and status:** Breakable strings now remain intact under any tension until the player presses L with an attached object selected. This is complete within the tested automated scope. `scripts/world.gd` no longer accumulates overload time or calls `break_rope()` from the physics step. `scripts/game.gd` no longer has the old B-only break shortcut in its network-splitting test scenario and no longer renders a countdown-to-break warning. The existing tension color remains. `scripts/level_editor.gd` explains L-only breakage and no longer exposes ineffective break-force and break-delay controls. Existing level files containing those fields still load; the fields are ignored, so saved levels are not destructively converted. Manual L breakage, network recomputation, selection rules and restart behavior remain in place. `README.md` documents the rule.

**Tests actually run:** Godot 4.7 headless `--script res://tests/rope_types_check.gd` passed four checks, including 30 high-load steps with a deliberately tiny legacy break threshold: the string stayed active, then an explicit break separated the network. `manual_break_check.gd`, `breakable_link_check.gd` and `level_editor_check.gd` passed. `campaign_replays.gd` passed 18/18 sampled replays, including Snap and Divide and Conquer. `overhaul_campaign_check.gd` loaded and advanced 40/40 campaign levels for one step. No rendered interactive playtest or FPS measurement was performed. The recurring macOS certificate lookup warning appeared; no new crash was observed.

**Files changed:** `scripts/world.gd` removes automatic rupture; `scripts/game.gd` removes the alternate key and obsolete visual warning; `scripts/level_editor.gd` updates the inspector; `tests/rope_types_check.gd` tests the new rule; `README.md` documents compatibility; this report appends the result.

**Known issues and next steps:** Old JSON `break_force` and `break_delay` values remain stored but are inert; reproduce by loading an older custom breakable rope and observing that high load does not snap it. Test L on a loaded custom level with real keyboard input and verify the breakable visual at normal zoom. Previously documented physics and editor limitations remain.

---

# Development session — 2026-11-26: Optional rigid-link object collision

**Change and status:** Added a **Collide with objects** modifier to the rigid-link inspector, including multiple-link selection. Enabled links now collide along their finite span with ordinary movable or fixed objects; the closest point on the link shares a mass-weighted positional correction between the contacted body and both link endpoints. Endpoints and objects explicitly attached as sliders to that same guide are excluded to avoid conflicting constraints; Connection Caps remain collision-free. Broken/inactive links do not collide. The existing Sliding modifier checkbox was removed from the inspector. The separate Sliding Joint tool and old saved sliding-joint data remain functional. New levels store `collide_with_objects` in the existing modifier list; existing links without it remain noncolliding. This is complete within the tested automated scope. Continuous high-speed swept link collision and rendered visual inspection remain unverified.

**Files changed:** `scripts/world.gd` adds the opt-in link/body contact pass within the existing solver loop. `scripts/level_editor.gd` replaces the Sliding checkbox with the new modifier and stops adding the obsolete flag when creating a joint. `scripts/editor_model.gd` validates the new modifier while accepting legacy Sliding flags. `tests/link_object_collision_check.gd` covers behavior and persistence. `README.md` documents the editor workflow; this report entry preserves prior history.

**Tests actually run:** Godot 4.7 headless `--script res://tests/link_object_collision_check.gd` passed 14 checks: default noncollision, enabled penetration correction, distant body, inactive link, movable-endpoint reaction, cap exclusion, slider-on-guide exclusion, data validation/loading, editor checkbox presence, toggle/undo/save/load, and a falling body resting on a fixed colliding link. `three_mechanics_check.gd`, `actuator_check.gd`, `breakable_link_check.gd`, `level_editor_check.gd` and `physics_broadphase_check.gd` passed. `campaign_replays.gd` passed 18/18 sampled replays. No interactive GUI test or FPS measurement was performed; recurring macOS certificate lookup warnings appeared. No new crash was observed.

**Known issues and next steps:** The contact is a discrete positional correction; a very fast small body may tunnel across the link in one frame. Reproduce with a high velocity perpendicular to a thin link. Dense networks of colliding links may cost more solver time, and unresolved overconstrained structures can jitter. Test interactive editor selection, link/body contact at normal game speed, high-speed impact and performance with many enabled links before relying on it in campaign levels. Previously documented physics and editor limitations remain.

---

# Development session — 2026-11-26: Object type selector

**Requested and implemented:** Added an Object Type dropdown to the level editor's selected-object properties, modeled on the link modifier panel. It switches existing objects among Object, Light, Heavy, Anchor, Connection Cap, Slider and Rotor without replacing the body index or deleting its connections. Separate Buoyancy, Sticky and Target checkboxes allow compatible properties to be combined. Multiple selected objects can receive one base type, buoyancy or sticky state together. Target remains exclusive to one movable object. Converting to a cap or fixed type clears incompatible target and special-force flags. Conversion is undoable and uses the existing level format. A cap's fixed solver weight and noncolliding nature are explained rather than exposing inert mass/radius controls.

**Status:** Complete within automated editor/data scope. Actual rendered interaction and usability have not been visually tested. Existing custom levels and campaign data were not rewritten.

**Files changed:** `scripts/level_editor.gd` adds the selector, compatible property toggles and multi-selection editing; `tests/object_type_selector_check.gd` covers conversion, undo/redo, persistence and runtime loading; `README.md` documents usage; this report entry is appended.

**Tests performed:** Godot 4.7 headless `--script res://tests/object_type_selector_check.gd` passed nine checks: seven base choices, Light conversion preserving a link, undo, redo, cap clearing target, multi-object Heavy conversion, buoyancy toggle, save/load and runtime properties. `level_editor_check.gd`, `object_colors_check.gd`, `light_object_check.gd`, `level_editor_playtest_check.gd` and `editor_save_name_check.gd` passed. `campaign_replays.gd` passed 18/18 sampled replays. No interactive GUI playtest or FPS measurement was performed. The recurring macOS certificate warning appeared; no new crash was observed.

**Known limits and next steps:** Changing base type intentionally applies its default radius and mass, so manually tuned values are replaced; Undo restores them. A mixed-type multi-selection shows no preselected type until one is chosen. Changing a connected object to a fixed anchor or cap can alter the mechanism's physics, so playtest the result. Visually inspect the property panel at normal window sizes and exercise multi-selection with real mouse input. Previously documented physics and editor limitations remain.

---

# Development session — 2026-11-27: Mobile motorized pivots

**Task and architecture:** Added a three-object angular constraint to the existing point and rope solver. A pivot stores first arm reference `a`, center `p`, second arm reference `b`, an unwrapped commanded relative angle, motor speed, per-step torque budget, optional angle range, Passive, Breakable, and active state. Its measured angle initializes from geometry on the revolution nearest the configured target; editing the starting angle therefore creates a real motor adjustment rather than mislabeling the current geometry. Each physics step tracks the signed angle with wrap handling, advances the command once if any of its three objects is selected and Q/E is held, then applies six mass-weighted positional corrections within a shared torque budget. The solver reconstructs movable body and Connection Cap velocities through its existing path. No world-space pivot anchor or replacement physics engine was introduced. Pivot edges participate in collision-network connectivity; L removes only the angular constraint and recalculates networks with the existing overlap suppression. Existing ropes and links remain separate constraints. Q turns counterclockwise and E clockwise in screen coordinates; holding both gives zero command. The motor holds its target when released. Passive ignores the motor, but enabled stops still apply bounded correction. The default torque is 20,000 solver units and can be adjusted independently of the default 1 rad/s speed.

**Editor and persistence:** Added a Motorized Pivot tool: click center, first arm reference, second arm reference. The inspector edits starting angle and min/max in degrees, speed, torque, angle limits, Passive and Breakable. An orange three-arm indicator and selectable marker show the pivot; an arc previews enabled limits. Pivot definitions use an optional `pivots` array in the existing version-1 custom-level format. Old files omit that array and normalize to empty. Validation checks distinct in-range references, nondegenerate initial arms, finite settings and positive speed/torque. Deleting an object removes attached pivots and remaps surviving references; pivot deletion and undo work. Save/load, playtest restart and return-to-edit rebuild the pivot from the unsimulated definition. The existing campaign data was not edited. README and in-game/editor controls now mention Q/E and pivot breakage.

**Implementation status:** Core mobile motor, two directions, angle holding, full-turn unwrapping, mass-weighted reaction, torque-limited stall, anchored and buoyant use: **Complete within automated cases**. Passive hinge, angle stops and Breakable with L: **Complete within automated cases**. Editor creation, property editing, deletion, file persistence and playtest restoration: **Complete within automated cases**. Full rotating sticker use case: **Partial**; a representative square chassis with three sticky balls rotated, extended, adhered to a right wall and retracted in an automated test, while floor/ceiling aiming and interactive handling were not verified. Interactive keyboard and rendered GUI usability: **Partial/untested**. No campaign level was added or changed.

**Tests actually run:** Godot 4.7 headless `--script res://tests/pivot_check.gd` passed 38 checks (exit 0): clockwise/counterclockwise, edited starting-angle tracking, release hold, 800-step turn crossing 360° and wrap, powered and passive limits, passive momentum, L break, network split without velocity change, mobile translation, fixed and buoyant structures, low-torque lag, cap velocity, actuator coupling, two pivots, slider coexistence, representative sticker chassis rotation, extension, wall adhesion and retraction, validation, loader, restart, save/load, object deletion, simulated editor clicks, inspector speed change, playtest break/reset and return-to-edit restoration. The full-turn check reached target and tracked angle 8.24 rad with unequal 50/70 px arms. The representative chassis tracked angle 2.55 rad against a 2.57 rad target, extended its actuator from 70 to 120 px, attached at least one sticky ball to the adhesive right wall, then retracted below 80 px; sampled positions and velocities remained finite. These are automated in-engine simulations, not interactive playtesting. During development an angular-gradient sign error caused the initial hold/full-turn/limit checks to fail; correcting the gradient fixed those cases. A separate equal-length ordinary-ball full-turn test stalled near 6.12 rad when the arm objects physically collided at the same radius; using different arm lengths passed without disabling collision. A synthetic headless key event did not drive `Input.is_key_pressed(KEY_E)` and was removed from the final test; the physical Q/E keyboard path remains unverified in an interactive window.

Regression commands using the same Godot binary and `--headless --path . --script res://tests/<name>.gd`: `actuator_check.gd`, `unified_links_check.gd`, `three_mechanics_check.gd`, `breakable_link_check.gd` and `level_editor_check.gd` exited 0 with their checks passing; `campaign_replays.gd` completed 18/18 sampled unchanged-level replays. `cap_velocity_check.gd` exited 0 and printed the established ordinary/cap rigid-link horizontal displacement of 675.705 px for both, plus its existing rope diagnostics. `--headless --path . --quit` also loaded the project. The recurring macOS system certificate lookup warning appeared in these runs. No new crash was seen. No rendered GUI interaction, FPS, CPU profile, or sustained real-time performance measurement was taken.

**Known issues and reproduction:** Equal-length ordinary arm balls can contact each other near a full revolution and halt rotation. Reproduce by linking two radius-4 balls 50 px from the same center and driving the pivot through approximately 2π; the existing body collision prevents them occupying the same point. Use unequal arm lengths or noncolliding Connection Caps where a full turn is desired. With low torque, a passive stop can remain beyond its configured angle under a large immediate displacement; the 20,000-unit default only made a small correction to an arm manually moved from π/2 to π in 60 steps, while 1,000,000 units brought it inside the stop. This is force-limited behavior, but stop hardness needs tuning for heavy mechanisms. Contradictory links or obstacles may cause lag or jitter; long-duration multi-pivot and high-load sticker tests were not performed. The right-wall sticker test does not establish floor/ceiling aiming, reliable attachment in a crowded level, or interactive control feel. Physical keyboard, visual marker clarity at normal zoom, and performance with many pivots remain untested. Previously documented unresolved issues remain open.

**Files changed:** `scripts/world.gd` adds pivot state, angle solver, input command and network split handling. `scripts/levels.gd` loads optional pivot definitions. `scripts/game.gd` adds Q/E input, L break handling and gameplay drawing/help. `scripts/editor_model.gd` adds blank/normalization/validation and deletion remapping. `scripts/level_editor.gd` adds the tool, inspector and help. `scripts/editor_canvas.gd` adds three-click creation, selection and visual range. `tests/pivot_check.gd` adds the in-engine checks. `README.md` documents use and limits. This report entry is appended without replacing earlier history.

**Recommended next steps:** First playtest a saved custom pivot level with actual Q/E and L keys, inspect the editor marker and limit arc, and exercise a loaded level through return-to-edit. Next extend the sticker test beyond its verified right-wall contact to adhesive floor, left wall and ceiling contacts, including detachment and repositioning. Tune the torque range and stop behavior from those measurements. Finally profile dense multi-pivot scenes at 120 physics ticks and check whether broadphase or iteration changes are warranted. Overall project status: playable existing campaign plus an experimental, editor-accessible pivot mechanic; the full sticker workflow is not yet verified.

---

# Development session — 2026-11-27: Q/E playtest control and mobile pivot correction

**Reported failure and root cause:** The user reported that a pivot centered on an ordinary movable object did not rotate when Q/E was pressed. The prior 38 solver tests did not exercise the gameplay input/selection path with a larger free structure. A new test built a freely moving square chassis and triangular rigid arm through the actual editor placement tools, entered editor playtest, clicked the movable center, and advanced gameplay with its pivot input action. Selection was correct and the commanded target advanced by 1.0 rad. With the old 20,000 default torque, however, the measured relative angle moved *opposite* the E command: initial 1.571 rad, target 2.571 rad, measured 1.267 rad after 120 physics steps. Gravity and the coupled masses/rigid links overwhelmed that default motor budget. The mechanism could therefore appear to ignore Q/E even though input reached the controller. In a separate anchored reproduction, the old default also failed to hold: target 2.07 rad, measured 1.16 rad after release. This confirms that the default torque, not the angular-gradient formula or pivot loading, was the main cause for the movable mechanism tested here. The earlier anchor-selection defect was real but was not the cause of the user's movable-center report.

**Correction and status:** Newly created pivots now default to 1,000,000 torque units, independently of their 1 rad/s speed. Existing custom pivots saved with the exact previous 20,000 default and no `torque_version` marker are upgraded on load; explicitly nondefault values remain unchanged. The new free chassis reached measured angle 2.57079 rad against the 2.57080 rad E target after 120 steps. It held that target after release; Q reached measured 0.57080 rad against a 0.57080 rad target. No solver algorithm, ordinary-object physics, rigid-link behavior, or campaign content was changed. Q/E now use explicit physical-key InputMap actions registered by the gameplay node, allowing input to be exercised in a gameplay-path test. Fixed anchors participating in pivots can be selected and remain selected across physics steps; this additional correction is retained, though it addresses a different configuration. Gameplay hint text says “Q/E turn pivot.” **Implementation status: Partial verification**: editor construction, selection, mapped actions, target updates, solver response and hold pass in automated in-engine playtest. Actual human/OS keyboard delivery to the rendered game window was not verified, so this report does not claim the physical keyboard bug fully closed. The previous default is **Changed**; legacy default migration is **Complete within tested data cases**.

**Tests performed:** Before the changes, `tests/pivot_gameplay_check.gd` failed selecting a central fixed anchor (one failure). After the selection fix but with 20,000 torque, the anchored test received E but failed hold and Q motion (target 2.07 vs angle 1.16 after release; Q target 1.07 vs angle 1.58). The movable square/arm reproduction with 20,000 torque showed the opposite-direction measurement above. After the torque change, Godot 4.7 headless `--script res://tests/pivot_gameplay_check.gd` passed 23 checks (exit 0): editor creation of anchored and freely moving multi-link mechanisms, playtest population, center selection, physical-key event registration, E/Q action-driven rotation through `game.gd`, selection persistence, release hold, Passive ignoring motor input, W/S via Up/Down action paths, A/D via Left/Right action paths, and old-default/nondefault migration. The test uses `Input.action_press` to simulate a held action; it is **not** a physical keyboard test. A synthetic `Input.parse_input_event` for E did not set the action in this headless environment, so it was not treated as proof of keyboard delivery. `pivot_check.gd` passed its 38 existing physics/editor checks. `actuator_check.gd`, `level_editor_check.gd`, `unified_links_check.gd`, and `three_mechanics_check.gd` passed; `campaign_replays.gd` completed 18/18 unchanged-level replays. A non-headless Godot 4.7 process started using the Compatibility renderer, but the computer-use interface could not bind its game window for a real keyboard trial; that trial remains **untested**. The recurring macOS certificate lookup warning appeared in headless runs. No new crash was observed in the completed tests.

**Physics/performance:** The before/after mobile angle measurements above were collected over 120 steps at 120 Hz. They measure motor response, not FPS or CPU performance. No frame-rate or performance profile was collected. The higher torque can generate larger positional corrections under obstruction; its stability with dense or contradictory user mechanisms is not yet established. Existing tests confirmed finite values in their sampled cases, but long-duration load testing was not done.

**Known issues and reproduction:** The old torque deficit can be reproduced in the new regression by setting the free chassis pivot runtime torque to 20,000, selecting its movable center and holding the clockwise action for 120 steps: the target rises to 2.571 rad while the actual angle falls to about 1.267 rad. A saved custom pivot with a deliberate nondefault low torque can still stall under gravity by design. Legacy records with exactly 20,000 and no version marker are treated as the former default even if a user deliberately chose that exact value; the original intent cannot be distinguished. Physical Q/E keypresses in a rendered window, UI focus behavior, and a user's exact unsaved contraption remain unverified. Equal-radius arm collisions and the other pivot limitations from the previous entry remain open.

**Files changed:** `scripts/game.gd` adds explicit Q/E actions, permits selecting pivot-participating fixed centers, retains their selection and clarifies the hint. `scripts/level_editor.gd` creates pivots with a stronger versioned torque default and displays it. `scripts/levels.gd` loads the new default and interprets unversioned old-default pivot data compatibly. `scripts/editor_model.gd` upgrades old-default pivot definitions when loading into the editor. `tests/pivot_gameplay_check.gd` adds the editor-to-playtest input and mobile mechanism reproduction. `README.md` documents the new default and selection behavior. This report entry preserves the earlier history.

**Next steps and summary:** Test Q and E with actual key holds in the rendered Godot 4.7 editor playtest, including an ordinary movable center in the user's mechanism; inspect the selected outline and measured motion before declaring the user-reported bug closed. Then test high-torque obstruction, opposing motors and sustained operation for instability or excess energy. The automated gameplay path now demonstrates a moving, holding free-structure pivot, but physical keyboard verification remains outstanding.

---

# Development session — 2026-11-27: SquareStickerThingv2 pivot topology investigation

**Reported behavior and exact source:** The user reported that Q/E appeared to turn the pivot indicator or center but did not rotate the attached rigid links in `SquareStickerThingv2`. The saved custom level was read from `user://custom_levels/SquareStickerThingv2.json` and copied read-only into `tests/fixtures/SquareStickerThingv2.json` for repeatable testing. It has nine ordinary movable objects, 16 links, three extendable links, a square chassis, and a three-ball sticky assembly. Its pivot is `a=4` (upper sticky ball), `p=8` (movable center), `b=6` (lower sticky ball), with speed 12 rad/s and torque 100,001. The two reference balls belong to the *same* sticky assembly: ordinary rigid links run from 4 through 5 to 6 and through 7, while three center-to-sticker actuators hold the assembly geometry. The pivot therefore commands an angle *inside* a rigid assembly, rather than an angle between chassis and assembly. This is a topology conflict, not an absent input or selection. The original user level was not overwritten.

**Measured root cause:** The saved level was loaded through the editor into its actual playtest world, object 8 was selected, and gameplay pivot actions were held for 60 complete 120 Hz physics steps. E advanced its target from 0.9273 to 6.9273 rad, but the measured angle from positions of objects 4, 8 and 6 changed by only -0.000091 rad. Q moved its target to -5.0727 rad, but the measured angle changed by only -0.000188 rad. The sticky assembly's *world* orientation changed by about +1.005 rad in both runs due to other motion; this explains why the visual indicator, which is drawn from the actual current object positions, can appear to turn while the relative pivot angle stays fixed. It does not draw the commanded target angle. A focused correction probe measured included angle 0.927295 before correction, 0.929728 immediately after `constrain_pivots`, and 0.927321 after six `constrain_links` passes. Thus subsequent rigid-link constraints undo almost all angular correction. Maximum link length error in the full saved-level runs was under 0.047 px, showing the rigid geometry remained enforced. Increasing torque alone would fight this impossible request and is not the correction.

**Correction:** Created a separate loadable custom level, `user://custom_levels/SquareStickerThingv2_PivotFixed.json`, leaving the user's original intact. The copy changes the pivot's first reference to chassis object 1, second reference to arm carrier object 7, and keeps movable center 8. Its initial angle is recomputed from those three positions. Speed was changed from 12 to 1 rad/s, and torque from 100,001 to 1,000,000, based on comparative runs: with correct references but 100,001 torque, the arm overshot the 1 rad target by about 1 rad; at speed 12 even with 1,000,000 torque, measured maximum link error reached about 36.8 px after 60 steps. At speed 1 and torque 1,000,000, the physical assembly tracked a 1 rad turn with link errors around 0.04 px. This is a level-configuration correction; `scripts/world.gd`, the rope solver and the motor constraint algorithm were not changed. The editor now marks pivots red and warns in the inspector/creation status when both references are connected through the same nonextendable rigid assembly without passing through the center. It advises choosing one chassis reference and one moving-arm reference. This is a warning, not a ban: some intentionally deformable or breakable designs may still use such geometry.

**After-correction measurements:** The corrected setup was loaded into editor playtest and measured *after full physics steps*, using the positions of the three reference objects and, independently, the orientation of sticky objects 4–6 relative to chassis objects 2–1. E for 120 steps produced target 1.785398 rad, measured included angle 1.785399 rad, and sticky-assembly relative orientation change +1.0023 rad. Q produced target -0.214602 rad, measured -0.214601 rad, and assembly relative orientation change -0.9980 rad. The 4–6 sticky span remained about 80 px in both directions; the assembly, not just its indicator, rotated relative to the chassis. After release the included-angle error stayed below 0.000001 rad in these runs. The saved corrected copy was independently loaded from `user://` and its E turn was rechecked in playtest.

**Status:** Root-cause diagnosis for the supplied saved level: **Complete**. Corrected copy, editor topology warning, and automated editor-playtest rotation of the full sticky assembly: **Complete within tested cases**. Original `SquareStickerThingv2`: **Unchanged and still has the conflicting pivot definition**. Actual rendered keyboard and subjective handling of the corrected copy: **Untested**. The previous general pivot implementation remains **Partial** outside these cases; long-duration and crowded-mechanism reliability were not established. No campaign data or global physics behavior changed.

**Tests performed:** Godot 4.7 headless `--script res://tests/square_sticker_pivot_probe.gd` produced the before/after correction, target, actual-angle, assembly-orientation and link-error measurements above. `--script res://tests/square_sticker_pivot_check.gd` passed 12 assertions (exit 0): original validation, same-assembly detection and editor warning, E/Q failure reproduction on the original, corrected chassis/arm references, E/Q movement of the complete assembly, rigid span preservation, post-release hold, corrected-copy load and playtest motion. `pivot_gameplay_check.gd` passed 23 checks, `pivot_check.gd` passed 38 checks, `actuator_check.gd` and `level_editor_check.gd` passed, and `campaign_replays.gd` completed 18/18 sampled unchanged-level replays. These use action simulation and real Godot physics, not human keyboard input. The recurring macOS certificate lookup warning appeared. No crash was observed in completed tests. No FPS, CPU profile or rendered performance measurement was collected.

**Known issues and reproduction:** Load the original `SquareStickerThingv2`, select center object 8, and hold Q or E: the target advances, but the physical included angle between sticky objects 4 and 6 remains essentially fixed because their rigid links close the assembly. This original remains deliberately unchanged so the user's design history is preserved. The corrected copy still needs manual playtesting under actual Q/E key holds, W/S deployment, adhesion to different surfaces and sustained collisions. Its speed/torque choices were tested for one-second turns and short holds; behavior under long operation or a blocked arm remains unknown. The editor warning detects only nonextendable rigid paths between references without the center; other overconstraints may not be flagged. Previously documented physical-key and dense-mechanism limits remain open.

**Files changed:** `scripts/editor_model.gd` adds same-assembly path detection. `scripts/level_editor.gd` shows creation and inspector warnings. `scripts/editor_canvas.gd` colors a misconfigured pivot marker red. `tests/fixtures/SquareStickerThingv2.json` is a reproducible copy of the user's original level data. `tests/square_sticker_pivot_probe.gd` records diagnostic physics measurements; `tests/square_sticker_pivot_check.gd` asserts the failure and corrected behavior. `README.md` explains cross-assembly reference selection. `user://custom_levels/SquareStickerThingv2_PivotFixed.json` is the new playable copy; the original file was not modified. This dated report entry was appended with prior entries preserved.

**Next steps and summary:** Open **SquareStickerThingv2 Pivot Fixed** from the editor's custom-level list and playtest it with physical Q/E while observing the entire sticky arm relative to the square. Then test actuator deployment, adhesive contact and blockage at the desired surfaces. If the corrected copy feels wrong despite measured rotation, tune its speed/torque and geometry based on that playtest, without weakening link constraints. The demonstrated bug in the original is an internally constrained pivot reference pair; the corrected copy rotates the complete assembly in automated physics, while interactive confirmation remains outstanding.

---

# Development session — 2026-11-27: Reliable sticky contact and P release

**Request and root cause:** The user requested easier sticking on adhesive surfaces, fewer micro-bounces, and P to unstick selected sticky objects. They clarified that ordinary movement should not pull an attachment free. A pre-change 300-step, 120 Hz probe dropped a single radius-10 sticky ball onto an adhesive floor with strength 2,000: from rest it attached 11 times, detached 11 times, and ended unstuck. Initial speeds of 100, 300 and 600 px/s also produced 12 attach/detach cycles each. On the first capture the old solver placed its center at y=89.5 against a floor beginning at y=100, although the collision clearance is y=90.0. It then reconstructed an 88.14 px/s impact velocity. The next wall pass moved the ball to y=90.0, and the force check interpreted that half-pixel correction plus stale velocity as an overload. It detached and entered the 0.2-second cooldown. This reproduced the reported micro-bounce without ropes, links or player input.

**Changes and architecture:** `scripts/world.gd` now detects adhesive proximity within 2 px but places a captured ball at its actual collision clearance. It treats capture as an inelastic attachment and reconstructs zero velocity while the ball remains stuck, removing the false impact force in the following step. The existing per-body force check still detaches an attachment if a real solver correction exceeds its configured Stick force. `release_sticky(index)` removes only the selected body's attachment and applies the existing 0.2-second cooldown; it adds no impulse or position change. `scripts/game.gd` handles a single P key press for every selected sticky object in gameplay and editor playtesting, ignores keyboard repeat and text-field focus, and shows the P control hint. Other selected objects are unaffected. New sticky objects use a configurable 50,000 force default, and the editor inspector now permits values up to 200,000. Older custom objects stored with the exact former 2,000 default and no strength-version marker are upgraded to 50,000 when loaded into the editor; explicitly nondefault values remain unchanged. The level loader uses the stronger default only when no strength was specified. This does not rewrite existing custom-level files or change rope, link or pivot constraints. The editor help and README were updated.

**Implementation status:** Adhesive capture and stable resting contact on a floor, vertical wall and ceiling underside: **Complete in automated single-ball and editor-playtest cases**. P release of one or several selected sticky objects, cooldown, restart and save/load preservation: **Complete in automated cases**. Ordinary direct or linked horizontal movement leaving an attachment intact: **Complete in the tested 300-step cases**. Configurable force detachment: **Complete in the existing targeted test**. Existing custom-level default migration: **Complete in fixture tests**, with a compatibility caveat below. Rendered GUI feel, actual physical P key and large crowded sticker assemblies: **Partial/untested**. No campaign level data was edited.

**Actual tests and measurements:** After the correction, `tests/sticky_contact_probe.gd` at 120 Hz for 300 steps reported exactly one attachment, zero detachments, final y=90.0 and zero velocity for initial downward speeds 0, 100, 300 and 600 px/s. Sustained direct A/D-equivalent pushing and pushing a linked object for 300 steps produced zero detachments at strength 2,000; they also stayed attached at 20,000. `tests/sticky_release_check.gd` passed 22 assertions (exit 0), including floor/wall/ceiling contact clearance, velocity, movement while stuck, ordinary-wall exclusion, new and migrated strength values, saved SquareStickerThingv2 fixture migration, editor placement, simulated P with no selection, Shift-selected dual release, no launch impulse, cooldown, later reattachment, ordinary-only selection, restart, return-to-edit, and save/load. `machinery_check.gd` passed its five checks, including detachment at deliberately low strength 10. The first post-change `pivot_check.gd` run failed one existing representative sticker-assembly adhesion assertion at strength 20,000; increasing that test assembly's attachment setting to 50,000 made its adhesion and retraction assertions pass without changing the pivot or links. Final regression runs of `pivot_check.gd`, `square_sticker_pivot_check.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd`, `manual_break_check.gd`, `physics_broadphase_check.gd` and `campaign_replays.gd` exited 0; campaign replay finished 18/18 sampled levels. All tests were Godot 4.7 headless `--path . --script res://tests/<name>.gd` with local log files. These use actual game physics and simulated input events, not human keyboard playtesting. The recurring macOS certificate lookup warning appeared; no new crash was observed. No FPS, CPU profile or rendered performance measurement was collected.

**Known issues and reproduction:** Force detachment remains possible under a strong actuator, collision or contradictory rigid-link correction. Reproduce by setting a stuck object's Stick force very low (the machinery test uses 10) and applying movement; the attachment releases and cannot reattach until cooldown expires. This is intentional but requires tuning in dense user contraptions. A saved custom object with a deliberately chosen value of exactly 2,000 and no version marker is indistinguishable from the old default and is upgraded on editor load; different explicit strengths remain intact. The 2 px capture gap may cause an object passing very close to an adhesive surface to snap to it, which is intended for easier sticking but has not been assessed by interactive playtesting. Physical P keyboard delivery and UI focus in a rendered game were not tested; the headless game-handler path passed. Previously documented pivot, collision and performance limitations remain open.

**Files changed:** `scripts/world.gd` adds contact projection, velocity handling, stronger fallback and manual release. `scripts/game.gd` adds P handling and control text. `scripts/levels.gd` uses the new fallback for unspecified strength. `scripts/editor_model.gd` migrates old custom defaults. `scripts/level_editor.gd` sets the new default, inspector range and help text. `tests/sticky_contact_probe.gd` records repeat-attachment and movement diagnostics. `tests/sticky_release_check.gd` covers the editor-to-playtest release workflow. `tests/pivot_check.gd` sets its highly loaded representative sticker assembly to strength 50,000. `README.md` documents the changed behavior. This report entry was appended without removing earlier history.

**Next steps and summary:** Playtest sticky contact and P release in the rendered game, especially with the corrected square sticker contraption, adhesive walls/ceilings, rapid actuators and multiple simultaneous attachments. Adjust per-object Stick force where a design should detach under a particular load. The original micro-bounce was reproduced and eliminated in the measured cases; ordinary movement held the attachment, while P released it deliberately. Broader interactive feel and dense-mechanism reliability remain unverified.

# Development session — 2026-11-27: Refresh selected connection lengths

**Task and changes:** Added the editor button **refresh current selected and connected link and rope lengths**. It sets the initial length of selected ropes and links, plus every rope and link directly attached to a selected object, to the distance between their current design endpoints. It updates ordinary, elastic and breakable rope definitions through their shared length field; it also handles ordinary, breakable, extendable and stationary link definitions. For ropes and extendable links, it expands minimum or maximum travel limits only when necessary to include the new length. For stationary links, it recaptures the endpoint direction offset. It skips coincident endpoints and rope spans beyond the 3,000-unit validation limit. One press creates one undo checkpoint for all changed connections; no selection or no actual changes leaves the design and undo history untouched. Existing physics and campaign data were not modified. The editor help and README explain the button.

**Implementation status:** Button, selected-item and directly connected-item behavior, limit adjustment, stationary direction refresh, undo/redo, save/load, and playtest initialization: **Complete in automated checks**. Rendered GUI interaction with a physical mouse: **Not tested**. No physics change was needed.

**Actual tests:** Godot 4.7 headless `--path . --script res://tests/editor_refresh_lengths_check.gd` passed 18 checks (exit 0), including button discovery and activation, selected ropes/links/objects, unrelated-connection isolation, actuator/rope limit expansion, stationary offset, coincident endpoints, undo/redo, validation, save/load, playtest initialization and return to edit. `level_editor_check.gd`, `level_editor_playtest_check.gd`, and `actuator_check.gd` each exited 0 with all their assertions passing. An initial compile run failed because two inferred boolean types were ambiguous in GDScript; explicit `bool` declarations resolved that before the final tests. The recurring macOS certificate lookup warning appeared. No FPS or physics performance measurements were taken; the runtime solver was unchanged.

**Known issues and next steps:** This action deliberately replaces a rope's designed slack with its straight-line endpoint distance. If the designer wants slack, they can edit Length afterward. Connections whose endpoints coincide, or ropes whose endpoint distance exceeds 3,000 units, are skipped with a status message; reproduce by moving both endpoints to the same position (or more than 3,000 units apart for a rope), selecting one, and pressing the button. The exact on-screen layout and mouse usability have not been interactively playtested. Next: try the button on a complex saved design in the rendered editor and confirm its placement and feedback are comfortable at the user's normal window size. Earlier unresolved physics and GUI limitations remain as documented above.

**Files changed:** `scripts/level_editor.gd` adds the button, update action, and help text. `tests/editor_refresh_lengths_check.gd` adds targeted automated coverage. `README.md` documents its use. This report adds this dated entry without removing prior history.

**Summary:** The editor can refresh selected and attached connection design lengths, and the automated checks pass. Interactive GUI feel remains unverified.

## Correction — 2026-11-27: Refresh changes Length only

The preceding entry describes the initial implementation; its statement that refresh expands min/max and recaptures stationary direction is **superseded**. In response to the user's correction, the editor action now writes only each selected or attached rope/link's `length`. It never changes `min`, `max`, or `offset`. The stationary non-extendable link solver now reads its existing `length` field as the target magnitude and retains `offset` only for direction; existing links created with matching offset magnitude and length behave as before. A refreshed rope or actuator length outside its unchanged min/max is allowed as an editor change but flagged in the status line. Existing validation then prevents saving or playtesting until the user edits the limits or refreshes a valid endpoint arrangement. Coincident endpoints remain skipped.

**Status and tests:** Length-only behavior, untouched bounds and direction, warning, undo/redo, save/load of a valid arrangement, and playtest initialization: **Complete in automated checks**. Godot 4.7 headless `--path . --script res://tests/editor_refresh_lengths_check.gd` passed 21 assertions (exit 0). `three_mechanics_check.gd`, `unified_links_check.gd`, and `level_editor_check.gd` also exited 0 with all assertions passing. These are automated tests, not rendered mouse playtesting. The recurring macOS certificate warning appeared. No FPS or physics performance measurements were collected.

**Files changed and next step:** `scripts/level_editor.gd` now updates only Length and warns about out-of-range values. `scripts/world.gd` makes stationary links honor that Length without changing their direction. `tests/editor_refresh_lengths_check.gd` checks the corrected behavior. `README.md` explains the unchanged limits and validation consequence. Try the button interactively on a saved mechanism, then adjust min/max manually only where the new length needs it. Earlier unresolved issues remain as recorded above.

# Development session — 2026-11-29: Adjustable buoyancy, neutral lift, and reset

**Task summary and implementation:** Added per-object Adjustable Buoyancy to eligible movable objects. A level definition retains its existing `buoyancy` force as the 100% baseline and adds `adjustable_buoyancy`, `buoyancy_start`, `buoyancy_min`, `buoyancy_max`, and `buoyancy_speed`. New engines default to 1,000 force units at 100%, a 0–500% range, and 100 percentage points per second; the maximum can be edited up to 2,000%. The runtime stores each engine's independent percentage and effective buoyancy. Z decreases and X increases selected engines continuously using physics-step time; simultaneous Z/X cancels and release holds the setting. C once computes the vertical lift needed for each selected connected assembly, and V once restores each selected engine's level-start setting. C distributes a needed increase or decrease according to each engine's remaining capacity and clamps at configured bounds. It counts movable body gravity at each body's current gravity zone, gravity scale and mass, existing buoyancy of unselected objects, and the distributed mass of active rope interior particles. Current collision-network components group assemblies, so broken ropes, links, and pivots change the next C calculation. Fixed anchors and Connection Caps add no gravity weight. The calculation does not change position, velocity, mass, radius, inertia, or connection properties.

**Editor, visuals, and compatibility:** Added an Adjustable Buoyancy placement tool and checkbox on existing eligible objects, with Start %, Minimum %, Maximum %, and Speed %/s fields. Existing fixed-buoyancy objects remain unchanged. Fixed anchors, rotors, and Connection Caps cannot be configured as adjustable. The editor validates finite values, positive baseline, start within limits, maximum at most 2,000%, and positive speed at most 2,000 percentage points per second. An adjustable object has a small pale marker, changes from blue at 0% to green at 100%, and shows its current percentage when selected in gameplay. Sticky objects keep their pink fill and still show the marker. The existing custom-level format remains version 1; old files without these optional fields load as before. Save/load, duplicate, playtest reset, and return-to-edit preserve the configured start rather than runtime adjustments. The campaign data was not modified. On-screen help and README include Z/X, C, and V.

**Implementation status:** Adjustable force scaling, controls, multi-selection, limits, hold-on-release, one-shot C/V, per-assembly neutral calculation, editor properties, persistence, and playtest restoration: **Complete in automated tests**. Combined ropes, rigid links, active/passive actuators, pivot, payload compensation, module detachment, and ascent/descent behavior: **Complete in the specific automated cases below**. Rendered GUI appearance and physical keyboard operation: **Partial/untested**. Neutral buoyancy under arbitrary contact, external airflow, or changing gravity fields: **Partial by design**; C computes one instantaneous vertical balance, not a flight controller.

**Actual tests and measurements:** Godot 4.7 headless `--path . --script res://tests/adjustable_buoyancy_check.gd` passed 29 assertions (exit 0): 0/100/200% force and color, unchanged mass/radius/velocity, limits, single and connected neutral balance, split link and rope topology, two engines, unselected buoyancy, inadequate capacity, disconnected assemblies, different V starts, gravity zone, rope mass, anchor, cap, sticky attachment, high lift finiteness, and validation. A two-body rigid assembly set by C held center-of-mass y at 200.00 px after 120 physics steps (one simulated second) from y=200.00 px. `adjustable_buoyancy_playtest_check.gd` passed 25 assertions (exit 0): actual editor canvas placement, inspector edits, enable/disable, duplication, save/load, mapped Z/X actions, game selection path, held/released Z/X, C/V input handler, unchanged momentum, focused text input, playtest reset and unsimulated editor restoration. `adjustable_buoyancy_machinery_check.gd` passed 8 assertions (exit 0): rope cargo, rigid payload, active/passive actuators, physically rotating pivot, payload compensation, ascent/descent transition and retained settings after detachment. These are automated in-engine tests with simulated action presses and input events, not a physical keyboard or human playtest. One test initially failed because the test setup tried to break a non-breakable link; making that fixture breakable allowed the topology test to exercise the intended path. Another playtest assertion initially failed because enabling then disabling adjustable buoyancy left the target with ordinary fixed buoyancy; turning its ordinary buoyancy off in the fixture restored the intended unbuoyant cargo. The new Speed inspector field initially rounded 200 to 201 due to a five-unit SpinBox step; changing the step to one corrected it. Final targeted tests all exited 0.

**Regression results:** `campaign_replays.gd` completed 18/18 sampled unchanged-level replays. `level_editor_check.gd`, `level_editor_playtest_check.gd`, `object_colors_check.gd`, `object_type_selector_check.gd`, `forces_check.gd`, `force_interactions.gd`, `actuator_check.gd`, `pivot_check.gd`, and `manual_break_check.gd` each exited 0 with their checks passing. All used Godot 4.7 headless with separate local log files. The recurring macOS system certificate lookup warning appeared. No crash, FPS measurement, or CPU profile was collected. The 120-step high-lift test checked finite position and velocity but did not establish stability for every legal combination of extreme mass and buoyancy.

**Known issues and reproduction:** C balances only the *vertical* gravity and buoyancy terms at the moment it is pressed. In sideways gravity, C cannot cancel horizontal acceleration; enter a horizontal gravity zone and press C to observe this. C excludes fans and collision/contact support, so a fan-driven object, a sticky object attached to a wall, or an anchored machine may not float as a free assembly would. Reproduce with an engine attached to an anchor or adhesive, then press C; the environment still constrains it. Loose cargo touching but not connected by an active rope, link, sliding joint, or pivot is not counted; attach it physically and press C again to rebalance. Changing altitude or entering a new gravity zone after C can change the required lift; press C again to recalculate. Rope mass is counted from the solver's deployed interior-particle mass, but contact and fan forces on rope particles are excluded. At extreme settings, numerical behavior beyond the measured 120-step case remains unverified. A physical Z/X/C/V keyboard session and visual readability at normal zoom have not been interactively tested. Previously documented physics and editor issues remain open.

**Files changed:** `scripts/adjustable_buoyancy.gd` stores and adjusts runtime lift and computes neutral settings. `scripts/world.gd` exposes the same gravity-zone lookup used by integration. `scripts/levels.gd` transfers optional settings into runtime objects. `scripts/game.gd` maps Z/X, handles C/V, calls adjustment before each physics step, and draws the marker/percentage/help. `scripts/level_editor.gd` adds placement, controls, inspector fields and help. `scripts/editor_model.gd` validates the optional fields. `scripts/object_style.gd` and `scripts/editor_canvas.gd` render adjustable engines in gameplay and the editor. `tests/adjustable_buoyancy_check.gd`, `tests/adjustable_buoyancy_playtest_check.gd`, and `tests/adjustable_buoyancy_machinery_check.gd` contain the automated cases. `README.md` documents the workflow. No campaign file was changed.

**Recommended next steps and summary:** Playtest a cargo aircraft in the rendered editor with physical Z/X/C/V keys, especially with two engines, sticky contacts, changing gravity zones, and a module detached mid-flight. Check marker and percentage readability at the normal window size. Profile extreme lift settings and tune validation if they destabilize dense vehicles. The adjustable-buoyancy feature and C/V behavior pass the automated scenarios; interactive feel and broader stability remain unverified.

# Development session — 2026-11-29: Rocket engines and thrust vectoring

**Task summary and changes:** Added a movable Rocket Engine object with normal gravity and collision, a configurable maximum thrust (default 3,000 force units), throttle (default start 0%, range 0–100%, speed 100 percentage points/s), orientation reference and angle offset. Thrust is applied at the engine's own body through the existing integrator. Its direction follows the live vector from the reference body to the engine, including a Connection Cap reference; the reference creates no constraint. A missing, deleted or coincident reference disables thrust safely. The editor now offers placement, reference selection, relevant inspector fields, duplication with reference remapping, deletion cleanup, warnings, and save/load. Procedural engine, nozzle, directional arrow and throttle-scaled flame drawing are shared by editor and gameplay. Z/X adjust selected rocket throttles alongside selected adjustable-buoyancy objects; V resets their configured starting values. C now balances the selected connected assembly's instantaneous vertical gravity against buoyancy and existing rocket thrust, distributing the remaining vertical force across selected controls according to their available capacity. It handles angled/downward engines and ignores near-horizontal engines as vertical lift sources. Neither C nor a throttle change resets momentum or changes mass. No campaign level or existing control was removed.

**Implementation status:** Runtime thrust, orientation, limits, C/Z/X/V logic, editor creation and custom-level persistence: **Complete in automated cases**. Rigid chassis, actuator, sliding-joint, cap, motorized-pivot vectoring, detached engine, and twin-engine operation: **Complete in the specific automated cases below**. Rendered appearance, actual physical keyboard use, subjective handling, and performance on target hardware: **Partial/untested**. Fuel, damage and stabilization: **Not implemented**, as requested. C remains an instantaneous vertical balance, not altitude hold or an autopilot.

**Actual tests and measurements:** Godot 4.7 headless `--path . --script res://tests/rocket_physics_check.gd` passed 32 assertions (exit 0): zero/half/full throttle, mass and velocity preservation, up/down/left/right/diagonal force, rotating orientation, offset, invalid reference, cap reference, mixed neutral-force cases, and 240 finite high-thrust steps. `rocket_editor_playtest_check.gd` passed 24 assertions (exit 0) through the actual editor model and game input handler: simple rocketship, freely moving chassis with physically pivoted engine, twin engines, reference editing, duplication, deletion, save/load, reset and return to edit. With sustained equal thrust the twin-engine chassis moved from y=220 to y=102.6; unequal thrust physically rotated it. `rocket_magnet_machinery_check.gd` passed 6 assertions (exit 0), including rocket on actuator, rocket on sliding joint, and detached throttle/momentum. `rocket_magnet_validation_check.gd` passed 8 assertions. The first twin-engine test expected takeoff at 75% throttle, which was insufficient for that fixture's total weight; the test was corrected to sustained 100% and then passed. These are in-engine automated tests with simulated input, not human playtesting or physical key presses. No rocket-specific FPS or CPU measurement was taken. The recurring macOS certificate lookup error appears before tests without causing their assertions to fail.

**Known issues and reproduction:** A rocket without a valid orientation reference produces no force; delete its referenced object or place the reference exactly at its center to reproduce the editor warning and disabled thrust. C does not account for contact support, fan forces or horizontal gravity; press C on a structure supported by a wall or inside a sideways gravity zone to see that it is only a vertical free-body estimate. Near-horizontal rockets cannot supply useful vertical lift; rotate an engine nearly level and press C. Extreme loaded, crowded vehicles and rendered GUI readability remain untested. Earlier unresolved collision, pivot, sticky and editor limitations remain open where not specifically retested here.

**Files changed:** `scripts/rocket_engine.gd` computes orientation, force and throttle. `scripts/rocket_visual.gd` draws the engine. `scripts/world.gd` integrates thrust. `scripts/levels.gd` loads rocket settings. `scripts/adjustable_buoyancy.gd` shares C's vertical-force calculation with rockets. `scripts/game.gd` adds controls and gameplay drawing. `scripts/level_editor.gd`, `scripts/editor_canvas.gd`, `scripts/editor_model.gd`, and `scripts/object_style.gd` add editor tools, preview, validation and color. `tests/rocket_physics_check.gd`, `tests/rocket_editor_playtest_check.gd`, `tests/rocket_magnet_machinery_check.gd`, and `tests/rocket_magnet_validation_check.gd` cover the measured cases. `README.md` documents construction and controls. This report preserves the preceding entries.

**Recommended next steps and summary:** Build and fly a twin-engine, pivot-vectoring aircraft in the rendered editor using the physical keys; check nozzle orientation and flame legibility while rotating. Profile dense vehicles on the target computer. Rocket thrust and editor-to-playtest behavior pass the recorded automated cases; interactive usability remains unverified.

# Development session — 2026-11-29: Magnets and automatic motorized pivots

**Task summary and changes:** Added an opt-in Magnetic checkbox for eligible objects and a dedicated Magnet object. Default magnets have maximum force 2,500, range 180 px, start power 100%, 0–100% limits, 100 percentage points/s adjustment and attraction mode. A magnetic pair receives a bounded signed force of `maximum_force × power_fraction × (1 − distance/range)^2` inside its range, with equal/opposite impulses on free bodies; fixed targets absorb their reaction. Two magnets each contribute once to the same net pair force, so opposite modes can cancel; zero-power magnets still respond to active magnets. Magnet force is applied during existing world integration, with no position teleport or new constraint. The pair loop visits magnetic targets for each magnet, rejects out-of-range squared distances early, and skips ordinary bodies. Z/X adjust selected magnet power, B toggles their mode, and V restores start power and mode. Editor placement, magnetic modifier, force/range/power fields, duplicate, validation, save/load and playtest are implemented. Procedural symbols show mode and power, and selected magnets show range; compatible cargo retains its own type color and gains a marker.

**Automatic pivot behavior:** The existing pivot gained an Automatic checkbox, signed starting speed (default +1 rad/s, or about +57.3°/s), clockwise and counterclockwise speed limits (default ±3 rad/s), acceleration (default 1 rad/s²), and its existing maximum torque. Positive speed follows the game's positive-angle direction. Automatic and Passive are mutually exclusive. Existing angular limits are retained for Normal mode and inactive in Automatic mode. Q/E change selected automatic pivots' signed speed; the motor continues at that speed on release and can brake toward zero or reverse. The solver drives the next incremental target from the **last measured final physical angle**, then records the actual angle and measured angular speed after the complete physics step. This prevents a stalled motor from storing large angle error. Its existing torque clamp and mass-weighted corrections permit free supporting assemblies to counter-rotate. L breaks a Breakable automatic pivot without a separate breakage path. Existing normal/passive pivots and fixed rotors remain in place. The editor and game display automatic mode, direction and selected target/measured speed.

**Implementation status:** Magnetic force, controls, multi-selection, editor settings/persistence and runtime reset: **Complete in automated cases**. Automatic rotation, torque-limited stall, reversal, movable chassis counter-rotation, breakage, editor configuration and restart: **Complete in automated cases**. Magnetic crane/launcher, mobile rotary motor, automatic sweeper and rotating rocket: **Complete only for the representative automated mechanisms described below**. Rendered appearance, physical keyboard operation, human handling and broad contraption reliability: **Partial/untested**. Spatial indexing for magnets: **Not implemented**; the measured pair loop is used instead. No campaign level changed.

**Actual physics tests:** `magnet_physics_check.gd` passed 20 assertions (exit 0): attraction, repulsion, power scaling, zero power, non-magnetic cargo, range, overlap, bounded near-contact force, reciprocal reaction, fixed targets, magnet-pair cancellation, multi-selection, B/V, both network relationships and crane finiteness. At 60 px with default 2,500-force/180-px settings it measured 1,111.11 force. A default fixed magnet lifted three separate 1 kg magnetic cargo objects against gravity over 0.5 simulated seconds. `automatic_pivot_check.gd` passed 17 assertions (exit 0): 10.00 rad actual relative turn over 10 s at +1 rad/s, measured final 1.00 rad/s, negative turn, zero-speed braking, Q/E speed limits and reversal, moving free assembly, multiple selected pivots, obstruction stall, resumed rotation, and L break. At maximum torque 50 the loaded test motor measured 0.0345 rad/s and a capped per-step angular impulse of 0.003472; raising torque let it reach the target. In a free setup, its two arms rotated −1.10 and +0.40 rad, demonstrating reaction rather than an artificial fixed support. The closed-triangle test stalled without accumulating angle error and resumed after its blocking connection was removed without an explosive correction in that scenario.

**Editor and combined tests:** `magnet_auto_playtest_check.gd` passed 24 assertions (exit 0) using editor-created magnetic crane, launcher, movable magnetic sweeper and rotating rocket assembly in actual game playtest code with simulated input events. It checked cargo lift, movement, release/repulsion, speed control, momentum through L break, reset, save/load, and changing rocket force direction from the rotating assembly's measured geometry. `rocket_magnet_machinery_check.gd` passed 6 combined cases; `rocket_magnet_validation_check.gd` passed 8. The final relevant regression suite ran 17 Godot 4.7 headless scripts, each with exit 0 and zero reported test failures: `campaign_replays.gd` (18/18 sampled unchanged campaign replays), `level_editor_check.gd`, `level_editor_playtest_check.gd`, `object_type_selector_check.gd`, both adjustable-buoyancy checks, both rocket checks, both magnet/automatic checks, both pivot checks, `actuator_check.gd`, `manual_break_check.gd`, and the two combined machinery/validation checks. These exercise game input handlers via simulated events, not physical keyboard presses. No rendered-window visual inspection was done. The recurring macOS certificate lookup error appeared in logs; no assertion failure, NaN or crash was found in the final suite.

**Performance:** `magnet_performance_check.gd` measured 240 magnetic-force passes: 1 magnet + 50 magnetic cargo, 23.47 ms total (0.098 ms/pass); 20 magnets + 50 cargo, 612.26 ms (2.551 ms/pass); the same plus 100 ordinary bodies, 611.58 ms (2.548 ms/pass). In 120 full physics steps with 10 magnets, 30 magnetic cargo and 20 ordinary bodies, total time was 911.20 ms (7.593 ms/step), versus 766.24 ms (6.385 ms/step) from the same starting bodies with magnetism disabled. The trajectories diverge after the first step, so this is an approximate overhead comparison. All benchmark velocities remained finite. This was a headless CPU measurement, not a rendered FPS reading or proof of 60 FPS on the target desktop. The dense 20-magnet force loop is a scaling concern.

**Failures encountered and corrections:** The first automatic-motor implementation advanced from a predicted integrated angle before the constraint pass, producing about 375 rad over 10 s at a commanded 1 rad/s. The implementation now advances from the last **final measured** angle; the corrected test measured 10.00 rad over 10 s. An initial test script omitted `_initialize` and was fixed. An editor test initially treated the No Reference entry as an object index and was corrected to the intended `-1` mapping. A magnet playtest assertion initially failed on a floating-point near-zero value and was corrected with a tolerance. Final tests above passed; these earlier failures do not establish behavior outside their corrected scenarios.

**Known issues and reproduction:** At high magnet counts, pair evaluations scale with magnet count times magnetic targets; duplicate the benchmark's 20-magnet/50-cargo fixture to reproduce the 2.551 ms force-only pass. Only the benchmarked sizes were measured, so larger dense scenes may need a spatial query. Automatic motors can stall against closed rigid geometry when their torque is insufficient; reproduce with the closed triangle in `automatic_pivot_check.gd`, which is expected load behavior. They do not guarantee a chosen speed under all loads. The selected range ring, power markers and pivot direction labels have not been judged in a rendered window. Physical Q/E/Z/X/B/V/L keyboard focus and human interaction remain untested despite simulated game-path coverage. Previously documented unresolved issues remain unless explicitly retested here.

**Files changed:** `scripts/magnet.gd` implements force, power and mode; `scripts/magnet_visual.gd` draws magnet and cargo indicators. `scripts/world.gd` integrates magnet pairs and automatic pivot updates. `scripts/levels.gd` loads the optional settings. `scripts/game.gd` handles controls and indicators. `scripts/level_editor.gd`, `scripts/editor_canvas.gd`, `scripts/editor_model.gd`, and `scripts/object_style.gd` add editor placement, inspector, preview, validation and appearance. `tests/magnet_physics_check.gd`, `tests/automatic_pivot_check.gd`, `tests/magnet_auto_playtest_check.gd`, and `tests/magnet_performance_check.gd` measure the new features; `tests/rocket_magnet_machinery_check.gd` and `tests/rocket_magnet_validation_check.gd` cover integration. `tests/object_type_selector_check.gd` updates the expected object-type choices. `README.md` documents controls, defaults and interaction rules. This entry is appended without removing earlier report history.

**Recommended next steps and summary:** Interactively build and operate the crane, free rotary sweeper and rotating rocket in a rendered Godot window. Confirm actual keyboard focus, indicator readability and subjective control feel. Profile larger dense magnetic scenes; add spatial indexing if the pair loop becomes a bottleneck. Magnets and automatic pivots pass the stated automated cases, including real-world solver movement rather than visual-target-only checks, while visual usability, target-hardware FPS and complex construction reliability remain unverified.

# Development session — 2026-11-29: Rocket orientation, automatic mounts and F/G steering

**Task summary and changes:** Rocket engines now work without a reference: a standalone engine starts pointing up and applies thrust through the existing body integrator. Its saved Starting world angle controls that initial direction. Creating an ordinary, breakable, stationary or extendable rigid link to a new engine assigns the first such link as its mount and converts the angle to a relative offset without changing the visible direction. Later links do not replace the chosen mount. Flexible ropes never mount an engine. The editor offers a Mount picker to override or clear that choice, a starting-angle and rotation-speed field, and a draggable arrow tip. Explicitly clearing a mount suppresses automatic reassignment by a later link. Older custom engines using an object/Connection Cap orientation reference retain that behavior until the player changes it. The existing reference remains available as a legacy option. A mount's direction uses the current vector from its other endpoint to the engine; the configured relative offset and F/G adjustment are added to it. F rotates selected engines counterclockwise and G clockwise at a configurable default 90°/s. Simultaneous F/G cancels, releasing them holds the angle, and multi-selection works. F/G rotates thrust and nozzle orientation without directly moving connected bodies. Physical pivots can rotate the mount at the same time. On a broken or coincident mount, the last valid world direction is retained; the engine keeps its throttle and can still be steered with F/G. It does not switch automatically to another link. The same resolved direction is used by actual force, the exhaust drawing and the one-shot C vertical-balance calculation. V continues to reset throttle only. Restart and return from playtest restore the saved angle and throttle.

**Implementation status:** Standalone thrust, automatic first-link mounting, manual override/clear, independent F/G rotation, combined mount/pivot direction, broken-link fallback, C/V integration, custom-level persistence and editor handle: **Complete in the automated scenarios below**. Exhaust orientation uses the shared thrust vector in code, but rendered visual appearance: **Partial/untested**. Physical keyboard/trackpad interaction and subjective editor usability: **Partial/untested**. No campaign file, rope behavior, pivot solver or throttle-force formula was changed. The earlier rocket report's statements that a missing or coincident reference disables thrust are **superseded** by this entry; such an engine now retains a valid direction and continues thrusting.

**Actual tests:** Godot 4.7 headless `--path . --script res://tests/rocket_orientation_check.gd` passed **40 assertions**, exit 0. These covered standalone upward velocity, actual horizontal acceleration after G, F reversal, multiple turns, first-link assignment and second-link retention, loader mounting of an older unreferenced linked engine, rope-only standalone behavior, a simulated canvas handle drag, manual override and clear without visual-angle change, Mount picker state, mounted and cleared save/load, mount deletion/remapping, F/G InputMap registration, held F/G through the editor-to-game playtest handler, simultaneous cancellation, V and restart, return-to-edit restoration, duplicated engine/support mount remapping, breakage with unchanged velocity and continued thrust, no switch to a second link, steering after detachment, measured mounted-link rotation, coincident endpoint fallback and recovery, C after rotation, and physical pivot movement combined with F. `rocket_physics_check.gd` passed 32 assertions; its three prior “missing reference disables thrust” expectations were changed to the new required retained-thrust behavior, and its exact floating-vector comparison was changed to a tolerance. `rocket_editor_playtest_check.gd` passed 24 assertions, including legacy manual references; `rocket_magnet_validation_check.gd` passed 8, with coincident legacy references now accepted because fallback is safe. The wider 12-script suite also passed `rocket_magnet_machinery_check.gd`, `magnet_auto_playtest_check.gd`, both adjustable-buoyancy checks, both level-editor checks, `pivot_check.gd`, and `campaign_replays.gd` (18/18 sampled unchanged-level replays). All reported exit 0 and zero test failures. An early run found a missing editor preload, which was added; a new test initially compared JSON strings with different integer/float formatting and was corrected to compare normalized data. A multi-selection test initially expected a 45° standalone turn to reach 90°; the expectation was corrected. These failures did not persist in the final runs.

**Physics and performance:** At full default thrust (3,000 force units) on a 1 kg standalone engine in zero gravity, one 1/120-second step increased speed upward by about 25 px/s; the focused test checked actual acceleration. The mounted/pivot test measured changed body positions and thrust direction rather than a visual target alone. The detached engine retained its pre-break velocity and gained velocity again on the following real physics step. Finite-value and high-thrust checks from the existing rocket suite passed. No rendered FPS, target-hardware CPU profile or long-duration dense-mechanism performance measurement was collected. The recurring macOS certificate lookup error appeared at process start; tests continued and exited 0. No new runtime crash was observed in these tests.

**Known issues and reproduction:** Actual physical F/G key delivery, editor mouse/trackpad feel and nozzle readability in a rendered window remain untested; the tests inject events into the game/editor path. An engine whose selected mount endpoints coincide keeps its last direction until they separate; place an extendable link into a zero-length overlap to observe this intentional fallback. If an externally authored level names a nonexistent mounting-link index, validation rejects it; valid editor levels do not silently repair such files. The editor's legacy orientation reference follows the old referenced body's position even if no rigid connection exists, preserving old designs. The selected arrow handle has only automated drag coverage and may need usability tuning at extreme zoom. Previously documented collision, sticky, magnet-scaling and other unresolved limitations remain open.

**Files changed:** `scripts/rocket_engine.gd` defines world, mount and legacy orientation resolution, mount switching, steering and fallback. `scripts/world.gd` supplies links to thrust and caches direction on break. `scripts/levels.gd` auto-mounts older unreferenced linked engines when appropriate and initializes resolved directions after links load. `scripts/adjustable_buoyancy.gd` passes current links to C. `scripts/game.gd` registers F/G, adjusts selected engine angles and draws the resolved direction. `scripts/level_editor.gd` adds automatic mounting, properties, override/clear, duplication/deletion remapping and help. `scripts/editor_canvas.gd` adds the draggable aim handle and direction preview. `scripts/editor_model.gd` validates optional orientation fields and remaps mounts when bodies are removed. `tests/rocket_orientation_check.gd` is the new end-to-end and physics test; `tests/rocket_physics_check.gd` and `tests/rocket_magnet_validation_check.gd` update expectations to the new behavior. `README.md` documents the workflow and controls. No campaign level was edited.

**Next steps and summary:** Interactively create a standalone engine, mount it on an extendable arm, steer with physical F/G while a pivot turns, then break its mount and check whether the on-screen direction and control feel match the measured physics. Check the editor handle at normal and extreme zoom. The orientation change is implemented and passes the recorded automated cases; rendered usability and physical-key handling still need direct playtesting.

# Development session — 2026-12-02: Invert Motorized Pivot rotation direction

**Task summary and change:** Added **Invert rotation direction** to the Motorized Pivot inspector. It is off by default and stored as the optional `invert_rotation` boolean in level data. For a normal powered pivot, the option reverses the physical Q/E angle change. For an Automatic pivot, it reverses the physical angular output from its configured starting speed and later Q/E speed changes. The saved signed speed, speed limits, torque, pivot geometry and passive behavior remain unchanged. The game's Automatic indicator and selected speed text now show the resulting physical output direction. The checkbox supports editor undo/redo, save/load, restart and playtest. Existing levels without the field retain their prior direction. No campaign level or unrelated solver behavior changed.

**Implementation status:** Editor toggle, persistence, loader, normal motor inversion, Automatic motor inversion and visual direction text: **Complete in the automated cases below**. Rendered checkbox readability and physical keyboard use: **Partial/untested**. Passive pivots continue to ignore motor input; the inversion setting is stored but has no physical effect while Passive is enabled.

**Tests actually run:** Godot 4.7 headless `--path . --script res://tests/pivot_invert_check.gd` passed 15 assertions, exit 0. It exercised the actual editor checkbox, default-off state, undo/redo, save/load, loader transfer, normal-pivot E and Q through editor playtest, physical reference-object angle changes, Automatic starting rotation and E speed change through playtest, malformed inversion rejection, and backward compatibility for older pivot data. The first version of the Automatic E test failed because its mechanism had nearly stopped after an earlier 120-step run; resetting the playtest before the separate E check produced a measured reversed turn and a passing test. The cause of that later slowdown was not investigated in this focused change. The final regression suite also ran `pivot_check.gd`, `pivot_gameplay_check.gd`, `automatic_pivot_check.gd`, `magnet_auto_playtest_check.gd`, `level_editor_check.gd`, `level_editor_playtest_check.gd` and `campaign_replays.gd`; all eight scripts exited 0 with no reported test failures, and campaign replays completed 18/18 sampled unchanged levels. The recurring macOS certificate lookup error appeared at process startup. These are headless in-engine tests with simulated input, not physical keyboard or rendered GUI playtesting.

**Physics and performance:** The focused test measured the real pivot angle after full physics steps, rather than only inspecting the stored command or indicator. No FPS, CPU profile or target-hardware performance measurement was taken. The change adds one sign multiplication to the pivot command path and Automatic solver target.

**Known issues and next steps:** A sufficiently constrained or loaded motor can still slow or stall under the existing torque-limited solver. Reproduce the focused test's intermediate slowdown by letting its inverted Automatic fixture run for 120 steps, then holding E for another 60 steps; in that initial sequence, final measured speed was near zero despite the command increasing from 1.0 to 1.5 rad/s. The focused regression resets before testing E, so it verifies inversion but does not diagnose this later slowdown. Test that sequence in a rendered game and compare it with an uninverted fixture before changing solver behavior. Physical Q/E use and checkbox readability should also be playtested. Previously documented unresolved project issues remain open.

**Files changed:** `scripts/level_editor.gd` adds the checkbox, default and help text. `scripts/editor_model.gd` validates the optional boolean. `scripts/levels.gd` passes it to runtime pivots. `scripts/world.gd` reverses powered motor output. `scripts/game.gd` displays the effective Automatic direction. `tests/pivot_invert_check.gd` adds the editor-to-playtest regression. `README.md` documents the toggle. This report entry preserves prior history.

**Summary:** Inversion works for normal and Automatic Motorized Pivots in the recorded automated cases. Existing pivots retain their original behavior; rendered usability and the separate later slowdown need interactive follow-up.
