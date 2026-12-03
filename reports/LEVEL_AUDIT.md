# Baseline level-layout audit

The geometry below is the pre-overhaul snapshot; 40 levels were audited. Levels 1 and 3 were subsequently redesigned under their existing IDs; the other 38 were preserved. Hold-W results use the actual game loop at 120 Hz: target selected, W held for up to 15 simulated seconds, with each level’s existing preset. “Yes” means completion was triggered. A “no” is not proof that a level is nontrivial. All other inputs are untested here unless explicitly noted. No human playtesting was performed.

## 01 — First Tug
- **Current disposition:** Redesigned and verified by `tests/overhaul_replays.gd`; current layouts and documented solutions are in `levels/levels.json`. See `reports/candidate_strategies_1.json` for 15-second tests. The geometry that follows describes the original.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Select the gold circle, then hold W or Up.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 02 — Swing
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (2.60 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [410, 270], r=16, mass=1
- **Ropes:** 0–1 length=235, range=120–320, type=ordinary
- **Goal:** [375, 205, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Reel out and in as the circle swings.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 03 — Two Strings
- **Current disposition:** Redesigned and verified by `tests/overhaul_replays.gd`; current layouts and documented solutions are in `levels/levels.json`. See `reports/candidate_strategies_3.json` for 15-second tests. The geometry that follows describes the original.
- **Target-W:** Yes (0.71 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [275, 65], r=8, mass=1; 1: anchor at [525, 65], r=8, mass=1; 2: target at [400, 315], r=16, mass=1
- **Ropes:** 0–2 length=280, range=145–330, type=ordinary; 1–2 length=280, range=145–330, type=ordinary
- **Goal:** [400, 210, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Select gold to reel both connected strings together.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 04 — Passenger
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: movable at [300, 245], r=20, mass=2; 2: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=180, range=80–280, type=ordinary; 1–2 length=65, range=65–65, type=ordinary
- **Goal:** [300, 235, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Select blue and reel in; it carries the gold circle.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 05 — Around the Wall
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.07 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=245, range=80–330, type=ordinary
- **Goal:** [300, 180, 30]; **walls:** [[320, 245, 110, 175]].
- **Other mechanisms:** {}
- **Documented intent:** Reel in to lift clear of the obstacle.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 06 — Updraft
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.06 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 300], r=16, mass=1
- **Ropes:** 0–1 length=235, range=75–330, type=ordinary
- **Goal:** [300, 175, 30]; **walls:** [].
- **Other mechanisms:** {'fans': [{'rect': [230, 180, 140, 220], 'force': [0, -350]}]}
- **Documented intent:** The blue region applies an upward force to circles and rope.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 07 — Float
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: movable at [300, 245], r=20, mass=2 / special: {'buoyancy': 900}; 2: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=180, range=80–280, type=ordinary; 1–2 length=65, range=65–65, type=ordinary
- **Goal:** [300, 235, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Select blue and reel in to help it lift gold.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 08 — Sideways
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (0.62 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 300], r=16, mass=1
- **Ropes:** 0–1 length=235, range=85–330, type=ordinary
- **Goal:** [380, 210, 35]; **walls:** [].
- **Other mechanisms:** {'gravity_zones': [{'rect': [180, 80, 350, 330], 'gravity': [450, 0]}]}
- **Documented intent:** Purple regions redirect gravity for both circles and rope.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 09 — On Rails
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 300], r=16, mass=1 / special: {'rail': [[300, 140], [300, 350]]}
- **Ropes:** 0–1 length=235, range=75–330, type=ordinary
- **Goal:** [300, 175, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The gold slider can travel only along its rail.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 10 — Push and Pull
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: movable at [300, 245], r=20, mass=2; 2: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=180, range=80–280, type=ordinary
- **Goal:** [300, 235, 30]; **walls:** [].
- **Other mechanisms:** {'links': [{'a': 1, 'b': 2, 'length': 65}]}
- **Documented intent:** Reel the rope to lift the blue circle and its linked passenger.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 11 — Round and Round
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.07 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1 / special: {'rotor': {'center': [300, 95], 'radius': 30, 'phase': -1.57, 'speed': 0.7}}; 1: target at [300, 295], r=16, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The anchor moves around its circular track; reel while it turns.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 12 — Moving Target
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {'moving_walls': [{'rect': [365, 245, 70, 100], 'offset': [110, 0], 'speed': 0.3}]}
- **Documented intent:** Time your lift as the wall moves aside.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 13 — Sticky Situation
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1 / special: {'sticky': True}
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {'adhesives': [[385, 235, 90, 14]]}
- **Documented intent:** Pink surfaces catch sticky circles; strong force can release them.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 14 — Stretch
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.16 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=elastic
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The purple-marked string stretches and stores energy.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 15 — Snap
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=breakable
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The ! rope turns red as its overload timer fills.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 16 — The Hammock
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1; 2: anchor at [180, 330], r=8, mass=1; 3: anchor at [420, 330], r=8, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary; 2–3 length=250, range=240–290, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The lower green bridge and the target rope are separate networks.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 17 — Divide and Conquer
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: target at [300, 295], r=16, mass=1; 2: anchor at [460, 95], r=8, mass=1; 3: movable at [460, 260], r=18, mass=1
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary; 2–3 length=165, range=90–230, type=ordinary; 0–2 length=150, range=100–200, type=breakable
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The fragile connector changes network membership when it snaps.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 18 — Counterweight
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: movable at [300, 245], r=20, mass=4; 2: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=180, range=80–280, type=ordinary
- **Goal:** [300, 235, 30]; **walls:** [].
- **Other mechanisms:** {'links': [{'a': 1, 'b': 2, 'length': 65}]}
- **Documented intent:** The heavier circle needs more force to accelerate.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 19 — The Machine
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.04 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1 / special: {'rotor': {'center': [300, 90], 'radius': 25, 'phase': -1.57, 'speed': 0.6}}; 1: target at [300, 295], r=16, mass=1 / special: {'rail': [[300, 145], [300, 350]]}
- **Ropes:** 0–1 length=230, range=75–330, type=ordinary
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** The target follows its rail while its anchor turns.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 20 — Tangle
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** Yes (1.02 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [260, 65], r=8, mass=1; 1: anchor at [340, 65], r=8, mass=1; 2: target at [300, 295], r=16, mass=1
- **Ropes:** 0–2 length=235, range=90–330, type=ordinary; 1–2 length=235, range=90–330, type=elastic
- **Goal:** [300, 170, 30]; **walls:** [].
- **Other mechanisms:** {'fans': [{'rect': [220, 240, 160, 160], 'force': [0, -200]}], 'gravity_zones': [{'rect': [400, 120, 140, 250], 'gravity': [-250, 400]}]}
- **Documented intent:** Select gold to reel both ropes; use air and gravity to steer.
- **Audit finding:** Target-only W completed: likely direct-contraction shortcut. No additional shortcut confirmed in this audit.

## 21 — The Lock
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [100, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary
- **Goal:** [620, 300, 35]; **walls:** [[0, 80, 800, 20], [370, 355, 20, 65]].
- **Other mechanisms:** {'mechanisms': {'plates': [{'id': 'plate', 'rect': [255, 420, 110, 10], 'threshold': 1.5}], 'timers': [{'id': 'timer', 'source': 'plate', 'delay': 0.1, 'duration': 20}], 'doors': [{'id': 'door', 'source': 'timer', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Push the heavy blue circle right until it rests on the plate against the low stop. → Once the door opens, select the gold target; hold S and D to travel along the rail to the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 22 — The Updraft Switch
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [480, 80], r=8, mass=1; 1: target at [480, 340], r=16, mass=1; 2: movable at [100, 400], r=20, mass=2
- **Ropes:** 0–1 length=270, range=270–400, type=ordinary
- **Goal:** [580, 180, 40]; **walls:** [].
- **Other mechanisms:** {'fans': [{'rect': [430, 125, 100, 295], 'force': [0, -800]}], 'mechanisms': {'switches': [{'id': 'switch', 'rect': [245, 385, 25, 35], 'mode': 'once'}], 'doors': [{'id': 'shutter', 'source': 'switch', 'rect': [420, 220, 120, 18], 'offset': [150, 0], 'speed': 200}], 'bindings': [{'source': 'switch', 'kind': 'fan', 'index': 0}]}}
- **Documented intent:** Push the blue circle into the amber switch. → Select the gold circle and push right as the fan lifts it through the open shutter to the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 23 — Double Key
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [200, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary
- **Goal:** [620, 300, 35]; **walls:** [[0, 80, 800, 20]].
- **Other mechanisms:** {'mechanisms': {'switches': [{'id': 'right', 'rect': [300, 385, 25, 35], 'mode': 'once'}, {'id': 'left', 'rect': [70, 385, 25, 35], 'mode': 'once'}], 'logic': [{'id': 'both', 'op': 'all', 'sources': ['left', 'right']}], 'doors': [{'id': 'door', 'source': 'both', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Push the blue circle right into the right switch. → Reverse it and push left into the other switch, opening the door. → Select gold; hold S + D to move along the rail through the doorway.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 24 — The Relay
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [100, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–610, type=ordinary
- **Goal:** [675, 300, 30]; **walls:** [[0, 80, 800, 20], [370, 355, 20, 65]].
- **Other mechanisms:** {'mechanisms': {'plates': [{'id': 'plate', 'rect': [255, 420, 110, 10], 'threshold': 1.5}], 'timers': [{'id': 'timer', 'source': 'plate', 'delay': 0.1, 'duration': 20}], 'doors': [{'id': 'door', 'source': 'timer', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}, {'id': 'second', 'source': 'relay', 'rect': [540, 100, 22, 320], 'offset': [0, -340], 'speed': 220}], 'switches': [{'id': 'relay', 'rect': [455, 280, 24, 40], 'mode': 'once'}]}}
- **Documented intent:** Push blue onto the pressure plate to start the first timed door. → Select gold and guide it right through the amber switch. → The switch opens the second door; continue right to the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 25 — Two Weights
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [100, 400], r=20, mass=2; 3: movable at [700, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary
- **Goal:** [620, 300, 35]; **walls:** [[0, 80, 800, 20], [370, 355, 20, 65], [490, 355, 20, 65]].
- **Other mechanisms:** {'mechanisms': {'plates': [{'id': 'left', 'rect': [255, 420, 110, 10], 'threshold': 1.5}, {'id': 'right', 'rect': [510, 420, 100, 10], 'threshold': 1.5}], 'doors': [{'id': 'door', 'source': 'both', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}], 'logic': [{'id': 'both', 'op': 'all', 'sources': ['left', 'right']}]}}
- **Documented intent:** Push the left weight right onto the left plate. → Push the right weight left onto the right plate; the two plates open the door. → Select the target; hold S and D to move through.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 26 — Rising Signal
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [480, 80], r=8, mass=1; 1: target at [480, 340], r=16, mass=1; 2: movable at [150, 400], r=20, mass=2
- **Ropes:** 0–1 length=270, range=270–420, type=ordinary
- **Goal:** [625, 180, 40]; **walls:** [[330, 355, 20, 65]].
- **Other mechanisms:** {'fans': [{'rect': [420, 120, 120, 300], 'force': [0, -800]}], 'mechanisms': {'plates': [{'id': 'power', 'rect': [220, 420, 105, 10], 'threshold': 1.5}], 'switches': [{'id': 'safety', 'rect': [30, 385, 25, 35], 'mode': 'once'}, {'id': 'exit', 'rect': [455, 220, 50, 20], 'mode': 'once'}], 'doors': [{'id': 'door', 'source': 'exit', 'rect': [555, 100, 22, 320], 'offset': [0, -340], 'speed': 220}], 'bindings': [{'source': 'fan_ready', 'kind': 'fan', 'index': 0}], 'logic': [{'id': 'fan_ready', 'op': 'all', 'sources': ['safety', 'power']}]}}
- **Documented intent:** Push blue left into the safety switch, then right onto the floor plate to power the fan. → Allow the fan to lift gold into the amber exit switch, opening the door. → Select gold, then reel out and push right into the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 27 — Westbound
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [655, 110], r=8, mass=1; 1: target at [655, 300], r=15, mass=1 / special: {'rail': [[100, 300], [655, 300]]}; 2: movable at [700, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary
- **Goal:** [180, 300, 35]; **walls:** [[0, 80, 800, 20]].
- **Other mechanisms:** {'mechanisms': {'switches': [{'id': 'unlock', 'rect': [550, 385, 25, 35], 'mode': 'once'}], 'doors': [{'id': 'door', 'source': 'unlock', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}], 'gates': [{'rect': [485, 240, 6, 120], 'direction': [-1, 0]}]}}
- **Documented intent:** Push blue left to strike the switch and open the shutter. → Select gold, then reel out and push left through the gate and shutter into the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 28 — Lower the Latch
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: anchor at [290, 110], r=8, mass=1; 3: movable at [290, 255], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary; 2–3 length=145, range=100–330, type=ordinary
- **Goal:** [620, 300, 35]; **walls:** [[0, 80, 800, 20]].
- **Other mechanisms:** {'links': [{'a': 0, 'b': 2, 'length': 145}], 'mechanisms': {'plates': [{'id': 'plate', 'rect': [255, 420, 70, 10], 'threshold': 1.5}], 'doors': [{'id': 'door', 'source': 'plate', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Select the blue weight and reel it out until blue settles on the plate. → Select gold, then reel out while pushing right through the open door.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 29 — The High Arc
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [260, 90], r=8, mass=1; 1: target at [260, 300], r=16, mass=1
- **Ropes:** 0–1 length=210, range=120–340, type=ordinary
- **Goal:** [390, 175, 30]; **walls:** [[345, 270, 40, 150]].
- **Other mechanisms:** {}
- **Documented intent:** Push the target right to build a swing. → Reel in during the rising arc so it clears the wall and overlaps the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. No additional shortcut confirmed in this audit.

## 30 — Elastic Return
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [350, 110], r=8, mass=1; 1: target at [260, 260], r=16, mass=1
- **Ropes:** 0–1 length=160, range=100–250, type=elastic
- **Goal:** [490, 255, 24]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Push gold left to stretch the elastic rope. → Release the controls and let the stored energy carry it back across to the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Previously observed D-only completion at about 7.93 seconds.

## 31 — Domino Swing
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [220, 90], r=8, mass=1; 1: movable at [220, 350], r=24, mass=3; 2: movable at [335, 340], r=18, mass=1 / special: {'rail': [[335, 340], [485, 340]]}; 3: anchor at [120, 90], r=8, mass=1; 4: target at [120, 280], r=16, mass=1 / special: {'rail': [[120, 280], [700, 280]]}
- **Ropes:** 0–1 length=260, range=160–320, type=ordinary; 3–4 length=190, range=150–600, type=ordinary
- **Goal:** [645, 280, 32]; **walls:** [[0, 60, 800, 20]].
- **Other mechanisms:** {'links': [{'a': 0, 'b': 3, 'length': 100}], 'mechanisms': {'switches': [{'id': 'relay', 'rect': [420, 315, 20, 50], 'mode': 'once'}], 'doors': [{'id': 'door', 'source': 'relay', 'rect': [520, 80, 20, 340], 'offset': [0, -350], 'speed': 240}]}}
- **Documented intent:** Select the heavy suspended ball and push it into the slider to strike the switch. → Select gold and hold S + D to pass the opened shutter and reach the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Previously observed that the slider can be directly pushed instead of using the pendulum.

## 32 — The Catch
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [220, 200], r=8, mass=1; 1: movable at [580, 250], r=16, mass=1 / special: {'rail': [[580, 120], [580, 300]]}; 2: anchor at [580, 70], r=8, mass=1; 3: target at [400, 120], r=16, mass=1
- **Ropes:** 0–1 length=370, range=350–400, type=ordinary; 2–1 length=180, range=50–250, type=ordinary
- **Goal:** [520, 160, 30]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Allow the target to land on the rope from the separate network. → Select the blue slider and reel to raise the supporting rope, then nudge gold toward the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Previously verified rope contact; sustained support not established.

## 33 — Rebound
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 90], r=8, mass=1; 1: target at [300, 300], r=16, mass=1
- **Ropes:** 0–1 length=210, range=130–300, type=ordinary
- **Goal:** [220, 210, 30]; **walls:** [[370, 260, 26, 160]].
- **Other mechanisms:** {}
- **Documented intent:** Push gold right into the wall. → Release the push and reel in as it rebounds left toward the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. The wall return was not shown to be a restitution-based bounce.

## 34 — The Split
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [100, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=100–240, type=breakable
- **Goal:** [655, 300, 35]; **walls:** [[0, 80, 800, 20]].
- **Other mechanisms:** {'mechanisms': {'switches': [{'id': 'switch', 'rect': [260, 385, 24, 35], 'mode': 'once'}], 'doors': [{'id': 'door', 'source': 'switch', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Select gold and reel until its fragile tether breaks. → Push blue right into the switch to open the door. → Select gold and push it right along the rail into the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Break and connectivity change observed; collision-filter use not demonstrated.

## 35 — Counterbalance
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [300, 65], r=8, mass=1; 1: movable at [300, 245], r=20, mass=3; 2: target at [300, 310], r=16, mass=1
- **Ropes:** 0–1 length=180, range=80–280, type=ordinary; 1–2 length=65, range=65–65, type=ordinary
- **Goal:** [410, 225, 32]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Select blue and reel in to lift the target through their connecting string. → Select gold and push right to swing the pair toward the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Similar carrier lift exists elsewhere; not a demonstrated pulley.

## 36 — The Detour
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [100, 110], r=8, mass=1; 1: target at [100, 300], r=15, mass=1 / special: {'rail': [[100, 300], [700, 300]]}; 2: movable at [250, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–620, type=ordinary
- **Goal:** [655, 300, 35]; **walls:** [[0, 80, 800, 20]].
- **Other mechanisms:** {'mechanisms': {'switches': [{'id': 'right', 'rect': [340, 385, 25, 35], 'mode': 'once'}, {'id': 'left', 'rect': [145, 385, 25, 35], 'mode': 'once'}], 'logic': [{'id': 'both', 'op': 'all', 'sources': ['left', 'right']}], 'doors': [{'id': 'door', 'source': 'both', 'rect': [430, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Push blue left, away from the goal, to hit the left switch. → Reverse and push it right into the second switch. → Select gold and hold S + D to pass through the door.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Similar switch layout to Double Key.

## 37 — Clockwork
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [100, 400], r=20, mass=2
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary
- **Goal:** [620, 300, 35]; **walls:** [[0, 80, 800, 20], [370, 355, 20, 65]].
- **Other mechanisms:** {'moving_walls': [{'rect': [505, 315, 24, 105], 'offset': [0, 105], 'speed': 0.22}], 'mechanisms': {'plates': [{'id': 'plate', 'rect': [255, 420, 110, 10], 'threshold': 1.5}], 'timers': [{'id': 'timer', 'source': 'plate', 'delay': 0.1, 'duration': 9}], 'doors': [{'id': 'door', 'source': 'timer', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}]}}
- **Documented intent:** Push blue onto the plate to start the timed door. → Select gold and hold S + D, passing the door and moving wall before the timer ends.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Moving wall necessity is unproven.

## 38 — The Elevator
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [480, 70], r=8, mass=1 / special: {'rotor': {'center': [480, 90], 'radius': 20, 'phase': -1.570796, 'speed': 0.6}}; 1: target at [480, 340], r=16, mass=1 / special: {'rail': [[480, 120], [480, 350]]}; 2: movable at [150, 400], r=20, mass=2
- **Ropes:** 0–1 length=280, range=270–420, type=ordinary
- **Goal:** [480, 145, 35]; **walls:** [[330, 355, 20, 65]].
- **Other mechanisms:** {'fans': [{'rect': [420, 120, 120, 300], 'force': [0, -800]}], 'mechanisms': {'plates': [{'id': 'power', 'rect': [220, 420, 105, 10], 'threshold': 1.5}], 'switches': [{'id': 'safety', 'rect': [30, 385, 25, 35], 'mode': 'once'}, {'id': 'exit', 'rect': [455, 225, 50, 20], 'mode': 'once'}], 'doors': [{'id': 'door', 'source': 'exit', 'rect': [425, 200, 110, 18], 'offset': [140, 0], 'speed': 220}], 'bindings': [{'source': 'fan_ready', 'kind': 'fan', 'index': 0}, {'source': 'fan_ready', 'kind': 'rotor', 'index': 0}], 'logic': [{'id': 'fan_ready', 'op': 'all', 'sources': ['safety', 'power']}]}}
- **Documented intent:** Push blue left into the safety switch, then right onto the pressure plate. → The activated fan and rotor raise the target on its rail. Gold triggers the shutter and rises into the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Rotor necessity is unproven.

## 39 — The Transfer
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [220, 200], r=8, mass=1; 1: movable at [580, 250], r=16, mass=1 / special: {'rail': [[580, 120], [580, 300]]}; 2: anchor at [580, 70], r=8, mass=1; 3: target at [400, 120], r=16, mass=1; 4: anchor at [480, 155], r=8, mass=1; 5: movable at [700, 155], r=8, mass=1 / special: {'rail': [[700, 80], [700, 260]]}
- **Ropes:** 0–1 length=370, range=350–400, type=ordinary; 2–1 length=180, range=50–250, type=ordinary; 4–5 length=220, range=210–300, type=ordinary
- **Goal:** [560, 160, 25]; **walls:** [].
- **Other mechanisms:** {}
- **Documented intent:** Allow gold to land on the first network’s rope. → Reel the first blue carrier and push gold toward the second rope and the goal.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Both rope contacts observed, but stable handoff and real-time performance unproven.

## 40 — The Knot
- **Current disposition:** Preserved. Original target-W result remains the current result; other inputs were not systematically re-audited this session. Historical solution tests, when available, are recorded in `TANGLE_DEVELOPMENT_REPORT.md`.
- **Target-W:** No (15.00 simulated seconds; finite=True).
- **Objects and anchors:** 0: anchor at [145, 110], r=8, mass=1; 1: target at [145, 300], r=15, mass=1 / special: {'rail': [[145, 300], [680, 300]]}; 2: movable at [200, 400], r=20, mass=2 / special: {'sticky': True}; 3: movable at [650, 400], r=20, mass=2 / special: {'sticky': True}; 4: anchor at [200, 330], r=8, mass=1; 5: anchor at [650, 330], r=8, mass=1
- **Ropes:** 0–1 length=190, range=150–550, type=ordinary; 4–2 length=70, range=50–120, type=ordinary; 5–3 length=70, range=50–120, type=ordinary
- **Goal:** [655, 300, 35]; **walls:** [[0, 80, 800, 20], [370, 355, 20, 65], [490, 355, 20, 65]].
- **Other mechanisms:** {'adhesives': [[255, 420, 110, 10], [510, 420, 100, 10]], 'mechanisms': {'plates': [{'id': 'left', 'rect': [255, 420, 110, 10], 'threshold': 1.5}, {'id': 'right', 'rect': [510, 420, 100, 10], 'threshold': 1.5}], 'doors': [{'id': 'door', 'source': 'both', 'rect': [390, 100, 22, 320], 'offset': [0, -340], 'speed': 220}, {'id': 'second', 'source': 'relay', 'rect': [540, 100, 22, 320], 'offset': [0, -340], 'speed': 220}], 'logic': [{'id': 'both', 'op': 'all', 'sources': ['left', 'right']}], 'switches': [{'id': 'relay', 'rect': [455, 280, 24, 40], 'mode': 'once'}]}}
- **Documented intent:** Select the left blue weight and use S + D to move it onto its plate. → Select the right blue weight and use S + A to move it onto the other plate. → Select gold and use S + D to cross the first door, trigger the relay and pass the second door.
- **Audit finding:** Target-only W did not complete; other single-object inputs not assessed in this audit. Earlier headless timing exceeded real time; uses high-strength sticky plates.
