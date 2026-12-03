# Tangle

A minimalist Godot 4 physics puzzle prototype. Light objects are purple, buoyant objects green, heavy objects red, and sticky objects pink; the gold outline identifies the target even when its fill has another color. Open `project.godot` in Godot 4 and run the project. Choose a level from the menu. The renderer is Compatibility; no external assets or network connection are required.

Click a movable circle to select it; Shift-click toggles additional circles. Click empty space or press Escape to clear the selection. Hold W / Up to reel in all strings attached to selected circles, S / Down to let them out, and A / Left or D / Right to apply horizontal force. Press L to break all intact breakable strings and breakable rigid links directly attached to the selected circles. Breakable strings never snap automatically from tension; saved break-force and break-delay fields are accepted for compatibility but have no effect. A string attached to two selected circles is controlled once. R or the Restart button resets the level; Space pauses; Escape deselects; M or Levels returns to the menu. After completion, N starts the next available level. Move the gold-ringed target into the outlined goal for 0.2 seconds. Progress is stored locally at `user://tangle_progress.json`.

Forty level layouts are included: the original twenty, eight earlier staged puzzles, and twelve experimental Motion Puzzles. The new chapter contains four Elegant, five Combination, and three Advanced levels. All twelve have automated completion and restart replays, but none has been interactively playtested. Some reuse earlier arrangements, and several mechanics or shortcuts still need a design review. The eight earlier staged puzzles plus eight Combination or Advanced Motion Puzzles provide staged content, though the causal importance of every named mechanic has not been verified. New mechanics and important physics limitations are documented in [TANGLE_DEVELOPMENT_REPORT.md](TANGLE_DEVELOPMENT_REPORT.md).

## Project structure

- `levels/levels.json`: level data, including bodies, ropes, rigid links, walls, goal, hints, fans, zones and rails.
- `scripts/levels.gd`: level loading and world construction.
- `scripts/world.gd`: the original position-based particle solver, extended with forces, rails and links. Coordinates are pixels with 100 pixels per metre.
- `scripts/game.gd`: gameplay controls, completion and drawing; `scripts/menu.gd`: menu and level selection.
- `scripts/progress.gd`: local progress and achievement definitions.
- `tests/`: interactive physics scenes and headless checks. Run, for example, `godot --headless --path . --script res://tests/levels_check.gd`.

The simulation is experimental: collisions are discrete, the reeling force and tension are approximations, and network splitting does not handle every overlap safely. See the development report before relying on the physics for more complex designs.

## Interactive mechanisms

Level data may define `mechanisms` with named plates, switches, timers, doors, gates and signal bindings. Plates turn green when their mass threshold is met. Amber switches react to object contact, either once or as a toggle. A plate or switch can drive a sliding door directly or through a timer; bindings can enable a fan or rotor. Cyan one-way gates show the permitted direction. Doors stop before increasing penetration into nearby objects or sampled rope positions. These mechanisms are experimental: timing and contacts use fixed-step discrete checks, and one-way rope behavior and moving-door edge cases are not comprehensively verified.

The staged levels appear after the original twenty. In **The Lock**, push the red weight onto the plate, then select the target and hold S + D to travel through the timed door. In **The Updraft Switch**, push the red weight into the switch, then select the target and use S + D as the activated fan lifts it through the shutter. In **Double Key**, hit the right switch, reverse to hit the left switch, then guide the target through the released door. In **The Relay**, use the red weight to activate the plate, then guide the target through the first door and into the switch that opens the second.

Door motion checks the swept rectangle against circles and complete rope segments, conservatively stopping for possible obstruction. Axis-aligned gates additionally check fast circle crossings. Contacts involving moving bodies and ropes remain partly discrete; these checks are not a guarantee against tunneling or crushing.

In **Two Weights**, push the left weight onto its plate, then push the right weight in the opposite direction onto its plate; use the target and rope to cross the opened door.

In **Rising Signal**, send red left to the safety switch, then right to the plate; wait for the target to trigger the exit and guide it right. In **Westbound**, push red left into the switch, then guide the target left through the one-way gate. In **Lower the Latch**, reel out the red weight onto the plate, then guide the target through the door.

## Fun Lab and Snappy physics

Choose **Fun Lab** from the main menu. Use the on-screen buttons or [ and ] to choose Pendulum, Smooth Lift, Multi-Object Network, Rope Collision, or Elastic Launch. All experiments use the **Snappy** physics preset. Pulse retains its own configured contraction/release rates. R restarts and Space pauses.

Snappy uses 200 px/s, 8,750 approximate reel force, 700 player force, and 0.9995 damping. Snappy also limits reeling when ordinary rope material stretches far beyond its target, because the iterative force estimate can lag rapid commands. It is an experimental safeguard, not a strict physical winch. Collision restitution is unchanged. See the latest development-report entry for measured behavior and limitations.

## Motion Puzzles

All campaign levels use Snappy. Each level includes an in-game hint. The intended routes are:

1. **The High Arc:** Push gold right, then reel it over the wall.
2. **Elastic Return:** Pull gold left and release it into a return arc.
3. **Domino Swing:** Swing the heavy circle into the slider to activate the shutter; guide gold through.
4. **The Catch:** Let gold land on the separate rope, then reel the blue carrier to lift it.
5. **Rebound:** Push gold into the wall and reel as the rope swings it back.
6. **The Split:** Reel gold until its tether breaks; use red to open the shutter, then push gold through.
7. **Counterbalance:** Reel the heavy carrier to lift its passenger, then push gold across.
8. **The Detour:** Move red left to one switch, reverse to the other, then guide gold through the door.
9. **Clockwork:** Start the timer with red, then pass the gate and moving wall with gold.
10. **The Elevator:** Move red left to the safety switch and right onto the plate; the fan, rotor and shutter lift gold.
11. **The Transfer:** Catch gold on the first rope, reel the carrier, and guide gold to the second rope and goal.
12. **The Knot:** Extend each pink sticky weight onto a plate, then guide gold through the relay and two doors.

All have automated completion and restart replays. These are not human playtests. Elastic Return has a confirmed hold-right shortcut; Domino Swing's slider can be pushed directly. Several levels reuse earlier layouts, and the Transfer and Knot have relatively high headless physics costs. See the development report for all limitations and ratings.

## Experimental Gameplay Lab

Choose **Experimental Gameplay Lab** from the main menu. Use the on-screen arrows or [ and ] to switch between **Pulse**, **Squeeze**, and **Interlock**; R restarts the current experiment and the Menu button returns to the title screen. These experiments do not unlock campaign levels or save completion.

- **Pulse:** select gold, hold W to contract, then release W to restore the deployed rest length automatically. A/D still pushes the object. The in/out rates are configurable in `levels/experiments.json`.
- **Squeeze:** select gold and reel to compact its network; Shift-select the blue circles and push the group through the opening. Pushing right without reeling can also complete the current setup, so this is not yet a proven shape-control puzzle.
- **Interlock:** select blue and use S + D to move the obstructing rope network aside; select gold and use S + D to reach the goal. The rope contacts are experimental and still have the collision limitations described in the development report.

## Level layout audit

The [baseline level audit](reports/LEVEL_AUDIT.md) records each original layout and its target-only W test. First Tug and Two Strings were redesigned under their existing progression IDs; their staged solutions and 15-second shortcut results are recorded in the latest development report. Other weak levels remain for a future design pass.

## Physics Prototypes

Choose **Physics Prototypes** from the main menu. Use the arrows or [ / ] to switch experiments, R to restart and Menu to return. These three prototypes have local completion and do not modify campaign progression.

- **Traveling Ramp:** let gold land on the separate rope, select blue, and hold W to tilt the rope and carry gold back.
- **Borrowed Pulley:** select red and hold A to pull the pre-routed rope over the pillar and lift gold. Both ends follow visible rails. This prototype opts into an additional segment-interior wall-contact correction; the campaign retains the original collision path.
- **Rope Deflector:** select gold, give a short D push, then release and let it contact, slide along and leave the separate rope.

Each intended route has a passing automated physics test and goal replay. These are prototypes, not playtested puzzles: direct target controls can bypass the intended interaction in the first two, and the deflector's rope endpoints are fixed. Existing discrete-contact and stability limits still apply; see the latest development report.

**Stowaway** and **Indirect Slingshot** remain design concepts for later revision; they were not implemented.

## Level Editor

Choose **Level Editor** from the main menu. A new editor session starts with a blank design. Select a tool in the dropdown and click the canvas to place circles, an anchor, target, goal, slider or rotor. To create a rope, elastic rope, breakable rope, rigid link or breakable rigid link, select the connection tool and click its two endpoints. Drag to draw walls, adhesive surfaces, moving walls, fans, gravity zones, plates, switches, doors and gates. Select an item to edit its available properties on the right; drag selected items to move them, or drag a selected rectangle's lower-right handle to resize it. Shift-click toggles multiselection. The Connect tool links a plate or switch to a door, fan or rotor; links are dashed in the editor.

After moving endpoints, select an object, rope, or link and press **refresh current selected and connected link and rope lengths**. This changes only the Length of each selected connection and each connection attached to selected objects, setting it to the current endpoint distance. Minimum, maximum, and stationary direction stay unchanged. If a refreshed length falls outside its existing limits, the editor warns you; adjust those limits manually before saving or playtesting. The edit can be undone. Connections with coincident endpoints are skipped.

The grid and snapping are optional. Mouse wheel zooms around the pointer; middle-drag or Space-drag pans. Trackpad pinch zoom is supported where Godot supplies magnify gestures. Delete removes the selection and connected ropes; Cmd/Ctrl+Z undoes, Cmd/Ctrl+Shift+Z redoes and Cmd/Ctrl+D duplicates. Escape cancels the current connection and selects the Select tool. The **?** button shows a compact control guide.

Place one target and a goal, then choose **Playtest**. This runs the existing Tangle simulation and controls, with Reset and **Return to Edit**. Returning restores the unsimulated design, including unsaved edits and unbroken ropes. Playtesting does not advance campaign progress or achievements. All editor playtests use Snappy; explicitly configured per-rope settings still apply.

Sticky objects catch designated adhesive surfaces within a small contact gap and settle at the surface rather than bouncing off it. New sticky objects use a Stick force of 50,000; older custom objects saved with the former default of 2,000 are upgraded when loaded in the editor, while deliberately different values remain unchanged. Normal A/D movement of the sticky object or a linked object does not release an ordinary attachment. Select one or several attached sticky objects and press **P** to unstick them; they can stick again after a brief cooldown. A sufficiently strong constraint pull can still exceed the configured Stick force and detach them. P works in campaign play and editor playtesting and does not change the saved level design.

**Save** writes a custom level under `user://custom_levels`; **Save As** creates a separate file. **Load** opens a custom level, while **Files** provides rename, duplicate and confirmed delete. **Campaign copy** opens a campaign level or a supported experiment such as Squeeze as an editable copy; saving it never changes the source. Pulse's special release behavior is not supported by the editor and it is omitted from this picker.

New elastic ropes use a visibly stretchier default. To update an existing elastic rope, select it and choose **Use stretchy default**; increasing compliance makes it stretchier. Existing saved compliance values are preserved.

The editor is experimental. Per-rope density and thickness remain solver-wide and cannot be edited; configurable outer boundaries and alignment guides are not yet available. Some imported level-specific scripted behavior is not represented by the general data loader. Only plate/switch outputs to doors, fans and rotors can be authored through the Connect tool; existing timer/logic data can be imported but is not visually editable. Collision and solver limitations described elsewhere still apply. The editor has automated headless coverage but has not yet received interactive GUI playtesting.

### Ramps and death pits

In the Level Editor, choose **Ramp** and drag from one endpoint to the other. The sloping line and the triangular area beneath it form one finite solid wedge; drag either white endpoint handle to change its slope, or drag the triangle to move it. Undo, redo, delete, save and load work as with other editor items. A ramp needs distinct horizontal and vertical endpoints; turn snapping off for very shallow or steep shapes. Circles slide along ramps using the existing translational physics—there is no separate rotation or static-friction model.

Choose **Death Pit** and drag out a red rectangular hazard. Only the gold-ringed target triggers failure; press R or Reset to restart. A pit is not a solid surface. To create a gap in the built-in floor, draw the pit so its rectangle crosses the floor line at y=420; the editor preview and playtest both remove the corresponding section of floor. Pits elsewhere do not cut terrain. Ramps, pits and their floor gaps are rebuilt from the saved design when restarting.

Fast circle/ramp and circle/pit crossings have targeted swept tests. Rope/ramp contacts check complete segments for current penetration and use sampled sweeps between steps, so extreme velocities and fast-moving segment interiors still require care. The new tools and failure overlay have automated headless coverage but have not been interactively GUI-tested.

Fan regions use a mechanical rotor symbol with an arrow showing airflow direction. The translucent rectangle remains the force region; neither the symbol nor the region is solid. Blades spin faster for stronger configured forces and stop when a signal disables the fan. In the editor, signal-connected fans preview their initial untriggered state.

### Extendable rigid links

In the level editor, choose **Extendable Rigid Link** and click two endpoints. Select either movable endpoint during play and hold W to retract or S to extend; all directly attached actuators and reelable ropes respond. The inspector sets the initial length, limits, speed, and maximum force. An actuator can lag behind its target under load; L does not break it. Save or playtest requires positive values and an initial length within the limits.

In the level editor, choose **Light** to place a purple object with radius 12 and mass 0.5 (the ordinary object defaults to radius 16 and mass 1). Its mass and radius remain editable.

### Additional joint tools

- **Breakable Extendable Link:** click two objects; W/S adjusts it and L breaks it when either movable endpoint is selected. Its inspector also has a breakable toggle.
- **Stationary Rigid Link:** click two objects to capture their current world-space offset. The link can translate as a unit but resists changes in angle and separation.
- **Sliding Joint:** first click an existing rigid link, then click a different object to attach it to that guide. The cyan marker above the object selects the joint; its inspector can change the guide or slider. A guide that breaks or is deleted detaches its sliders.

These constraints have bounded iterative corrections, so strong loads and conflicting geometry can cause temporary separation or jitter. Slider bodies still collide with guide endpoint objects; they may stop short of the exact endpoint.

### Motorized pivots

In the level editor, choose **Motorized Pivot**, then click the center object, a reference object on the first arm, and a reference object on the second arm. Add ordinary rigid links from the center to both reference objects to keep each arm's length fixed. Select any of those three objects, including a fixed center anchor, during play and hold **Q** to turn counterclockwise or **E** to turn clockwise. Turn on **Invert rotation direction** in the pivot inspector to reverse those physical directions. Releasing the key holds the commanded relative angle. The whole assembly can move; a pivot does not anchor it to the canvas. Existing custom pivots created with the former 20,000 default torque are upgraded on load to the new 1,000,000 default; deliberately chosen nondefault torque settings are preserved.

The pivot inspector sets the starting angle, rotation speed, torque, and optional minimum and maximum angles in degrees. **Passive** removes the motor but keeps enabled angle stops. **Breakable** lets L disconnect the angular constraint without deleting its other links. A small marker above the center selects the pivot in Edit mode; the orange arc shows its permitted angle range. Connection Caps can be used as arm references. If ordinary arm objects overlap during a full turn, their existing object collision can stop the mechanism; use different arm lengths or caps where full rotation is needed. Motor torque and solver iterations are finite, so heavy or conflicting assemblies can lag or stall.

For a rotating chassis and attachment, choose the **first reference on the chassis** and the **second reference on the attachment**. Choosing both references on the same rigid assembly asks the pivot to change an angle that its own links keep fixed. The editor marks this configuration red and explains it in the pivot properties. Keep the center linked to each assembly with joints that allow the intended rotation. A high rotation speed can outrun a loaded mechanism even when the reference pairing is correct; lower speed or adjust torque based on playtest behavior.

### Unified link modifiers and connection caps

Select a rigid link in the editor to toggle Breakable, Extendable, Stationary, Collide with objects, and Passive independently. Passive requires Extendable and makes the link telescope freely between its travel limits; W/S no longer drives it. Use the separate Sliding Joint tool to click that guide and then an object or cap. Shift-click several links to apply a modifier to all of them. Older link types are read as equivalent modifiers when loaded.

The **Connection Cap** tool places a small purple attachment point. It can connect to ropes and links and serve as a sliding attachment. It has no gravity, collision, or player push; an unattached cap stays where placed. Its constraint participation uses the existing position solver, so dense or conflicting structures still need playtesting.

Rigid links also have a **Collide with objects** modifier. When enabled, the link's span supports and redirects ordinary objects with a narrow collision shape; ordinary links remain noncolliding. The link's own endpoints and objects explicitly attached as sliders to that guide are exempt. Connection Caps remain collision-free. Sliding Joint is a separate placement tool and is no longer a modifier checkbox. Older saved sliding joints continue to load.

In the editor, select an existing object to change its **Object Type** between Object, Light, Heavy, Anchor, Connection Cap, Slider and Rotor. The Buoyancy, Sticky and Target checkboxes can be combined with movable objects. Shift-select several objects to change their base type or buoyancy/sticky state together. Type changes keep existing ropes and links and support undo/redo. A target must be a single movable object; caps and fixed anchors cannot become targets.

**Adjustable Buoyancy:** Choose the Adjustable Buoyancy placement tool, or enable its checkbox on an existing movable object. In the object inspector, set the ordinary Buoyancy force that represents 100%, then set Start %, Minimum %, Maximum %, and Speed %/s. The default is 100% start, 0–500% travel, and 100 percentage points per second; Maximum can be raised to 2,000%. Select one or several engines during gameplay or editor playtest and hold **Z** to reduce lift or **X** to increase it. Release to hold the current setting; Z and X together cancel. The small pale dot marks an adjustable engine, its fill changes from blue at 0% to green at 100%, and selected engines show their current percentage. Other properties and connected ropes or links do not change.

Press **C** once to set selected adjustable engines toward neutral vertical buoyancy for each connected assembly. It uses the current gravity zones, body gravity scales, object masses, existing buoyant forces and distributed rope mass. If the selected engines cannot provide the required lift within their limits, C uses the nearest available setting. Press **V** once to restore each selected engine's saved starting percentage. C and V preserve position and momentum. Neutral lift is a one-time setting, not an altitude controller: horizontal gravity, fans, collisions, anchors, sticky attachments, and loose cargo can still move or support the assembly. Loose cargo is counted only when physically connected; ropes and links that have broken no longer join assemblies. Fixed anchors and Connection Caps add no gravitational weight. Restarting or resetting playtest restores the configured starting percentage.

**Rocket Engine:** Place one from the editor's tool list or choose it in Object Type. A standalone engine points upward by default and produces thrust without any link or reference. Its inspector sets mass, radius, maximum thrust, throttle settings, Starting world angle, Rotation speed (default 90°/s), and optional mounting link. Drag the orange arrow tip in the canvas to aim. The first rigid link connected to a new engine automatically becomes its mount; later links do not replace that choice. The Mount picker can override or clear it. Ordinary and extendable links qualify; ropes do not. Choosing or clearing a mount retains the engine's visible direction. A mounted engine follows the vector from the link's other endpoint toward the engine, plus its relative Thrust offset. Old custom levels with an Orientation reference still load and use that reference until edited. If a mount breaks, the engine retains its last thrust direction and continues producing thrust; it does not switch links automatically. Select an engine and hold **F/G** to rotate thrust counterclockwise/clockwise independently of the physical chassis. **Z/X** change throttle, **V** restores only starting throttle, and **C** balances the current vertical force using the engine's actual direction. The default maximum is 3,000 force units, about 4.3 times a standard 1 kg object's 700-unit weight. The orange nozzle points opposite applied thrust, and its flame is visual only. Pivot rotation and F/G rotation combine. Thrust acts on the engine body, so an off-center mount can physically turn a vehicle. C is one-time vertical balancing, not steering or altitude hold.

**Magnets:** Toggle **Magnetic** on eligible cargo objects; fixed anchors may be magnetic targets, while Connection Caps cannot respond. Place a **Magnet** to generate a field. Its default 2,500-unit maximum force and 180 px range can lift several 1 kg magnetic cargo objects at close range when the magnet is supported. The force falls smoothly as `(1 − distance/range)²` and reaches zero at the range boundary. A free magnet receives an equal opposite reaction and may move toward its cargo. Z/X adjust selected magnets' power, **B** switches attraction and repulsion once, and **V** restores the starting power and mode. The editor and gameplay show a compact magnet symbol; selecting a magnet reveals its range. Two magnets each contribute their own signed force to one pair interaction: matching modes reinforce, opposing modes can cancel, and a powered magnet can act on one at zero power. Magnets interact across and within connected networks. Existing ropes and links do not become magnetic automatically.

**Automatic Motorized Pivot:** Select an existing pivot and enable **Automatic rotation**. Positive speeds turn clockwise in screen coordinates; negative speeds turn counterclockwise. The default starting speed is +1 rad/s (about 57°/s), with 3 rad/s limits in either direction and a 1 rad/s² adjustment rate. The inspector shows these values in degrees. Q/E gradually decrease/increase the signed target speed of selected Automatic pivots; release holds that speed. The **Invert rotation direction** checkbox reverses the motor's physical output, including its automatic starting direction and the effect of Q/E, without altering the saved speed values. The selected AUTO label shows the resulting physical direction and measured speed. Zero speed brakes relative motion within the torque limit. Passive and Automatic are mutually exclusive. Angle limits are preserved but inactive while Automatic is enabled. The motor compares each physics step with the previous *measured* relative angle, so it can stall at a blocking constraint without accumulating an old angle target, then resume when unblocked. Breakable Automatic pivots disconnect with L. Automatic pivots can drive free chassis, magnets, and rocket assemblies without anchoring them.
