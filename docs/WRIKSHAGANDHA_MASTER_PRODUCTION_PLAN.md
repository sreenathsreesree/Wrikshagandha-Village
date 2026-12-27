# WRIKSHAGANDHA — Master Production Plan

The single source of truth for production. Every implementation belongs to a
phase and milestone below. Related documents:

- `docs/ARCHITECTURE.md`: how the game is built.
- `docs/DESIGN_DECISIONS.md`: what is decided and what is open.
- `tools/README.md`: validation.
- `docs/farming_persistence_plan.md`: farm save format.

---

## 1. Game identity

WRIKSHAGANDHA is a **peaceful exploration/life game**.

- **The player should feel:** free, comfortable, curious, connected to nature, rewarded for exploring, never rushed, never pushed through a conventional quest grind.
- **Farming is one part** of a larger living world. The long-term game combines exploration, nature, farming, wildlife, NPCs, homes, discoveries, collection, gentle progression, elemental regions, the Five Rishis, world changes, secrets and a peaceful sense of place.

## 2. Core loop

**EXPLORE → DISCOVER → COLLECT → RETURN → TEND → UNLOCK → WORLD CHANGES → EXPLORE AGAIN**

- Every system must feed this loop.
- Systems connect through shared channels: **items** (inventory), **knowledge** (journal/progression), **coins** (wallet) and **world state** (what changed).

## 3. Five Elements architecture

The eventual world is organized around five elemental **experiences**. Each becomes a gameplay system: its own environment, interactions, gameplay mechanic, wildlife, discoveries, progression, secrets, atmosphere and world-state changes. They are not just five biomes.

| Element | Themes (decided, D-04) | Status |
|---|---|---|
| Earth / Prithvi | soil, plants, farming, forests, physical life, stability | Meadow/Garden is the first Earth prototype |
| Water / Jala | ponds, rivers, flow, aquatic life, reflection, healing, water discoveries | Pond exists (no mechanic) |
| Fire / Agni | warmth, transformation, cooking, craft, sacred fire, material transformation | Not started |
| Air / Vayu | wind, movement, sound, birds, height, freedom | Not started |
| Space / Akasha | silence, mystery, ancient knowledge, stars, hidden places, deep exploration | Not started |

- Elements are prototyped **one at a time**, in the order Earth → Water → Fire → Air → Space (Phase 11).
- Each element's specific mechanic is an open decision (O-09).
- **Architecture:** element data resources, plus an optional element id on places, items, discoveries and NPCs. No bespoke per-place scripts.

## 4. Five Rishis — DESIGN DEPENDENCY

> **Five Rishis — pending final design decision.**

- **Decided:** *Element = what the world expresses; Rishi = the wisdom/understanding associated with that element* (D-06).
- **Not decided** (R-01…R-07 in `docs/DESIGN_DECISIONS.md`): names, element pairing, personality, location, teachings, visual identity, progression role, and how the player first learns of them.
- **Until then:** no Rishi names, lore, data or code. Phase 12 is blocked (`[!]`) on these decisions.

## 5. Production rules

1. **No random features.** Every change belongs to the current phase and milestone. New ideas go to *Parked ideas* (§14).
2. **Before changing code, state:**
   - the current phase and milestone
   - the exact objective
   - the files and systems affected
   - what is explicitly **not** changed
   - the verification plan
   - the definition of done
3. **After implementing:**
   1. Run `tools/run_all.sh`.
   2. Run simulations where applicable.
   3. Inspect the diff.
   4. Commit.
   5. Push to `main`.
   6. Record the commit hash here.
   7. Report **implemented** vs **verified in Godot/Android**, separately.
4. **Never claim runtime verification** without an actual run.
5. **No final assets, large environments, detailed houses, final NPC art, elaborate VFX or full-world level design** before the Vertical Slice Gate (Phase 16).
6. **Farming expansion is frozen** (D-11). Integration only.

## 6. Milestone system

Every milestone is numbered `Mpp.n` and records:

| Field | Meaning |
|---|---|
| Objective | What the milestone achieves |
| Inputs | What it builds on (existing systems, decisions) |
| Files affected | Planned files; confirmed in the report |
| Dependencies | Milestones or decisions that must be done first |
| Implementation | The approach, stated before coding |
| Verification | Static checks and simulations |
| Runtime test requirement | What must be run in Godot / on Android |
| Definition of done | Exact completion criteria |
| Commit | Hash(es) |
| Status | See below |

**Statuses:**

| Mark | Meaning |
|---|---|
| `[ ]` | Not started |
| `[~]` | Implemented, needs runtime testing |
| `[x]` | Verified in Godot/device (never set from static analysis). For milestones with **no runtime component** (documentation, tooling), `[x]` means completed and checked, and says so |
| `[!]` | Blocked |

Milestones for the current and next phase are written out in full. Later phases list objective, definition of done and runtime tests; their remaining fields are filled in **before** that phase starts.

## 7. Runtime test gates

When a milestone reaches a state that needs Godot or Android testing, implementation **stops** and the report says **"PLAYTEST REQUIRED"** with a short checklist.

- **Android acceptance (developer policy, recorded with T1):** final Android acceptance — every "Android" runtime test, the Phase 16 gate, and `[~]` → `[x]` for anything that needs a device — requires an **exported Android build made with Godot 4.7.x** (the project's 4.7 line), installed and running on the phone. A run inside a Godot editor on the phone may be recorded as **preliminary** testing only; it never counts as final acceptance. The sessions are in `docs/PLAYTEST_PACK.md`.

- The developer runs it and reports back.
- No unrelated work continues past a gate.
- A milestone moves from `[~]` to `[x]` only on the developer's report.

## 8. Vertical-slice strategy

- **Build first:** a small playable test area.
- **It contains:**
  - meadow, garden, pond, forest edge, path
  - a simple house, a simple NPC
  - wildlife, discoveries
  - a basic elemental prototype
  - farming, inventory, coins, journal, saving
- **Placeholder geometry is expected.** The purpose is system validation.
- **The gate (Phase 16):** the small area must feel like a coherent real game. **No large world expansion before it passes.**

## 9. Assets-later strategy

- **Until Phase 16:** primitive meshes, placeholder vegetation, simple houses and NPCs, basic materials, existing lightweight props.
- **A dedicated Final Art / World Building phase after the gate covers:**
  - final houses, NPC models, animals, vegetation, furniture, rocks, temples;
  - elemental environments, Rishi characters;
  - VFX, animation polish, audio, environmental detail.

## 10. Economy direction

- **Coins are an internal reward system.**
  - A wallet with an append-only transaction ledger.
  - Earn rules as data, with repeat-reward protection (caps, diminishing returns, one-time-ever rewards).
- **1000 coins = ₹10** is a long-term *reference* only (D-10).
  - It lives in economy configuration, is read by no gameplay code, and serves a separate future backend/redemption phase.
- **No real-money redemption, payment systems or crypto** now.
  - That phase needs server-authoritative balances, anti-fraud, accounts, KYC/compliance and legal review.
- **Decided (D-24, closes O-02):** Wriksha Points (the score) and coins (the Wallet's currency) are permanently independent — no conversion, no mirroring, either way.

---

## 11. Current repository status

Corrected by T1 (2026-10-19) from the milestones below and their test records. **"Desktop verified"** means real
Godot 4.7.2 runs on a desktop (headless or windowed probes, fixtures, simulations) — **no Android device test has been
run yet** (M01.6 has never been played); a milestone moves to `[x]` only on the developer's device report. *Update
2026-12-02:* the developer's device results (exported APK of `4c81035`, OPPO Reno8 Pro 5G) are recorded under M01.6 and
the Phase 16 gate. All 14 gate items are reported Pass and **the Phase 16 gate is satisfied**. M01.6 remains open, and
the milestone statuses below are unchanged. The
session-by-session device checks are in `docs/PLAYTEST_PACK.md`.

Status words used below, in order: **implemented** (in code) → **desktop verified** / **desktop automated validation
passed** (real Godot on a desktop) → **Android/device test pending** → **visual acceptance pending** (PC and phone
review, where a milestone has a visual result) → **fully verified** (`[x]` on the developer's report). No area below is
fully verified on a device yet; the only `[x]` milestones are ones with no runtime component (M06.5, M07.1, M11.0,
M15.2, M15.3) and M00.1–M00.4.

| Area | Status | Notes |
|---|---|---|
| Movement (joystick) | `[~]` implemented; desktop verified | Floating joystick on the left half (D-58), keyboard on desktop; Android pending (M01.6) |
| Tap-to-move + navigation | `[~]` implemented; desktop verified | Navmesh baked at area load from static colliders; routes walked on desktop (M07.3, M08.2a); Android pending |
| Tap-to-interact | `[~]` implemented; desktop verified | Walk to the object, face it, interact (M01.3, M02.3); tap feedback and small-object tolerance (M02.4); Android pending |
| Camera | `[~]` implemented; desktop verified | Follow + look-ahead, area bounds (M03.4), pinch/wheel zoom 7–15 m (M03.5), the Rest Mode settle and seated view (E1, D-62); Android pending |
| Farming | Advanced prototype, **frozen** (D-11) | 4 crops, quality, basket, 7 plots, Elderbloom, exploration seeds, milestones, persistence; seeds and produce are inventory items (M06.1); device farm loop pending |
| Exploration | `[~]` implemented; desktop verified | Landmarks, five secrets including the Hidden Hollow (M10), place data (M03.6), progress saved (M05.2); Android pending |
| Discovery / journal / collection | `[~]` implemented; desktop verified | 9 discoveries, respawns, clues, daily discovery, journal, collection, Wildlife Journal (M14.1a), player memories (M14.1, derived only); Android pending |
| Wildlife / day-night / events | `[~]` implemented; desktop verified | 14 wildlife actors, a 600 s day saved as world time (M09.2), Clear/Rain weather (M09.3), rain startles the birds (M09.4), wildlife settles in the rain (W2, D-69), environmental events; Android pending |
| Saving | `[~]` implemented; desktop verified | One JSON save, `save_version` 9 with step migrations (D-17); old-save fixtures (M15.3, 318 checks) and force-stop cases (M15.4, 16) pass in real Godot; Android pending |
| Inventory | `[~]` implemented; desktop verified | `Inventory` autoload: seeds, produce (quality split) and collectibles as items (M04.1–M04.5); Android pending |
| Economy / wallet | In code (M05.1–M05.6, M06.2, M08.7) | Wriksha Points = the score; coins = the `Wallet` (ledger), earned by selling produce (`Market`, D-25) and the villager's stone trade (D-40); reward amounts as data; points and coins independent (D-24) |
| NPCs, dialogue, houses, interiors, area loading | `[~]` implemented; desktop verified | Area loader and transitions (M03.2, M08.1), the house and its interior (M08.2), one villager with routine, dialogue, friendship, a request and a service (M08.3–M08.7, M09.1); Android pending |
| Peaceful places / Rest Mode | `[~]` implemented; desktop automated validation passed | The Pond Rest Spot (E1) and Rest Mode R1–R4 (D-62); licensed ambience, listening validation and Android pending |
| Organic art / world atmosphere | `[~]` implemented; desktop verified | Organic props, ground and paths (B0, B0.1; D-60, D-61), the Living Pond Edge (W1, D-63); PC and Android visual review pending |
| Audio | Hooks; one generated placeholder | 11 empty `AudioStream` slots, no audio files in the repo; Rest Mode plays a code-generated **temporary technical placeholder** (`docs/AUDIO_ASSETS.md`); a licensed recording is pending |
| Five Elements | Earth prototype only | Earth — Nurture (M11.1) desktop verified, Android pending; the other elements blocked on O-09 |
| Five Rishis | Missing — design pending | — |
| Full world | Intentionally missing | Stage A (A0 blueprint) not started. The Phase 16 gate is satisfied (2026-12-02); each Stage A step (A1–A4) still needs its own approval |
| Android build | Never built | Export preset exists (arm64-v8a, `com.wrikshagandha.village`); no export templates or SDK in the development environment |
| Runtime testing | Desktop only | Desktop runtime checks in real Godot 4.7.2 (probes, fixtures, force-stop, the Rest Mode probe); **no Android device test yet** — `docs/PLAYTEST_PACK.md` |

## 12. Known architecture risks

| # | Risk | Resolved in |
|---|---|---|
| A1 | Player/camera live inside `Meadow.tscn`; interiors and area loading impossible; FarmManager assumes plots never unload | Resolved in code: ownership M03.1, area loading M03.2, plot unloading M03.3 (runtime test pending) |
| A2 | `Interactable` base is discovery-specific | M02.1 (in code; runtime test pending) |
| A3 | FarmManager (663 lines) holds inventory-like and reward responsibilities | Phases 04–06 (M04.2–M04.3: seeds/basket counts live in the `Inventory` autoload; FarmManager keeps only the rules; point rewards Phase 05) |
| A4 | Repeat-award problems: exploration bonuses re-award each launch (progress unsaved); repeat discoveries pay full points without limit | **Relaunch re-awards resolved in code:** M05.2 (D-21), the Ancient Seed M05.3 (D-22); repeat-collection caps deliberately open (O-01) |
| A5 | Hard-coded world data: place list, garden place id, numeric physics masks (layers are now named) | **Resolved in code:** physics layers M01.1; place list, garden place id, curiosity pairs and secret count M03.6 (`data/places/`) |
| A6 | Unused interaction path (`interact_requested`) | **Resolved in M02.5** (removed; guarded by the toolkit) |
| A7 | No top-level save versioning before inventory changes save keys | **Resolved in code:** M04.0 (P-01 → D-17: `save_version`, step migrations, newer saves refused); full save phase still Phase 15 |
| A8 | ~50 per-frame scripts; runtime navmesh bake cost unknown on device | Phase 01 test, Phase 16 |

---

## 13. Phases and milestones

### PHASE 00 — FOUNDATION — **implemented; one runtime check outstanding (M00.5)**

**M00.1 — Production plan** `[x]` (no runtime component)
- **Objective:** commit this plan as the single source of truth.
- **Inputs:** repository audit; master production direction.
- **Files:** `docs/WRIKSHAGANDHA_MASTER_PRODUCTION_PLAN.md` (replaces the v1 audit).
- **Dependencies:** none.
- **Verification:** content review against the direction's checklist.
- **Runtime test:** none.
- **Done when:** the plan is on `main`.
- **Commit:** recorded in §15.

**M00.2 — Validation toolkit** `[x]` (no runtime component; toolkit executed)
- **Objective:** move the toolkit from the temporary session workspace into the repository.
- **Files:**
  - `tools/check_project.py`, `tools/check_gdscript.py`
  - `tools/sims/sim_farming.py`, `sim_persistence.py`, `sim_tap_movement.py`
  - `tools/run_all.sh`, `tools/fetch_godot_api.sh`
  - `tools/README.md`, `tools/.gdignore`
  - `.gitignore`
- **Verification:** `tools/run_all.sh` passes on `main`; a deliberately broken copy fails.
- **Runtime test:** none.
- **Done when:** the toolkit runs from the repo.
- **Commit:** §15.

**M00.3 — Architecture overview** `[x]` (no runtime component)
- **Files:** `docs/ARCHITECTURE.md`.
- **Done when:** it documents scenes, player, camera, input, interaction, farming, inventory/economy/saving direction, area architecture, UI, data definitions and elemental direction.
- **Commit:** §15.

**M00.4 — Design decisions registry** `[x]` (no runtime component)
- **Files:** `docs/DESIGN_DECISIONS.md`.
- **Done when:** decided, open (Rishis, economy, progression, areas, controls) and proposed items are recorded, with nothing invented.
- **Commit:** §15.

**M00.5 — Repository cleanup (safe only)** `[~]` (needs the Godot 4.7.2 open check)
- **Scope:**
  - Godot feature tag `4.3` → `4.7`.
  - Physics layers named (`world`, `interactables`) in `project.godot`.
  - Stale code comments corrected (comment lines only: "session-only", "Interact button").
  - v1 plan replaced.
  - Stale branch `claude/wrikshagandha-repo-audit-afzvtu` (0 unique commits): local copy deleted; **remote deletion refused (HTTP 403) by the cloud environment's git permissions**, so the developer deletes it in the GitHub UI.
- **Not in scope:** any code, scene or data change.
- **Verification:** the diff shows comment-only `.gd` changes; the toolkit passes.
- **Runtime test:** open the project in Godot 4.7.2 and confirm there are no errors (first item of the Phase 01 playtest).
- **Commit:** §15.

---

### PHASE 01 — PLAYER — **next**

Goal: comfortable, reliable movement in both modes on a real phone.

**M01.1 — Physics layer constants** `[~]` (verified in code; no runtime-visible change — confirmed at M01.6)
- **Objective:** replace numeric masks in code with the named layers (one shared definition).
- **Inputs:** layer names (M00.5).
- **Files:**
  - new `scripts/data/physics_layers.gd` (`class_name PhysicsLayers`, constants only, not an autoload);
  - `scripts/autoload/input_manager.gd` (uses `PhysicsLayers.INTERACTABLES` / `PhysicsLayers.WORLD`; its two local numeric constants removed);
  - `tools/check_project.py` (enforcement);
  - `docs/ARCHITECTURE.md`.
  - `Player.tscn` unchanged: its InteractionZone mask stays 4.
- **Dependencies:** M00.5.
- **Implementation:** masks derived from layer numbers in one place (`1 << (layer - 1)`). Values identical to before (world 1, interactables 4), so no behaviour change.
- **Verification:**
  - `tools/run_all.sh` passes.
  - New checks: every `*_LAYER` constant must match its name in `project.godot`; any numeric layer/mask in other scripts fails.
  - Mutation-tested: a magic number in a ray query, a constant drifting from the project setting, a renamed layer, and a new numeric mask constant are all caught.
- **Runtime test:** none of its own (identical values); taps on objects and ground are exercised in the M01.6 playtest.
- **Done when:** no magic mask numbers remain in scripts, enforced by the toolkit. ✔
- **Commit:** §15.

**M01.2 — Keyboard fallback (desktop testing)** `[~]` (verified in code; needs a Godot run)
- **Objective:** WASD/arrow movement through `InputManager.move_vector`, the same path as the joystick.
- **Files:**
  - `project.godot`: new `[input]` actions `move_up`/`move_down`/`move_left`/`move_right`, with W/S/A/D and arrow keys as physical keys.
  - `scripts/autoload/input_manager.gd`.
  - `tools/check_project.py`, `tools/sims/sim_tap_movement.py`.
  - Docs.
- **Dependencies:** none.
- **Implementation:**
  - InputManager keeps the joystick's and the keyboard's contributions separately and combines them, clamped to length 1, into the one `move_vector`. This is needed because the joystick writes every frame.
  - Keys are read in `_input` (non-consuming, so a focused HUD button can't swallow a key release) and only on movement-key events. The value comes from `Input.get_vector()` over the actions.
  - Losing window focus clears the keyboard part.
  - No new `_process`; Player, joystick, tap-to-move and tap-to-interact unchanged. Keyboard input cancels a tap-to-move path, exactly like the joystick.
- **Verification:**
  - `tools/run_all.sh` passes.
  - **New checks:** the four actions must exist with both keys; every action a script uses must be defined; no raw key polling (`KEY_*`, `is_key_pressed`).
  - **Model check:** joystick frames never erase held keys; clamping; release, focus-out and mode change.
  - **Mutation-tested:** action removed, arrow key lost, undefined action (constant and literal), raw key polling, joystick-overwrites-keyboard.
- **Runtime test (Godot, desktop):**
  - WASD and arrows move the player in the expected directions (W/Up = away from the camera);
  - diagonals aren't faster;
  - releasing stops;
  - after clicking a HUD button, the arrow keys still move the player and releasing still stops;
  - keyboard + joystick drag together behave sensibly;
  - in Tap to Move, a key press stops the walk.
- **Done when:** desktop movement works without mouse emulation (awaiting the Godot run).
- **Commit:** §15.

**M01.3 — Touch interaction: tap-to-move / tap-to-interact** `[~]` (implemented `b663d76`; verified in code; **PLAYTEST REQUIRED**)
- *Numbering:* recorded as "M01.2a" until the developer's reconciliation; renumbered M01.3. The former M01.3 (cancel + water) was split: cancellation is M01.4, and the water decision (O-07) moved to M07.3.
- **Why:** a developer desktop test found that some ground taps didn't move the player, and tapped objects only worked when already within reach. This was inserted before M01.3.
- **Root causes (from the code):**
  1. Ground taps were ignored unless the mode was Tap to Move; the default is Joystick.
  2. Taps near obstacles or edges were rejected: the navmesh snap tolerance (0.35 m) equalled the agent radius the mesh keeps clear around obstacles.
  3. All taps were dropped until the runtime navmesh existed.
  4. Notification card panels blocked pointer input.
  5. A tapped object within 8 m was interacted with instantly without walking; farther ones only in Tap to Move mode.
  6. The 0.18–0.2 m discovery shapes made near misses fall through to the ground.
- **Changes:**
  - Taps are mode-independent (D-15).
  - Snap tolerance 1 m; straight-line fallback before the mesh exists.
  - Small-object selection tolerance 0.45 m around the tapped ground point.
  - Inactive interactables are ignored.
  - Interaction happens on entering the existing `InteractionZone` (D-16), event-driven; the 8 m rule is removed.
  - Cards are input-transparent.
- **Files:** `input_manager.gd`, `player.gd`, `DiscoveryNotification.tscn` (one property), `tools/check_project.py` (7 tap contracts), `tools/sims/sim_tap_movement.py`, docs.
- **Verification:**
  - `tools/run_all.sh` passes.
  - 6 GDScript bug re-creations are caught by the contracts; 5 model mutations are caught by the simulation.
- **PLAYTEST REQUIRED (Godot desktop, then Android):**
  - [ ] Tap empty ground → player walks there. Try several spots, near rocks, trees and edges, and repeatedly.
  - [ ] Tap while walking → the destination changes.
  - [ ] Tap a flower from far away → the player walks to it, stops about 2 m away, and it's collected automatically.
  - [ ] The same for a mushroom/discovery, and for a farm plot (the normal plot action or seed picker opens).
  - [ ] Double tap never interacts twice.
  - [ ] Joystick or keyboard during a walk → manual control takes over.
  - [ ] HUD buttons, open screens, the seed picker and notification cards never cause world movement (cards should let taps through).
  - [ ] Both movement modes: taps behave the same; the mode only shows/hides the joystick.
  - [ ] Feel: "I tap what I want and the character handles the rest."
- **Commit:** §15.

**M01.4 — Movement cancellation** `[~]` (verified in code; needs a Godot/Android run)
- **Objective:** a deliberate way to stop a tap-started walk (tap the player). Not blocked: pond walkability (O-07) is a separate world/navigation decision, now under M07.3.
- **Audit:**
  - A walk already stopped on joystick/keyboard input, a new tap, a mode change, arrival, the target disappearing, or the 1 s stall.
  - A touch-only player had no deliberate stop.
  - Tapping the player made a small sideways step: the player body is on the `world` layer, so the ground ray hit it and snapped to walkable ground up to 1 m away.
- **Files:** `input_manager.gd`, `player.gd`, `tools/check_project.py`, `tools/sims/sim_tap_movement.py`, docs.
- **Implementation:**
  - A tap whose world ray hits the player's body, or lands within `PLAYER_TAP_RADIUS` (0.6 m) of its feet, emits `InputManager.stop_requested`. The Player joins `InputManager.PLAYER_GROUP` and stops the walk, dropping any pending interaction.
  - An exact interactable hit still wins; a stop while idle is a no-op.
  - No scene edits, no new loops or autoloads.
- **Verification:**
  - `tools/run_all.sh` passes; 3 new tap contracts; the routing table and player model include the stop.
  - Mutation-tested: 4 GDScript and 2 model mutations caught.
- **Runtime test** (in the M01.6 checklist):
  - Tap the player while it walks → it stops.
  - Tap the player while it's heading to an object → the interaction doesn't happen.
  - Tapping ground just beside the player doesn't cause a jitter step.
- **Done when:** the player can stop a walk (and cancel a pending interaction) without joystick or keyboard. ✔ in code.
- **Commit:** §15.

**M01.5 — Animation state hooks** `[~]` Implemented — runtime testing pending (M01.6)
- **Objective:** one gameplay state for future character animation (IDLE / WALK / INTERACT) that describes movement and interaction and never drives them. The current procedural bob/squash is unchanged.
- **Audit:**
  - No animation system existed (no AnimationPlayer, AnimationTree or AnimatedSprite; no state variable). Only procedural facing, bob and footsteps, driven by speed in the existing physics step.
  - Movement state was implicit (`_navigating`, speed). `_interact_with()` is the single interaction call site.
  - Discovery `interact()` is a coroutine (a harvest beat, then it's freed); `FarmPlot.interact()` returns immediately. Interacting doesn't block movement.
  - There was nothing to reuse and nothing to duplicate.
- **Files:** `scripts/player/player.gd`, `tools/check_project.py`, `tools/sims/sim_tap_movement.py`, docs.
- **Implementation:**
  - `class_name Player`; `enum AnimState { IDLE, WALK, INTERACT }`.
  - `signal animation_state_changed(state, previous)`, emitted only on change from `_set_animation_state()`, its single emitter. `get_animation_state()` gives the current state.
  - **IDLE ↔ WALK** comes from the body's actual post-collision speed (`get_real_velocity()`), evaluated in the existing physics step, with hysteresis (start above 0.35 m/s, stop below 0.15 m/s).
  - **INTERACT** runs from just before the real `interact()` call until it returns (awaited), or until the object leaves the tree.
    - A serial makes a stale end ignored.
    - It ends in WALK if the player is moving, else IDLE.
  - No timers, loops, autoloads or scene changes. Movement and interaction behaviour are unchanged; the one-shot double-harvest guard now registers just before `interact()` instead of just after its synchronous part (same protection).
- **Verification:**
  - `tools/run_all.sh` passes.
  - 9 animation contracts on the real script; a state model in the movement simulation (full transition table, flicker, stale-end, vanished target, 50,000 random events).
  - Mutation-tested: 10 GDScript and 4 model mutations caught.
- **Runtime test (M01.6):**
  - Connect a temporary print to `animation_state_changed`, or watch `get_animation_state()` in the remote inspector:
    - standing → IDLE;
    - tap, joystick or keyboard movement → WALK;
    - arriving, cancelling, or tapping the player → IDLE;
    - collecting a flower → INTERACT, then IDLE or WALK;
    - a farm-plot tap → INTERACT, then back at once;
    - no IDLE/WALK flicker when stopping or nudging the joystick;
    - pushing against a rock reads IDLE.
- **Known note:** INTERACT is instantaneous for interactions whose `interact()` returns at once (farm-plot actions). Longer interaction beats belong to Phase 02 if needed.
- **Commit:** §15.

**M01.6 — Android movement playtest** `[ ]` → **PLAYTEST REQUIRED**
- **Objective:** confirm movement on a phone and decide the default mode (O-06).
- **Checklist:**
  - project opens in Godot 4.7.2 with no errors;
  - joystick moves and turns smoothly;
  - Movement toggle switches modes and the joystick hides;
  - tap on ground walks there and paths go around trees, rocks, logs and the monolith;
  - mound steps are climbable;
  - a tap while walking retargets;
  - tapping the player stops a walk and cancels a pending interaction;
  - the animation state reads IDLE / WALK / INTERACT correctly (see M01.5's runtime test);
  - taps on buttons, screens and the seed picker never move the player;
  - a drag does not move the player;
  - note the load time (navmesh bake);
  - note the frame rate;
  - **known issue to observe (not yet fixed):** the player occasionally gets stuck or spins while navigating toward a target. Note when it happens; it belongs to a later movement-polish pass;
  - **M02.3 facing:**
    - tap a distant flower/discovery → the player walks to it, stops at interaction range, faces it, interacts;
    - tap a distant farm plot → approaches, faces the plot, the existing plot interaction happens;
    - tap an object already beside the player → it faces the object before interacting;
    - targets behind, left and right of the player all turn correctly;
    - no sideways movement or new spinning;
    - cancel before arrival → no turn toward the cancelled target;
    - replace the target while walking → only the final target is faced;
    - the M01.5 INTERACT state still works; joystick and keyboard takeover unchanged;
  - **M02.4 tap feedback:**
    - tap a flower → its indicator shows and pulses at once; tap a farm plot → the same, immediately;
    - tap an unavailable object (a plot mid-harvest, a locked plot) → no misleading feedback; the ground behaviour is unchanged;
    - tap an object → walk → the indicator stays on it until the interaction starts (sensible throughout);
    - cancel (tap the player, joystick, keyboard) → the old indicator clears (unless the player is standing in its range);
    - retarget → only the current target shows;
  - **M02.4 small objects:**
    - exact flower tap; slightly off-centre; just outside the collision; between two nearby objects; beside a rock; an unavailable object next to an available one;
    - no unexpected target is ever selected; note any miss on mushrooms/flowers (tolerance 0.45 m);
  - after M02.4: M02.3 facing, the M01.5 INTERACT state and M01.4 player-tap cancellation still work;
  - **M03.1 persistent shell (full Meadow walk-through):**
    - the project opens and runs `Main.tscn` with no errors or warnings (no missing nodes, no "node not found");
    - the player starts where it did; the camera follows exactly as before (same angle, distance, smoothing, look-ahead);
    - the HUD shows as before (buttons, joystick, notifications, screens);
    - tap-to-move paths still work (the navigation mesh bakes); tap-to-interact, cancellation, facing and feedback unchanged;
    - wildlife, vegetation, time of day, environmental events and landmarks still react to the player;
    - discoveries, farm, saving and reloading work as before;
  - **M03.2/M03.3 area loader — reload round-trip (a copy of a real save is fine now; discoveries/events/time of day still reset):**
    - from the Godot remote debugger, call `load_area(load("res://scenes/world/Meadow.tscn"), "meadow_start")` on `/root/Main`;
    - expect: no errors; one Meadow; the player at the start, facing the marker's forward, no walk continuing; the camera snapped (no glide across the map); the HUD intact;
    - tap-to-move works again once the navigation mesh rebuilds; tap-to-interact, feedback and facing work on the new area's objects; wildlife/world simulation reacts to the player;
    - with a walk or an interaction in progress when reloading: it ends cleanly (INTERACT back to IDLE/WALK);
    - with the seed picker open when reloading: it closes;
    - an unknown entry id (e.g. `"nowhere"`): a warning, and the player lands on `meadow_start`;
    - **farm (M03.3):** before reloading, set up plots in different states — prepared soil, a thirsty crop, a growing (watered) crop part-way through a stage, a ready crop, a plot mid-harvest; after the reload each is exactly as it was (crop, stage, water/thirst, remaining growth time, quality; soil memory shown by the seed picker's soil rating); growing crops carry on and ripen; the garden's ready-crop wildlife pull is unchanged;
    - reload twice; then trigger an autosave (plant or harvest, or background the app) and relaunch: the farm is as it was;
    - expected until later milestones: discoveries respawn and one-time events/time of day reset;
  - **M03.4 camera bounds — walk the edges:**
    - away from the edges the camera looks and moves exactly as before (angle, distance, smoothing, look-ahead, FOV widening);
    - walk (joystick, keyboard and tap-to-move) to each of the four ground edges: the camera's focus stops at the edge — no lurch, no jitter, no sideways drift; turning back, it follows smoothly again;
    - note how much beyond the ground is still visible at each edge (for open question O-12);
    - after a remote-debugger `load_area(...)` round-trip: the camera snaps to the player at the start, still bounded, no glide or look-ahead jump;
  - **M03.5 pinch zoom + mouse wheel (pinch vs tap):**
    - pinch out/in on the world: the camera moves closer/farther smoothly with the fingers; it stops firmly at the nearest and farthest limits (no bounce, no drift when hammering a limit);
    - **a pinch never moves the player** — including a pinch where one finger stays still, and quick short pinches; lifting one finger mid-pinch doesn't walk or zoom; a third finger doesn't make the zoom jump;
    - single taps still walk and interact exactly as before; the joystick with a second finger on the world doesn't zoom;
    - desktop: the mouse wheel zooms (up = closer); clicking still walks/interacts; the wheel over a scrolling screen (journal) scrolls it, not the camera;
    - zoom survives a `load_area(...)` reload; zooming at a camera-bounds edge doesn't move the focus;
    - note whether 7–15 m feels right at both ends and the wheel step feels right (proposal P-03);
  - **M03.6 place data (quick regression — behaviour should be identical):** the Journal's "Places" list shows the same 8 places in the same order ("???" until visited); reaching the Overlook and the garden shows the same arrival cards ("A quiet place to grow." for the garden); finding a secret spot shows its name; finding all four secret spots still gives the "Every Secret Found" bonus; the curiosity bonus still fires for the pond nook / mystery tree before their discoveries; the garden's Journal heading and "in bloom" milestone still say "Quiet Garden"; found-seed places still grant their seeds.
  - **M04.0 save versioning** (desktop, where `user://save.json` can be opened — Godot's "Open User Data Folder"; Android for (a) only):
    - (a) install this build over a pre-M04.0 build that has a save with progress (points, journal, a planted plot mid-growth, seeds, basket, a movement mode): everything loads as before; after the next autosave (collect a discovery) the file starts with `"save_version":1` and still holds everything;
    - (b) fresh install / no save: the first save has `"save_version":1`;
    - (c) set `save_version` to `99`: launch → a fresh game, a warning "newer than this build" in the output; play, plant, pause and quit → the file is byte-for-byte unchanged (still 99);
    - (d) set `save_version` to `"abc"`, `-1` or `1.5`: launch → a fresh game and a "malformed save_version" warning (the file is replaced on the next autosave, as a corrupted file is today);
    - (e) set `"farm": []` (or `"points": "x"`): launch → everything else loads; that section starts empty; a "wrong type" warning; no script error.
  - **M04.1 items** (editor / any device): the project opens in Godot 4.7.2 with no errors for `scripts/items/*.gd` or `data/items/*.tres`; each of the 8 item files opens in the Inspector showing its id, name, category and crop; the farm loop is unchanged (seed counts on the picker, one seed back per harvest, basket rows and totals, found seeds, the save/relaunch of M04.0 (a)) — nothing uses items yet.
  - **M04.2 seeds and basket as items** (Android + desktop):
    - install over an M04.1/M04.0 build with a save holding seeds, planted crops, a basket with Plain/Good/Fine produce and a found seed: seed counts on the picker, the Basket screen (rows and quality split), the Journal's seed and basket lines and "Fine" hint are exactly as before; the next autosave writes `"save_version":2`, an `"items"` section, and a farm block without `seeds`/`basket` (desktop: check `user://save.json`);
    - full farm loop: plant (the seed count drops, planting is refused at 0), water, harvest at different qualities (one seed back, the basket row and split update, the Basket button appears after the first harvest), find an exploration seed once; relaunch — everything identical, no seed gained or lost (seeds in hand + crops in the ground unchanged);
    - fresh install: starting seeds on the picker, empty basket;
    - desktop: a v1 save with an unknown crop in `farm.seeds` loads with a "dropped" warning and nothing else lost.
  - **M04.3 inventory + collectibles** (Android + desktop):
    - the game starts with no autoload/script errors; the M04.2 farm checks above all still hold (seed counts, basket, relaunch);
    - collect a discovery (first time) and the same kind again after it respawns: points and cards as before; desktop: `user://save.json` `items` holds that collectible with a count of 2 after the next autosave/pause (e.g. `"river_stone":[2]`) and `"save_version":3`;
    - relaunch: the collectible count is still there; collecting a discovery never changes seed counts or the basket;
    - install over an M04.2 build with a save: everything loads as before and is stamped version 3; (optional) the M04.2 build refuses a version-3 save and leaves it untouched.
  - **M04.4 filtered views** (Android): the seed picker looks and behaves exactly as before — same cards in the same order, counts, "No seeds" disabled cards, soil notes; planting from it closes it cleanly with no error and the count drops next time; a found seed shows up; the Basket screen shows the same rows in the same order (Wild Carrot, Meadow Herb, Golden Sunflower, Elderbloom) with the same Plain/Good/Fine split, and updates after a harvest while open; collecting discoveries changes neither.
  - **M04.5 inventory screen** (Android + desktop): the 🎒 button (sixth in the column, all buttons reachable) opens "Inventory"; a fresh game shows only **Seeds** (starting seeds, crop order, with swatches); after harvests **Produce** rows match the Basket screen exactly (same totals and Plain/Good/Fine split); after collecting discoveries **Collectibles** list each with its count (collect one again → +1, visible without reopening if the screen is open); planting a seed lowers its row; nothing held in a category → no section; ✕ closes; the screen scrolls with many rows and is readable on the phone; relaunch shows the same inventory; the seed picker and Basket behave exactly as before.
  - **M05.1 wallet** (desktop, `user://save.json`): the game starts with no autoload/script errors; after the next autosave the save has `"save_version":4` and `"wallet":{"ledger":[]}` (nothing earns coins yet); every M04 check above still holds (inventory, farm, relaunch); an M04.5 build refuses the v4 save and leaves it untouched (optional). (Coin credits/debits become testable with M06.2, after O-01.)
  - **M05.2 repeat rewards** (Android): reach a landmark and a secret place (bonus cards and points as before), note the points; pause/close and relaunch; reach the same places again → no card, no points; the Journal's Places list still shows them visited; a new place still pays once; collecting the same discovery again still pays its points (and a collectible); the daily bonus still pays once per day; desktop: the save has `"save_version":5` and an `"exploration"` section listing the places; after updating from an M05.1 build, each place pays once more, then never.
  - **M05.3 rewards** (Android): every reward card shows the same amount as before (landmark +15, secret +15, every secret +50, curiosity +20, 3rd/5th new discovery +20/+40 and the summary at the 5th, daily +25 on the Daily screen and card, first harvest +10, all starter crops +40, garden complete +30, in bloom +50); collect the Ancient Seed (+100, found seed as before) → relaunch → it is no longer in the world and never pays again; an area reload doesn't bring it back; other discoveries still respawn and pay every time; on a day whose target would have been the Ancient Seed, the Daily screen shows another discovery.
  - **M05.4 economy config** (regression only — nothing reads it): the project opens in Godot with no errors for `scripts/economy/economy_config.gd` / `data/economy/economy_config.tres` (the file shows 1000 / 10 / INR in the Inspector); no coin or rupee amount appears anywhere in the game; harvest points unchanged (e.g. Wild Carrot Plain 9 / Good 12 / Fine 18); every M05.3 reward amount unchanged.
  - **M05.5 points/coins** (regression only): every reward shows the same "+N Wriksha Points" and the HUD total grows exactly as before; nothing mentions coins anywhere; after a relaunch the points total is kept and the save still has `"wallet":{"ledger":[]}`.
  - **M05.6 economy lifecycle** (optional, observes current behaviour — nothing changed): reach a landmark (+15), then kill the app while it is in the foreground with no pause notification (e.g. `adb shell am force-stop <package>` from a desktop; swiping it away from recents usually pauses — and saves — first), relaunch → the landmark pays again *and* its +15 was never kept (lost together, not duplicated); harvest a crop, force-kill, relaunch → the harvest's points are kept (autosaved).
  - **M06.2 selling** (Android + desktop, `user://save.json`): harvest a crop → the card shows "+N Wriksha Points · +1 seed" and **no coins**; open the 🧺 Basket → the header shows "Coins 0" (never ✿), each quality held has "Sell <Quality> · N each" (Wild Carrot 4 / 5 / 7, Meadow Herb 5 / 6 / 8, Golden Sunflower 6 / 8 / 11, Elderbloom 10 / 12 / 17); tap one → the sell panel shows item, quality, "(n held)", a − / + stepper that stops at 1 and at the number held, and "You receive N Coins"; Cancel changes nothing; Sell → a "+N Coins" card, the header balance rises by exactly N, the row's count drops (the row and the 🧺 button disappear when nothing is left), the ✿ points total does not change; 3 Fine Wild Carrots pay 21; relaunch (and after killing the app right after a sale) → the balance and the lower counts are both kept, and the save has `"save_version":5` and one ledger entry per sale like `{"amount":21,"reason":"sell:wild_carrot:2"}`; seeds and collectibles have no Sell button (🎒 Inventory stays read-only); an M05.x save loads with 0 coins and its produce sells normally; no ₹ anywhere. *Desktop verified (M06.2 record, "Runtime"); Android pending.*
  - **M06.3 UI** (Android + desktop; landscape since M07.4, D-30): the top bar sits at the top edge (✿ points pill, "Discoveries n/9", 📚 📖 ⭐ 🕹) — never a tall column; nothing overlaps a notch or the status bar; 🧺 (after a harvest) and 🎒 sit bottom-right and are easy to reach with the right thumb, clear of the joystick; every button is comfortably tappable (≥ 120 canvas px); notifications appear just under the top bar, each fully inside its card; a harvest card reads "✦ HARVESTED ✦" / "<Crop> · <Quality>" / the care note / "+N Wriksha Points" / "+1 Seed"; a sale card "<CROP>" / "<Quality> ×n" / "+N Coins"; Basket: "BASKET" and the amber "Coins N" chip, crop cards with Sell buttons that wrap, the sell panel reads top to bottom, the empty state shows 🧺 "Nothing harvested yet."; Inventory matches the Basket's look, collectibles have icons, no Sell anywhere; points and coins never appear in the same element; Collection, Journal, Daily and the SeedPicker look as before; repeat at a ~540×960 desktop window.
  - **M06.4 milestones** (regression only — behaviour should be identical): from a fresh save the first planting shows the "first seed" card with no points; the first harvest pays +10 and opens plot 06; growing all starter crops pays +40 and opens plot 07; every starter plot harvested pays +30; the garden in bloom pays +50 and its decorations grow in; a Fine harvest shows its card with no points; the Journal's milestone list ticks them off; after a relaunch none repeats.
- **Pre-playtest fix P0.3 — the nine startup `det == 0` errors (2026-11-10; desktop verified; device check pending):** for this gate's first item, "no errors".
  - **Issue and cause:** every launch logged `ERROR: Condition "det == 0" is true.` (`invert`, `core/math/basis.cpp`) nine times — recorded since M06.2 as pre-existing engine errors at boot, cause not investigated. Each of the Meadow's nine `DiscoverySpawnPoint`s spawns its discovery in `_ready()`, and `DiscoveryInteractable.play_spawn_animation()` set the discovery — a physics `Area3D` — to a scale of exactly zero before growing it. Godot's physics inverts every collision object's transform, and a zero scale can't be inverted, so it logged one error per area. The collect shrink (`_play_harvest_feedback()`) also ended at exactly zero, so collecting and respawning logged more during play. Confirmed in Godot 4.7.2: a 0.001 starting scale removed all nine; the indicator's zero scale (a mesh, not a physics object) made none; a minimal scene logged one error per zero-scaled `Area3D` or `StaticBody3D` and none for a zero-scaled mesh. Gameplay was unaffected: after the error each discovery was at full scale, monitorable and hit by physics queries, and collected normally.
  - **Fix:** `scripts/interactables/discovery_interactable.gd` only — `MIN_AREA_SCALE` (0.001 on each axis); the spawn grow starts at it and the collect shrink ends at it, instead of zero, so the discovery's `Area3D` never has an exactly zero scale. The indicator's own zero scales (a mesh) are unchanged. Not changed: scenes, data, saves, rewards, navigation (the `agent_radius` warning at each area load remains), the mounds (O-15 stays open), any milestone status.
  - **Desktop verification (Godot 4.7.2, scratch copies, against the unfixed `5981538`):**
    - launch: 0 `det == 0` (was 9) in three headless boots and one rendered boot (OpenGL under Xvfb);
    - a scratch probe: after boot all nine discoveries at full scale, visible, monitorable and hit by physics queries; all nine collected (a second `interact()` refused while collecting, unavailable before the shrink, then removed); the River Stone and the Meadow Flower respawned and were collected twice more, each respawn at full scale, monitorable and hit by physics; 0 `det == 0` (was 20);
    - the grow and the shrink sampled every frame against the tweens' own clock: both follow Godot's back easing exactly and differ from the original curves (from and to zero) by at most 0.001 of full size; the scale never reaches zero;
    - `tools/run_all.sh` passes (the API check skipped as before); `tools/fixtures/run_collect_check.sh` 69/69 PASS on both copies (`det == 0` 13 → 0); `tools/fixtures/run_force_stop.sh` 18/18 on both.
  - **Not verified:** anything on a device — S0.4 and S1.1 (no errors, with Editor output) and S1.4 (collect a discovery) on an exported Godot 4.7.x build. M01.6 stays `[ ]`. No checker contract guards the minimum scale yet; a regression would show again as these boot errors.
- **Device results — first report (developer, recorded 2026-12-02; partial).** Test numbers are `docs/PLAYTEST_PACK.md`'s.
  - **Build and device:**
    - Route B: exported Android APK `Wrikshagandha-4c81035-debug.apk`, built from `recovery/organic-world-nov-2026` at `4c81035` with Godot 4.7.2 (debug).
    - SHA-256 `57f4dbf65b880920fda560aff95a6a66db249882efeb2df51beeaf63a4f90738`.
    - Device: OPPO Reno8 Pro 5G, Android 14, display resolution setting "High"; the phone is normally locked to portrait.
  - **Overall impression (developer):** "working great". Recorded as an impression only; no individual result below is inferred from it.
  - **Pass (individually reported):**
    - S1.1 Launch — the character spawns, the camera follows, the HUD appears. The "no errors or warnings" part is *Not tested — needs Editor output* (an installed APK has none).
    - S1.2 Landscape and safe area — the game launches in landscape automatically although the phone is portrait-locked. Pass as reported. The notch, status-bar and gesture-bar clearance parts were not separately reported.
    - S1.3 Move and tap — joystick movement, turning and stopping, and ground-tap movement.
  - **Not tested — not reported:** S0.5, S1.4, S1.5, S2.1–S2.8, S3.1–S3.13, S4.1, S4.2, S7.2 (impression part), S7.3.
    - The Phase 16 grouped results below overlap some of these; they are not counted as these tests' results.
  - **Not tested — needs something an installed APK lacks:**
    - S0.4 and S1.1's "no errors" part — needs Editor output.
    - S2.9, S4.3, and the S7.1 figures — need the Remote debugger.
    - S2.10 — PC keyboard only.
    - S4.4 — (a) needs an older APK with a save; (b)–(e) need Save access.
  - **Not yet measured or decided:**
    - S2.11 load time — not measured.
    - O-06 default movement mode — **decided by the developer (2026-12-02): Joystick** (D-72; closes O-06).
  - **Device facts (S0.1–S0.3):**
    - Recorded above.
    - Screen aspect and cut-out or gesture bar not reported, so S0.1 is incomplete.
    - No Pass or Fail was reported for S0.1–S0.3.
  - **Status:** M01.6 stays `[ ]`. The default mode is now recorded (D-72), but its untested tests stay Not tested, and the S2.11 load time is still unmeasured. The milestones it covers keep their statuses.
- **Done when:** the developer reports results; the default mode is recorded in `DESIGN_DECISIONS.md`.

---

### PHASE 02 — INTERACTION
Goal: one generic interaction architecture for everything touchable.

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M02.1 | Split `Interactable` into a generic base + discovery behaviour, with no behaviour change (A2) | All existing interactions behave the same; toolkit passes | Tap every existing interactable | `[~]` |
| M02.2 | Generic verbs as data (Inspect, Collect, Harvest, Talk, Open, Enter, Exit, Use, Give, Plant, Water, Feed, Read) | Verb declared per interactable; Player/Input never branch on type | — | `[~]` |
| M02.3 | Facing the object on arrival (walking to it within interaction range already done in M01.3, D-16) | Player faces what it interacts with | Android: approach feel | `[~]` |
| M02.4 | Interaction feedback on tap (reuse the indicator); tune the small-object tolerance added in M01.3 | Small objects reliably tappable | Android: hit rate on mushrooms | `[~]` |
| M02.5 | Remove or bind the unused `interact_requested` path (A6) | One interaction entry point | — | `[~]` |
| M02.6 | Placeholder Inspect/Open/Read interactables as test fixtures, with zero Player changes | New types work without touching Player | Godot: tap each fixture | `[~]` |

**M02.1 — Generic interaction foundation** `[~]` Implemented — runtime testing pending
- **Objective:** make the existing `Interactable` a small generic contract, with all discovery behaviour moved into a discovery implementation, unchanged.
- **Audit:**
  - The base mixed generic presentation (indicator, proximity, burst scene, harvest sound) with discovery logic: `discovery_id`, the `DiscoveryDatabase` lookup in `_ready`, `DiscoveryManager.discover()`, the `harvested` signal and the category/rarity windup.
  - The 9 discovery scenes used the base script directly. A new object type (door, NPC) extending it would have inherited a discovery lookup and a discovery `interact()` that warns without a `discovery_id`.
  - Player and InputManager were already type-agnostic (`interact()`, `set_highlighted`, `update_proximity`, `remove_on_harvest`, `monitorable`). Availability was an implicit rule: `monitorable`, read directly by InputManager.
  - `FarmPlot` overrides `interact()` and uses the base's `RARITY_INTENSITY`, `_play_harvest_sound()` and `HarvestBurstScene`.
- **Files:** `scripts/interactables/interactable.gd` (generic base), new `scripts/interactables/discovery_interactable.gd`, `scripts/interactables/discovery_spawn_point.gd` (instance type), the 9 discovery scenes (script path only), `input_manager.gd` and `player.gd` (availability call), new `tools/fixtures/generic_interactable_probe.gd`, `tools/check_project.py`, new `tools/sims/sim_interaction.py`, docs.
- **Implementation:**
  - **Base `Interactable`** (Area3D): `is_interaction_available()` (= `monitorable`), `interact() -> bool` (default `false`), `get_interaction_metadata() -> Dictionary` (default empty; nothing reads it yet), `remove_on_harvest` (one-shot vs persistent), `set_highlighted()`, `update_proximity()`, and shared presentation (`HarvestBurstScene`, `RARITY_INTENSITY`, `_play_harvest_sound()`). No discovery, farm or signal code.
  - **`DiscoveryInteractable`** extends it: `discovery_id`, `harvested`, the definition lookup, `interact()`, spawn animation and harvest feedback, moved byte-for-byte (rewards, points, animations, removal, one-shot and persistence all unchanged).
  - **`FarmPlot`:** unchanged; it already implements the contract.
  - **InputManager** asks `is_interaction_available()` instead of reading `monitorable`. **Player's** single `interact()` call site also refuses an unavailable object (defence in depth: such objects can't reach it today). `@warning_ignore("redundant_await")` on the awaited call, since some implementations return at once.
  - No verb enum (verbs are M02.2). No new loops, timers, autoloads, masks, scene nodes or `.tres` changes.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - Interaction contract checks: base API present; availability backed by `monitorable`; no object-specific code in the base; every implementation has `interact() -> bool`; Player/InputManager name no implementation or discovery/farm member; one `interact()` call site; no second class hierarchy; no scene on the bare base; the probe is outside game content.
  - `sim_interaction.py`: discovery, farm plot and the probe through one Player path; unavailable objects refused; one-shot objects never interacted with twice (including a failed discovery that stays available); 2,000 random sequences.
  - Mutation-tested: 18 GDScript/scene and 6 model mutations caught.
- **Runtime test (PLAYTEST REQUIRED):**
  - The project opens with no script errors or new warnings.
  - Tap each of the 9 discoveries: same windup, burst, sound, points, journal entry and removal as before. Respawning ones respawn.
  - Farm plot: prepare, plant, water and harvest as before; a locked plot and a plot mid-harvest can't be tapped.
  - Walk-to-interact, tap cancellation and the INTERACT state behave as in M01.3–M01.5.
  - Save, quit and reload: discoveries, points and farm restored as before.
- **Commit:** §15.

**M02.2 — Generic interaction verbs as data** `[~]` Implemented — runtime testing pending
- **Objective:** an interactable advertises the verbs it offers in its current state, as data, without Player or InputManager knowing its type. Contract only: no verb UI, no new behaviour.
- **Audit:**
  - No verb representation existed, and no verb strings anywhere. The repository's convention for small closed sets is a class-scoped enum (`PlotState`, `AnimState`, `MovementMode`); `Interactable` is the one type every interactable and Player already share.
  - Discovery `interact()` does one thing, collect, and succeeds exactly when `DiscoveryDatabase.has_definition(discovery_id)`.
  - `FarmPlot.interact()` does one thing per state: EMPTY → prepare soil; SOIL → seed picker (plant, guarded by `can_plant()`); PLANTED/GROWING while thirsty → water; READY → harvest (guarded by a crop and not harvesting). Plus a 450 ms action cooldown.
  - Preparing soil is existing gameplay that no D-09 verb names (recorded as O-10).
  - `interact() -> bool` works and is the tap path; it stays the low-level execution API.
- **Decision:** `enum Verb { COLLECT = 1, PLANT = 2, WATER = 3, HARVEST = 4 }` on `Interactable`.
  - Typed and shared by every interactable with no new file, autoload or resource. Deterministic; explicit, never-reused values keep it stable if ever saved; future UI can map a verb to a label.
  - Only the D-09 verbs existing objects perform; the rest are added with their behaviours. A Resource per verb was rejected as heavier than a closed set needs; strings were rejected as easy to misspell.
- **Files:** `scripts/interactables/interactable.gd`, `scripts/interactables/discovery_interactable.gd`, `scripts/farming/farm_plot.gd` (one read-only query added), `tools/check_project.py`, `tools/sims/sim_interaction.py`, docs. Player and InputManager unchanged.
- **Implementation:**
  - `get_available_interaction_verbs() -> Array[Verb]`: the current verbs; empty whenever the object is unavailable. Subclasses override `_get_interaction_verbs()`, never the guarded wrapper.
  - `interact_with_verb(verb) -> bool`: a selected verb passed back generically; performed only if offered now, through `_perform_interaction_verb()`, which defaults to the existing `interact()`. Nothing calls it yet.
  - Discovery offers `COLLECT` when its definition exists. FarmPlot offers `PLANT` (SOIL, `can_plant()`), `WATER` (PLANTED/GROWING while thirsty) or `HARVEST` (READY with a crop, not harvesting), otherwise nothing. The probe fixture offers nothing (a valid empty list).
  - The tap path is unchanged: Player still calls `interact()`.
- **Intentionally deferred:** the verb for preparing soil (O-10); the cooldown isn't reflected in verbs; routing a UI-selected verb through Player's guarded path (INTERACT state, one-shot guard) arrives with the UI that needs it; several verbs at once per object; verb labels/UI.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - Verb checks: one `enum Verb` in the base, names from D-09, explicit unique values; nothing offered while unavailable; only offered verbs performed, via `interact()`; no subclass overrides the guarded functions; each object offers the verbs of its existing behaviour; Player/InputManager name no verb; no verb spelled as a string; no unknown `Verb.X`.
  - `sim_interaction.py`: FarmPlot's `interact()` and verb query are read from the GDScript and cross-checked state by state (same action, same guard); all 80 plot condition combinations; discovery available/unavailable; empty lists; changing verbs; the generic ask → choose → pass-back path.
  - Mutation-tested: 21 GDScript and 7 model mutations caught.
- **Runtime test:** none needed on its own (no behaviour change); covered by M02.1's checklist at the playtest gate.
- **Commit:** §15.

**M02.3 — Player faces the interactable on arrival** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** when the player reaches a tapped object (or taps one already in range), it turns to face it, then the existing interaction begins. Orientation only.
- **Audit:**
  - Facing lives in `_update_facing(direction, delta)`, in the existing physics step: `_facing_angle` is set from the *intended* direction (joystick/keyboard input or the navigation path direction, not velocity) when it's longer than 0.1, and the visual eases toward `_facing_angle` every frame (`lerp_angle`, `TURN_SPEED` 11). With no direction, the last facing is kept.
  - Range is entered in `_on_interaction_zone_area_entered` (only the current `_approach_target` interacts), or at once in `_on_interact_target_requested` when already in range. Both stop navigation and call `_interact_with()`, the single `interact()` call site.
  - During the final approach the player faces its path direction, which usually points roughly at the object but not exactly (the path ends at the nearest walkable point). An object already in range could be behind or beside it.
  - Nothing would fight a target facing: navigation is stopped before `_interact_with()`, so the next physics step has no direction and keeps the facing. Joystick/keyboard input still overrides it (takeover unchanged).
- **Files:** `scripts/player/player.gd`, `tools/check_project.py`, `tools/sims/sim_tap_movement.py`, docs.
- **Implementation:**
  - `_face_target(target)`: horizontal direction from the player to `target.global_position` (y ignored); if shorter than `FACE_TARGET_MIN_DISTANCE` (0.05 m) the facing is kept (no NaN, no spin); otherwise it sets `_facing_angle` with the same formula `_update_facing()` uses.
  - Called once in `_interact_with()`, after the spent/availability guards and before `_begin_interaction()` (INTERACT) and `interact()`. Generic: target position only, no type or verb.
  - The turn itself is the existing smooth ease (no snap). The interaction starts on the same frame, so the turn completes during its first moments (about 0.2 s).
  - No change to range, navigation, constants (one new facing threshold only), animation states, scenes, verbs or `interact_with_verb()`.
- **Known issue (recorded, not addressed):** the occasional stuck/spinning navigation belongs to a later movement-polish pass. This milestone doesn't touch navigation.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - 12 facing contracts: the order accept → face → INTERACT → `interact()`; the target position, horizontal, with a zero-distance guard; no movement direction, type, verb, snap or waiting in the facing; called only from `_interact_with()`; `_facing_angle` written only by `_ready`/`_update_facing`/`_face_target`; no target facing in the physics step; stop and retarget drop the approach target; arrival interacts only with the current target; no `_process` in Player.
  - Movement model: ordered face/interact events; far arrival, in range, behind/left/right, underfoot; cancel and replace never face the old target; walking faces the path; 2,000 random runs where every face is immediately followed by its interaction.
  - Mutation-tested: 15 GDScript mutations (all caught by `check_project.py`) and 6 model mutations caught.
- **Commit:** §15.

**M02.4 — Interaction feedback on tap + small-object tolerance** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** a recognised tap on an interactable gets immediate feedback on the object's existing indicator; small-object selection is audited and tuned.
- **Audit — feedback:**
  - The indicator (`DiscoveryIndicator`, `indicator_bob.gd`; one scene used by all 9 discoveries and the farm plots, tinted/scaled per use) is already generic. It has a `pulse()` acknowledgement (used by FarmPlot after actions) and a proximity reaction.
  - It was shown only by `set_highlighted()`, called when an object enters/leaves the 2.2 m InteractionZone. A tap on a distant object gave **no feedback until arrival** (delayed); a tap in range had no tap-specific acknowledgement. `update_proximity()` runs on the nearest object in range only.
  - So the indicator was sufficient; only its trigger/timing needed changing. No second mechanism needed.
- **Audit — selection:**
  - `_handle_tap`: (1) an exact ray hit on an available interactable wins; (2) otherwise the ground point, then a player tap (M01.4 stop); (3) otherwise `_interactable_near`: a 0.45 m sphere at the ground point, available candidates only, **ranked by distance to the object's centre**; (4) otherwise ground movement.
  - Shapes: discoveries are spheres of 0.18–0.2 m, farm plots cylinders of 0.55 m. At the default camera (11 m arm, FOV 50) a typical fingertip miss is roughly 0.3–0.45 m on the ground, so 0.45 m matches it.
  - Meadow spacing: the closest pairs are farm plots 1.70–2.3 m apart (0.6 m gaps), so their tolerance zones overlap (≈0.7% of simulated taps near objects fall in an overlap). The closest discoveries are 2.0 m apart (no overlap).
  - Risk found: centre ranking prefers a small object over a large one whose edge is nearer the tap (e.g. 5 cm off a plot's edge but a flower's centre closer). Equal sizes are unaffected. Query-order ties were possible.
- **Files:** `scripts/interactables/interactable.gd`, `scripts/player/player.gd`, `scripts/autoload/input_manager.gd`, `tools/check_project.py`, `tools/sims/sim_interaction.py`, docs. No scenes/resources.
- **Implementation — feedback:**
  - `Interactable.set_tap_selected(active)`: refuses unavailable objects; shows the same Indicator (visibility = in range OR tap-selected, one rule in `_refresh_indicator()`) with the existing `pulse()` (`TAP_ACK_PULSE` 0.35). `set_highlighted()` now feeds that same rule.
  - Player `_set_selected_target()`: releases the old selection and acknowledges the new. Called in `_on_interact_target_requested` at once (in range: before interacting; far: as the walk starts); released by `_stop_navigation()` (player tap, joystick/keyboard, mode change, target gone), `_start_navigation()` (retarget, ground tap) and at the start of `_interact_with()`. Re-tapping acknowledges again.
  - Generic: no object types, verbs or new UI/assets/sounds; InputManager untouched for feedback.
- **Implementation — selection:** tolerance **kept at 0.45 m** and generic. Near-miss candidates are now ranked by `_tap_distance()`: horizontal distance to the object's own collision shape (round shapes count their radius; others their centre), with ties broken by instance id. Exact hits still win; unavailable objects still never qualify; ground movement is still the fallback.
- **Known notes:**
  - A discovery's spawn glow ends by hiding its indicator (existing discovery behaviour, unchanged): a tap during that ~0.5 s respawn glow loses the highlight early. Left for a later polish pass.
  - The occasional stuck/spinning navigation is still left for the movement-polish pass.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - 18 feedback/selection contracts, including: tolerance and interaction range pinned to `ARCHITECTURE.md` (2.2 m in Player.tscn, `INTERACTION_RADIUS` and the docs); one indicator/pulse mechanism; `set_tap_selected` driven only by Player; immediate feedback, never at arrival; release on stop/start/interaction; exact → near → ground order; shape distance; deterministic ties; generic selection (no object kind or state).
  - A new rule pins the project's whole set of per-frame callbacks (13), so any new loop fails.
  - `sim_interaction.py`: the selection port (exact, off-centre, just outside, tolerance edge, between two, ties, unavailable, large vs small); 40,000 taps on the real Meadow layout (never a farther or unavailable object, order-independent); the feedback lifecycle (far, in range, arrival, cancel, retarget, ground tap, repeat, unavailable, 3,000 random runs).
  - Mutation-tested: 19 GDScript/scene mutations and 6 model mutations, all caught by the suite.
- **Commit:** §15.

**M02.5 — Remove the unused `interact_requested` path (A6)** `[~]` Implemented — covered by the combined playtest (no behaviour change)
- **Objective:** resolve A6 so there is exactly one way into interaction.
- **Audit:**
  - Declared: `signal interact_requested` in `input_manager.gd`.
  - Emitted: only by `InputManager.request_interact()` ("kept for non-touch input").
  - Callers of `request_interact()`: **none** — no script, scene connection, dynamic `call()`, or input action (the InputMap has only `move_*`; the Interact button was removed earlier, D-08).
  - Connected/listened: Player `_ready` → `_on_interact_requested()`, which interacted with the nearest in-range object via `_interact_with()` (so it never bypassed the guards, but it was a second entry that skipped the tap target and its M02.4 feedback).
  - Runtime path: unreachable. Removing it is safe; wiring it would need a new key/button (a new feature, against D-08) and would reintroduce a "nearest object" entry beside the tap target. (The old ARCHITECTURE note said nothing emitted it; in fact an emitter existed with no callers.)
- **Decision:** remove. No design decision needed (D-08 already covers it).
- **Files:** `scripts/autoload/input_manager.gd`, `scripts/player/player.gd`, `tools/check_project.py`, docs.
- **Implementation:** removed the signal, `request_interact()`, the Player connection and `_on_interact_requested()`. `_find_nearest_interactable()` stays (it drives the proximity reaction); its comment no longer mentions interaction. The tap path is untouched.
- **Verification (in code):**
  - `tools/run_all.sh` passes (all simulations included).
  - New checks: the removed names never return in scripts, scenes or `project.godot`; InputManager has exactly one interaction request signal (`interact_target_requested`), emitted by `_handle_tap` and connected in Player `_ready`; `_interact_with()` is entered only from `_on_interact_target_requested` and `_on_interaction_zone_area_entered`; one-shot protection (refuse spent; register one-shot objects before interacting) is now checked directly.
  - Mutation-tested: 18 GDScript mutations and 1 model mutation caught (restoring the dead path in full, just the signal, or a nearest-object entry under a new name; removing the target-request connection or emit; a second `interact()` call site; bypassing availability or one-shot protection, registration after interacting; interacting before facing; removing the INTERACT wrap; breaking the verb API; removing tap feedback; a new per-frame loop; a timer; a numeric mask).
- **Commit:** §15.

**M02.6 — Placeholder Inspect / Open / Read interactables (architecture proof)** `[~]` Implemented and verified in code — an architecture proof, **not** player-facing gameplay
- **Objective:** prove new interactable types work through the generic architecture with no Player change.
- **Audit:**
  - Player and InputManager reference no concrete type or verb (one code comment mentions FarmPlot) — they use only the `Interactable` contract: availability, `interact()`, highlight/proximity/tap selection, `remove_on_harvest`, and the target's position.
  - `Verb` held only COLLECT, PLANT, WATER, HARVEST. INSPECT, OPEN and READ are D-09 verbs that M02.2 deferred "until the behaviours that need them" — these fixtures are those behaviours. No other verb is needed.
  - Fixture infrastructure already existed: `tools/fixtures/` (ignored by Godot through `tools/.gdignore`; analysed by the toolkit) with the M02.1 probe.
- **Player/InputManager:** **no change needed and none made** — byte-for-byte identical (SHA-1 `45728f0…` / `4273df8…` before and after).
- **Files:** `scripts/interactables/interactable.gd` (enum only), new `tools/fixtures/inspect_fixture.gd`, `open_fixture.gd`, `read_fixture.gd`, `tools/check_project.py`, `tools/sims/sim_interaction.py`, docs.
- **Implementation:**
  - `Verb` gains `INSPECT = 5, OPEN = 6, READ = 7` (appended; existing values unchanged).
  - Three fixtures, each `extends Interactable`, no `class_name`, persistent, availability through `set_available()` → `monitorable`, deterministic record (counters, `last_action`), no UI/assets/signals/globals:
    - inspect: offers INSPECT; each interaction counts.
    - open: offers OPEN while closed, nothing once open (a state-following verb list).
    - read: **multi-verb** — offers INSPECT and READ at once; a tap (`interact()`) reads; `interact_with_verb(INSPECT)` inspects through the `_perform_interaction_verb()` override.
  - Not placed in any scene; no game code can reference them (checked).
- **Verification (in code):**
  - `tools/run_all.sh` passes; the GDScript analyzer compiles the fixtures against the real contract.
  - New checks: expected verbs per fixture; every `Verb` member is offered by some object or fixture (no speculative verbs); fixtures extend `Interactable`, have no `class_name`, switch availability only via `monitorable`, never override the guarded verb functions, never call `interact()` or reach into Player/InputManager; the multi-verb fixture dispatches the selected verb; Player/InputManager name no fixture or INSPECT/OPEN/READ and use no reflection (`has_method`, `get_script`, `call`, `get`/`get_meta` on objects); game code never loads a fixture; the per-frame baseline covers fixtures.
  - `sim_interaction.py`: the three fixtures, a discovery and a farm plot through one Player path (identical steps); repeated interaction; open → nothing more; unavailable and re-enabled; the multi-verb dispatch (read from the fixture's source).
  - Mutation-tested: 23 GDScript and 6 model mutations caught.
- **Runtime:** none — the fixtures are never loaded by Godot. The plan's "Godot: tap each fixture" would need a scene placing them; that is not done here (not needed for the proof, and out of scope).
- **Commit:** §15.

### PHASE 03 — CAMERA / WORLD SHELL
Goal: persistent Player/Camera/HUD with swappable areas.

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M03.1 | Persistent shell: move Player, Camera and HUD out of `Meadow.tscn` into `Main` (A1) | Meadow loads as a child area; everything works as before | Full Meadow walk-through | `[~]` |
| M03.2 | Area loader with named entry markers | An area can be unloaded/reloaded | Reload round-trip | `[~]` |
| M03.3 | Area-safe world state: registration by stable id survives unload (farm plots first) | Farm state intact after area reload | Plant → reload → state kept | `[~]` |
| M03.4 | Camera bounds per area | Camera never shows beyond the area | Walk the edges | `[~]` |
| M03.5 | Clamped pinch zoom (+ mouse wheel) | Zoom comfortable, no conflict with taps/joystick | Android: pinch vs tap | `[~]` |
| M03.6 | Place data out of code (place definitions replace the hard-coded list) (A5) | No place names/ids in scripts | — | `[~]` |

**M03.1 — Persistent Main scene (shell)** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** Main owns the persistent Player, Camera and HUD; the Meadow is world content only.
- **Audit:**
  - `scenes/Main.tscn` already existed and was already the startup scene (`run/main_scene`). It held `Meadow` and `HUD`. **HUD was already in Main**; **Player** and **FollowCamera** (plus `PlayerSpawn`) were children of `Meadow.tscn`.
  - The only structural dependency: `meadow.gd` used `$Player` and `$FollowCamera` to set the camera's target and position and to call `WorldSimulation.configure(player, light, environment)`.
  - No script uses `owner`, `%Unique` names, `current_scene`, root paths, `find_child` or `PlayerSpawn`. InputManager finds the player through `PLAYER_GROUP` and the camera through `get_viewport().get_camera_3d()` — both hierarchy-independent. Player's `get_parent().add_child()` (destination marker) works under Main (a Node3D). SaveManager/GameState/HUD hold no scene paths; HUD's `_ready` only connects autoload signals.
  - Navigation: NavigationRegion3D in the Meadow, navmesh baked at load from **static colliders** of the `navigation_source` group (the Meadow root). The Player (a CharacterBody3D) never contributed geometry; its NavigationAgent3D uses the same World3D map. No relocation needed.
  - One Camera3D in the project (FollowCamera). 12 autoloads, none scene-bound.
  - Tools: `sim_tap_movement.py` read the player spawn from Meadow's `Player` node.
- **Files:** `scenes/Main.tscn`, `scenes/world/Meadow.tscn`, `scripts/world/meadow.gd`, new `scripts/main.gd`, `tools/check_project.py`, `tools/sims/sim_tap_movement.py`, docs.
- **Implementation:**
  - `Main.tscn`: `Main` (script `main.gd`) → `Meadow` (at the origin), `Player` and `FollowCamera` (both at their old position (0, 0.2, 5) — identical world coordinates), `HUD`. Tree order keeps the old processing order (area, then Player, then camera).
  - `Meadow.tscn`: the Player and FollowCamera nodes and their two ext_resources removed; nothing else touched (`PlayerSpawn` kept as world content).
  - `main.gd`: once, in `_ready` (after all children): `follow_camera.target = player`, `follow_camera.global_position = player.global_position`, `area.attach_player(player)`.
  - `meadow.gd` (`class_name MeadowArea`): `_ready` bakes navigation; `attach_player(player)` configures the WorldSimulation. The configure call now runs at the end of the same ready pass (after Player, camera and HUD are ready) instead of in the Meadow's `_ready` — no frame passes in between, and nothing read it earlier.
  - **Player, InputManager, camera, HUD: byte-for-byte unchanged** (and now pinned).
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: startup scene is `Main.tscn`; in the fully expanded Main tree (822 nodes) exactly one Player, FollowCamera and HUD, each a direct child of Main; exactly one Camera3D (inside FollowCamera); no SubViewport; the Meadow instanced once at the origin; the expanded Meadow tree owns no Player/camera/HUD/joystick; `main.gd` wiring; `meadow.gd` gets the player only via `attach_player()`; navigation mesh settings, region placement, bake and the Player's agent pinned; the 12 autoloads pinned; **deliberate-change pins** (content hashes) for `player.gd`, `input_manager.gd`, `follow_camera.gd`, `FollowCamera.tscn`, `Player.tscn`, `HUD.tscn`. Existing `$`/NodePath checks cover `main.gd` and `meadow.gd`.
  - `sim_tap_movement.py` reads the spawn from `Main.tscn` (and checks the Meadow sits at the origin); geometry: spawn and 16 interactables clear of obstacles.
  - Mutation-tested: 29 GDScript/scene mutations and 3 model mutations caught.
- **Runtime:** no Godot executable in this environment, so no headless load — **the scene change is verified statically only**. PLAYTEST REQUIRED (M01.6 checklist, "M03.1 persistent shell").
- **Commit:** §15.

**M03.2 — Area loader with named entry markers** `[~]` Implemented — infrastructure only, runtime testing pending (M01.6 checklist)
- **Objective:** an area can be unloaded and reloaded into the persistent shell, entering at a named marker. Not player-accessible.
- **Audit (reported before changes):** no loading code existed (Main instanced the Meadow statically); one marker (`PlayerSpawn`, unscripted, unused); risks on unload: farm plot state lost (FarmManager captures only live plots; saved states are erased on registration) and the next autosave persists it — **M03.3**; `register_plot()` rejects a plot id held by a still-valid node, so the old area must be `free()`d, not `queue_free()`d, and the swap must be deferred; discovery respawns/one-time events/time of day live in the area and reset; landmarks/secrets are safe (ExplorationManager); Player references are guarded; the camera needs a snap.
- **Decisions (developer):** keep M03.2 narrow (no farm snapshot; M03.3 follows immediately, before any real transition); add a minimal public `Player.place_at(transform)`; trigger the runtime round-trip from the Godot remote debugger (no debug action or gameplay trigger).
- **Files:** `scripts/main.gd`, new `scripts/world/area_entry.gd`, `scenes/world/Meadow.tscn` (PlayerSpawn → AreaEntry `meadow_start`, moved to the boot position (0, 0.2, 5)), `scripts/player/player.gd` (`place_at()` only; pin updated deliberately), `tools/check_project.py`, new `tools/sims/sim_area_loader.py`, docs.
- **Implementation:**
  - `Main.load_area(scene, entry_id)` → deferred `_swap_area()`: cancel seed picker → `remove_child(old)` → `old.free()` → `add_child(new)` → `move_child(new, 0)` → `attach_player()` → `_find_entry()` (named, else lowest id, else stay) → `player.place_at()` → camera snap. Rejects a non-area scene.
  - `AreaEntry` (Marker3D, group `area_entry`, `entry_id`).
  - `Player.place_at(spot)`: `_stop_navigation()`, `velocity = 0`, position, facing from the spot's −Z (snapped).
  - Boot unchanged; no player-facing transition; no input action; FarmManager/FarmPlot/SaveManager/GameState untouched (now pinned).
- **Verification (in code):**
  - `tools/run_all.sh` passes (all 5 simulations).
  - New checks: AreaEntry script and group; entry ids lower_snake_case, non-empty, unique per area; the Meadow has an entry; `meadow_start` equals the boot position; `load_area()` only defers; `_swap_area()` order (no `queue_free`/`await`); `_find_entry()` scoped and deterministic; nothing calls the loader (scripts or scenes); input actions closed to `move_*`; `place_at()` minimal/generic (walk stopped, velocity zeroed, position, guarded facing; no area/Main/InputManager/interaction knowledge) and called only by Main; Main uses only `place_at()` and the player's transform; no script touches Player's private members; content pins for FarmManager, FarmPlot, SaveManager, GameState; Player pin updated deliberately.
  - `sim_area_loader.py`: swap order and rules read from source; one area after a swap; all 7 plots re-register (a `queue_free` or add-first order rejects them all — shown); deferred swap keeps the calling area alive through its callback; entries named/fallback/none, stray entries outside the area ignored; placement and camera snap; 2,000 random sequences.
  - Mutation-tested: 28 GDScript/scene/config mutations, all caught by `check_project.py` (15 also by the loader model); 4 of them re-run with the Player pin disabled to prove the `place_at()` content rules alone; 6 mutations of the model itself caught.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M03.2 area loader", on a throwaway save).
- **Commit:** §15.

**M03.3 — Farm plots survive an area reload** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** an area reload can never wipe farm state; farm plots only (discoveries, events and time of day are out of scope).
- **Audit:**
  - Save format: `farm.plots[plot_id]` = `FarmPlot.capture()` — `state`, `soil_memory`, and with a crop `crop`, `stage`, `needs_water`, `stage_time_left`, `thirsty_for`, `longest_thirst`, `soil`, `care`, `quality` (a paid mid-harvest captures as SOIL). `restore()` reads every field back. Unlocking is derived (starter/milestones), not saved.
  - Lifecycle before M03.3: boot — `SaveManager.load_game()` → `FarmManager.apply_save_data()` fills `_saved_plot_states`; each FarmPlot registers in `_ready` → restored → its entry **erased**; restored READY plots counted into `_ready_by_crop`/garden interest. Autosave (discovery, plant, harvest, found seed, farm milestone, movement mode, app paused/closed) → `get_save_data()` = remaining saved states + captures of **live** plots only. Unload (M03.2) captured nothing: the plots' state existed nowhere, and the next autosave would have written fresh plots.
  - Minimum change: capture by id just before unload; restore on the next registration without recounting ready crops; include captured-but-unloaded states in saves.
- **Files:** `scripts/autoload/farm_manager.gd` (pin updated deliberately), `scripts/main.gd` (one call), `tools/check_project.py`, `tools/sims/sim_area_loader.py`, docs; `docs/DESIGN_DECISIONS.md` (open question O-11). FarmPlot, SaveManager, GameState and the save format unchanged.
- **Implementation:**
  - `FarmManager.release_plots_in(area)`: every registered plot inside the area → `_unloaded_plot_states[plot_id] = plot.capture()` and forgotten; stale (freed) references purged.
  - `Main._swap_area()` calls it after closing the seed picker and **before** `remove_child(old)`.
  - `register_plot()`: after tracking the plot, an `_unloaded_plot_states` entry is restored once (erased) and returns — **not recounted** (the crops never stopped existing, so ready counts and garden interest already include them; they also stay counted while their area is away). Boot-save path unchanged.
  - `get_save_data()` merges unloaded states (live captures win); `apply_save_data()` clears them.
  - Time does not pass for an unloaded plot (growth timer and thirst resume where they were) — the same rule as time away from the app; whether it should is open question **O-11**.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: the swap captures plots before removing the old area; `release_plots_in()` captures every plot of the area and drops old references; `register_plot()` tracks, then restores the captured state once, without recounting, before the boot path; saves include unloaded states; boot clears them; only these four functions touch them; Main never restores farm state itself; every farm field is captured and read back; content pins show discovery respawns, environmental events and time of day untouched.
  - `sim_area_loader.py` (farm section): capture/restore ported with the field list read from `farm_plot.gd`; empty / one / many / partial farms; reload once to three times; away in an area without plots with a save meanwhile; autosave right after a reload identical to before; ready counts unchanged; no duplicates, no old references; 1,500 random runs (with and without a boot save). The no-snapshot and snapshot-after-unload orders are shown to lose the farm.
  - Mutation-tested: 19 GDScript mutations caught by `check_project.py` (12 also re-run with the farm pins disabled — the content rules alone catch them) plus 7 model mutations.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M03.2/M03.3 area loader").
- **Commit:** §15.

**M03.4 — Camera bounds per area** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** each loaded area gives the persistent camera its own bounds; replacing an area replaces (or clears) them.
- **Audit:**
  - `FollowCamera` (Main-owned since M03.1): smooth exponential follow of the target + velocity look-ahead (≤ 1 m), FOV widening; SpringArm3D −42°, 11 m, FOV 50. **No bounds, no limits, no area knowledge.**
  - Meadow bounds were not represented anywhere as camera data; the Meadow's only extent is its ground: `PlaneMesh_ground` 64 × 64 and `BoxShape3D_ground` 64 × 0.2 × 64 at the origin (±32 m). No edge walls.
  - Camera references: `main.gd` (target, snap at start and after a swap); InputManager (`get_viewport().get_camera_3d()`, read-only); none in Player, HUD, Meadow.
  - Plan: "Camera never shows beyond the area — walk the edges". Keeping the whole view inside the Meadow would hold the camera ~9 m inside every edge (11 m arm, −42°, FOV 50) — not "visually equivalent". So bounds limit the camera's **focus** (the point it follows); the full-view reading is recorded as **O-12**.
- **Files:** new `scripts/world/area_camera_bounds.gd`; `scenes/world/Meadow.tscn` (a `CameraBounds` node, size 64 × 64 at the origin); `scripts/camera/follow_camera.gd` (bounds, clamp, snap; pin updated deliberately); `scripts/main.gd`; `tools/check_project.py`, new `tools/sims/sim_camera_bounds.py`, `tools/sims/sim_area_loader.py` (order list); docs; `docs/DESIGN_DECISIONS.md` (O-12).
- **Implementation:**
  - `AreaCameraBounds` (Node3D, group `area_camera_bounds`, `size: Vector2`, zero = none, `get_rect()` in X/Z centred on the node).
  - `FollowCamera`: `set_bounds(rect)`, `clear_bounds()`, `snap_to_target()` (onto the target, inside the bounds, look-ahead restarted); `_physics_process` clamps `target + look_ahead` before the unchanged smoothing. No area reference, no lookups, no sizes.
  - `Main._apply_camera_bounds()` (scoped to the current area): `set_bounds()` or `clear_bounds()`; called in `_ready` and in `_swap_area()` after the new area is added, attached and the player placed, followed by `snap_to_target()` (replaces the M03.1/M03.2 direct `global_position` snap).
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: AreaCameraBounds script/group/no default size; exactly one bounds node, in the area (never in Main); the Meadow's equals its ground plane (origin, unrotated, same size); the camera has no Meadow/area/lookup/hard-coded size; `_physics_process` clamps with stored bounds and never looks them up; the clamp keeps X in [min, max] and Z in [min, max]; snap clamps; only `set_bounds`/`clear_bounds` write bounds; Main applies or clears for the current area only, in `_ready` and `_swap_area` (after installation); the camera's follow/look-ahead/smoothing/FOV lines unchanged. Existing: one Camera3D under Main, Meadow owns none, Player/InputManager/farm pins.
  - `sim_camera_bounds.py`: parameters and order read from source; inside the Meadow the bounded camera equals the pre-M03.4 camera exactly; each of the four edges (focus stops at the edge; difference ≤ the 1 m look-ahead); a player beyond the edge; swaps to smaller/other bounds, to no bounds and back; old bounds never leak; 2,000 random swap runs; same target throughout; no look-ahead jump after a snap.
  - Mutation-tested: 23 GDScript/scene mutations plus 2 more camera-behaviour mutations (look-ahead threshold, FOV), all caught by `check_project.py` (the camera ones also with the camera pin disabled); 6 model mutations caught.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M03.4 camera bounds").
- **Commit:** §15.

**M03.5 — Clamped pinch zoom (+ mouse wheel)** `[~]` Implemented — runtime testing pending (M01.6 checklist)
- **Objective:** clamped camera zoom by two-finger pinch on mobile and the mouse wheel on desktop, one zoom path, no conflict with taps or the joystick.
- **Audit:**
  - Camera distance is the SpringArm3D's `spring_length = 11.0` (`FollowCamera.tscn`); FOV 50 is the speed-widening effect (±2). **No zoom, no range defined anywhere**; the plan gives none → provisional 7–15 m and a 1.1 wheel step, recorded as proposal **P-03**.
  - Touch: InputManager reads world touches in `_unhandled_input` and treats **every touch index as an independent tap candidate** — a pinch's still pivot finger (< 24 px, < 450 ms) would have tapped and walked the player. No `InputEventScreenDrag`, magnify or pan handling existed; Android sends no magnify gestures, so a pinch must be built from raw touches. The joystick consumes its own touches in the GUI (never unhandled).
  - Desktop: `emulate_touch_from_mouse=true` — clicks arrive as touch index 0; wheel events stay mouse buttons and were ignored.
  - No camera/zoom references in Main (besides wiring), Player, HUD or input actions; M03.4 bounds act on the focus, independent of distance.
- **Files:** `scripts/autoload/input_manager.gd` (touch tracking, pinch, wheel, multi-touch tap suppression — pin updated deliberately; tap routing unchanged and pinned by content), `scripts/camera/follow_camera.gd` (zoom API — pin updated deliberately), `scripts/main.gd` (one connection), `tools/check_project.py`, new `tools/sims/sim_camera_zoom.py`, docs; `docs/DESIGN_DECISIONS.md` (P-03).
- **Implementation:**
  - InputManager: `signal zoom_requested(factor)`; `_world_touches` (world fingers only); `_track_touch()` restarts the pinch on every finger change; `_track_pinch()` on drag emits `old / new` two-finger distance (exactly two fingers); with ≥ 2 world fingers all tap candidates are cleared (no finger of a pinch taps); the wheel emits `1/1.1` (up) or `1.1` (down) on press, before and separate from click/tap handling.
  - FollowCamera: `ZOOM_MIN_DISTANCE = 7.0`, `ZOOM_MAX_DISTANCE = 15.0`; `zoom_by(factor)` (rejects non-finite/≤ 0) → `set_zoom_distance()` = the only writer of `spring_length`, clamped; `get_zoom_distance()`. No input handling and no per-frame zoom in the camera; smoothing, look-ahead, FOV and bounds untouched.
  - Main: `InputManager.zoom_requested.connect(follow_camera.zoom_by)` once, in `_ready`.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: explicit limits around the scene's arm length; the clamp; `zoom_by` validation; one arm-length writer; no zoom per frame; the camera reads no input; only InputManager reads wheel/gesture events and emits `zoom_requested` (two sites), connected once by Main; FOV written only by the speed widening; pinch direction, two-finger rule, restart on finger change, tracked fingers only; two world fingers never tap; wheel on press, up = closer, never a tap; **InputManager's tap-routing functions pinned by content** (unchanged). Existing: one Camera3D under Main, M03.4 bounds rules, Player and farm pins, closed input-action list.
  - `sim_camera_zoom.py`: limits/between; repeated and limit-crossing pinch and wheel; hammering a limit; pinch → single finger; third finger; tap-to-move without zoom; joystick + world finger; wheel release; invalid factors; zoom after area reload; zoom at each M03.4 edge; 2,000 random input sequences (limits always held; taps only when the last finger lifts; a finger that was part of a pinch never taps; only two fingers zoom).
  - Mutation-tested: 29 GDScript/scene/config mutations caught by `check_project.py` (run with the InputManager and camera pins disabled, so the content rules alone catch them) and 7 model mutations.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M03.5 pinch zoom + mouse wheel").
- **Commit:** §15.

**M03.6 — Place data out of code (A5)** `[~]` Implemented and verified in code — runtime regression pending (M01.6 checklist; behaviour should be identical)
- **Objective:** place-specific values move from scripts into the existing data layer; runtime behaviour identical.
- **Audit:**
  - Data layer: `DiscoveryDefinition` (`data/discoveries/`, DiscoveryDatabase) and `CropDefinition` (`data/crops/`, FarmManager), both `.tres` resources loaded through `ResourceDirectory` (export-safe). Reused as the pattern — no new architecture.
  - Hard-coded place data found: `ExplorationManager.PLACES` (8 ids, display names, one arrival text — the Journal's ordered list and arrival names); `ExplorationManager.CURIOSITY_PAIRS` (place → discovery); the secret-location count `>= 4` (equal to the 4 SECRET_LOCATION landmarks in `Meadow.tscn`); `FarmManager.GARDEN_PLACE_ID = "quiet_farm"` (garden found; read by HUD and Journal); the garden's name "Quiet Garden" inside FarmManager's "in bloom" milestone text.
  - Already data: the landmarks' `location_id`s (scene), crops' found-seed places (`data/crops`).
  - Not place data (left unchanged): UI copy naming the Meadow as an area; exploration thresholds/bonuses.
- **Files:** new `scripts/world_simulation/place_definition.gd`; new `data/places/*.tres` (8, written from the old constants); `scripts/autoload/exploration_manager.gd`; `scripts/autoload/farm_manager.gd` (garden id and name only — pin updated deliberately; M03.3 persistence untouched); `scripts/ui/hud.gd`, `scripts/ui/journal_screen.gd` (one call each); `tools/check_project.py`; new `tools/sims/sim_places.py`; docs.
- **Implementation:** `PlaceDefinition` (`id`, `display_name`, `arrival_text`, `order`, `secret`, `garden`, `curiosity_discovery_id`); ExplorationManager `_load_places()` at startup (ordered by `order`), all place lookups from it, the "every secret found" threshold = the number of secret places, `get_garden_place_id()`; FarmManager/HUD/Journal ask ExplorationManager for the garden id; the milestone text uses the garden's display name ("The Quiet Garden is in bloom." — unchanged).
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: PlaceDefinition's exact fields; every place file valid (script, lower_snake id = file name, display name), unique orders, exactly one garden, curiosity discoveries exist; places ↔ area landmarks one to one with secret flags matching landmark kinds; crops' found-seed places exist; ExplorationManager loads `data/places/` via ResourceDirectory, sorted, at startup; the secret threshold and curiosity come from data; FarmManager recognises the garden by the data flag; **no place id, display name or arrival text as a string in any script, and `PLACES`/`CURIOSITY_PAIRS`/`GARDEN_PLACE_ID`/a numeric secret threshold can't return.**
  - `sim_places.py`: the data-driven port reproduces the pre-M03.6 constants exactly — list and order, names, arrival texts, unknown-id fallback, garden, secret count — and 3,000 random sessions give identical events and points (landmarks, secrets, curiosity bonus, every-secret bonus, garden found).
  - Mutation-tested: 25 code/data/scene mutations caught by `check_project.py` (the three FarmManager ones also with the farm pin disabled) and 5 parity/model mutations caught by the simulation.
- **Runtime:** no Godot executable here — static and model only; the quick regression is in the M01.6 checklist ("M03.6 place data").
- **Commit:** §15.

### PHASE 04 — INVENTORY
Goal: one universal item model.

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M04.0 | Top-level save version + migration hook (P-01 → D-17) | Old saves load; version recorded | Relaunch with an old save | `[~]` |
| M04.1 | Item definitions + item store (fields limited to what today's items need; saving moves to M04.2, when the store first holds items) | Items defined as data; store rules verified | Project opens; farm loop unchanged | `[~]` |
| M04.2 | Seeds and harvests become items; migrate from FarmManager (A3); the store's save section + migration 1 → 2 (D-17); O-13 → D-18 (quality is an attribute) | Farming loop unchanged; seed invariant holds; old farm saves migrate | Full farm loop | `[~]` |
| M04.3 | Inventory autoload (O-14 → D-19); discoveries grant collectible items | Collect → item | Tap a collectible | `[~]` |
| M04.4 | Seed picker and basket become filtered views of the Inventory (`Inventory.get_view`) | Screens keep no counts; display unchanged | Android: picker + basket as before | `[~]` |
| M04.5 | Inventory screen: one read-only screen listing all held items by category — Seeds, Produce (quality split), Collectibles; picker and basket unchanged | One inventory screen | Android: readability | `[~]` |

**M04.0 — Save versioning (P-01)** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M04.0 save versioning")
- **Objective:** an explicit save schema version, deterministic validation, safe handling of newer saves and a migration path, before M04.2 changes save keys; M03.3 farm persistence unchanged.
- **Audit (before):**
  - One writer/reader, `SaveManager` → `user://save.json`: `points`, `discovered_ids`, `journal_entries`, `daily_discovery`, `farm`, `settings`. No top-level version; only `farm.version = 1`, written by FarmManager and never read.
  - Autosave (GameState): discovery, plant, harvest, found seed, farm milestone, movement-mode change, app paused/closed; load once at boot.
  - Missing sections defaulted, extra keys ignored; a corrupted file ignored and later overwritten. **Risks:** a section of the wrong type reached a system's typed `apply` (script error part-way through a load); a save from a newer build loaded partially and the next autosave dropped what the older build didn't know.
  - Not saved (unchanged): exploration progress (P-02), time of day, player position, camera zoom, respawns, events.
- **Files:** `scripts/autoload/save_manager.gd` (pin updated deliberately); `tools/check_project.py`; new `tools/sims/sim_save_versioning.py`; docs. Nothing else.
- **Implementation:** `SAVE_VERSION := 1` and `save_version` written first in every save; `read_version()` (absent → 0 = a pre-M04.0 save; not a whole number ≥ 0 → malformed, ignored like a corrupted file); a newer version is not loaded and sets `_saving_blocked` so the session never overwrites it; `_migrate()` walks one `match` step per version on a copy (step 0 = pre-M04.0: nothing to rewrite) and rejects a missing step; `SECTION_TYPES` + `_valid_sections()` pass only correctly typed sections to the systems (a wrong type falls back to that section's default). The six apply calls and `farm` (incl. M03.3 plot states) are unchanged. M04.2 adds the first real step (1 → 2).
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: integer `SAVE_VERSION` ≥ 1 and the `save_version` key; `save_game()` refuses while blocked and always writes the version; `load_game()` order (parse → dictionary → version → malformed → newer, blocking saves → migrate → validate → apply) with nothing applied from the unvalidated data and nothing applied for a newer save; `read_version()` rules; exactly one migration step per older version, step 0 changes nothing, unknown step rejected, stamped copy; the six pre-M04.0 sections keep their types and are written, type-checked and read back as one set; `_valid_sections()` passes only listed types; no other script does file/JSON/`user://` persistence or touches SaveManager internals.
  - `sim_save_versioning.py` (a port using Godot's float-only JSON numbers and typed system applies): current save round-trips identically (farm plots included); a pre-M04.0 save loads identically and is stamped on its next save; newer saves are neither loaded nor overwritten; malformed versions/files ignored; wrongly typed sections defaulted without affecting the others; migration dispatch in order, a missing step rejects; 3,000 random/garbage saves never reach a system with a wrong type, and loading is deterministic.
  - Mutation-tested: 42 GDScript mutations (missing/wrong version, newer save accepted/applied/overwritten, malformed version/file accepted, migration skipped/missing/unknown/unstamped/dropping `farm`, validation removed or bypassed, M03.3 `farm` section dropped or retyped, second file writers, reaching into SaveManager) all caught by `check_project.py` with the SaveManager pin removed; 7 model mutations caught by the simulation; one allowed control (another script calling `save_game()`) correctly passes.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M04.0 save versioning").
- **Commit:** §15.

**M04.1 — Item definitions + item store** `[~]` Implemented and verified in code — runtime check pending (M01.6 checklist, "M04.1 items")
- **Objective:** the data/runtime foundation of the inventory: items as data, one small store with safe counts. No UI, no gameplay change, no save change.
- **Audit:**
  - Data layer: `CropDefinition`, `DiscoveryDefinition`, `PlaceDefinition` — `.tres` in `data/<kind>/`, loaded through `ResourceDirectory` (export-safe); reused as the pattern.
  - Item-like state today lives only in FarmManager: `_seeds` (crop id → count: starting seeds, −1 per planting — refused at 0, +1 per harvest, +1 per found seed once ever), `_produce` (the basket: crop id → [plain, good, fine]), saved as `farm.seeds` / `farm.basket`; `found_seeds` / `grown` are farm *progress*, not holdings. Read by HUD (seed left after planting, basket button), SeedPicker (counts), BasketScreen and Journal (seed and basket summaries) — all through FarmManager getters; no script writes these counts but FarmManager.
  - Discoveries are knowledge (ids, Journal), not items; PointsManager is a score, not an item. No inventory, no item ids in any script, no item dictionaries elsewhere.
  - Farm state vs player holdings: seeds in hand and the basket are the player's holdings (move to the store in M04.2); crops in the ground, plot states, found-seed origins, grown crops, milestones and counts stay farm state in FarmManager.
- **Design (fields justified by today's items only):** `ItemDefinition` = `id` (lower_snake = file name), `display_name`, `category` (`seed` / `produce` — the two kinds of item that exist), `crop_id` (M04.2 maps crops to their seed and produce items). Not added: glyph, colour and value (a crop's items read them from the `CropDefinition`), element id (no element system yet, Phase 11), coin value (Phase 05), stackable / max stack (no current design caps anything; the seed invariant already bounds seeds). 8 files: one seed and one produce item per crop (`<crop>_seed`, `<crop>`).
- **Item Store:** `ItemStore` (RefCounted, not an autoload — no `project.godot` change): `load_definitions()` (data/items via ResourceDirectory), `_init(definitions)`, `is_valid_item`, `get_definition`, `get_quantity`, `has(id, amount)`, `add(id, amount)`, `remove(id, amount)` (all or nothing), `get_quantities()` (a copy). Only `add`/`remove` change counts; both refuse unknown ids and amounts below 1; counts never go negative; an emptied item is removed.
- **Not changed:** FarmManager (still owns seeds and basket), SaveManager (no new section, `SAVE_VERSION` stays 1 — nothing holds items yet, so there is nothing to save; M04.2 adds the section, the bump and the 1 → 2 migration together), all UI, scenes, Player, InputManager, camera, Main, FarmPlot, DiscoveryManager, GameState, `project.godot`, export settings.
- **Files:** new `scripts/items/item_definition.gd`, `scripts/items/item_store.gd`, `data/items/*.tres` (8), `tools/sims/sim_items.py`; `tools/check_project.py`; docs.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: ItemDefinition's exact fields and categories; every item file valid (ItemDefinition, lower_snake id = file name, display name, known category, existing crop), exactly one seed and one produce item per crop; the store loads data/items through ResourceDirectory and skips unusable files; its API and state are exactly as above; only `add`/`remove` write counts and only `_init` writes definitions; the guard and write lines of `add`/`remove` (no cap, all or nothing, no negatives); reads and the copy; no other script reaches into a store, loads item data or spells an item id or name. Existing: FarmManager / SaveManager / GameState / FarmPlot pins, the autoload list, the save-section contracts.
  - `sim_items.py`: add, remove, insufficient (nothing taken), zero/negative amounts, unknown ids, no stack limit, copies, 1,000 repeated pairs, 20,000 random operations against a reference ledger; parity: FarmManager's seed rules replayed through the crops' seed items give the same counts and keep the seed invariant over 3,000 random farm sessions, and basket totals match the produce items.
  - Mutation-tested: 44 code/data/config mutations caught by `check_project.py` (two with the FarmManager/SaveManager pins removed, so the item rules alone catch them) and 6 model mutations caught by the simulation.
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M04.1 items").
- **Commit:** §15.


**M04.2 — Seeds and harvests become items** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M04.2 seeds and basket as items")
- **Objective:** one source of truth for what the player holds: seeds and harvested produce are items in the ItemStore; FarmManager keeps the farm rules and farm state; old saves migrate; the farming loop is unchanged.
- **Audit — produce quality (O-13):**
  - Decided once per crop when it ripens: `FarmPlot` reports soil (rotation, rated at planting) and care (longest thirst vs the crop's tolerance); `FarmManager.combine_quality()` → soil + care 4 = Fine, 2–3 = Good, 0–1 = Plain. Until then a plot reads Good.
  - Effects: harvest points (×0.75 / 1.0 / 1.5), the mature crop's size (0.9 / 1.0 / 1.1), the HUD harvest card ("Wild Carrot · Fine"), the `first_fine` milestone (which gates "garden in bloom"), the basket's per-quality counts (`_produce[crop] = [plain, good, fine]`, index clamped to 0–2), the Basket screen's split ("Good 3 · ✦ Fine 1"), the Journal ("×3 (1 Fine)") and its Fine hint (`get_produce_total(QUALITY_FINE) == 0`). Saved as `farm.basket`, loaded only for known crops with exactly 3 counts, negatives read as 0. Nothing consumes produce.
  - Readers of the basket all go through FarmManager (`get_produce_count/total`, `get_basket`); the only writer was `notify_crop_harvested`. Two stale comments say "this session" (the basket is saved) — left as they are.
  - **Finding:** quality is an attribute of a harvest, not an identity: one name per crop everywhere, one basket row per crop with a quality split, and quality only scales points/size. → Option A (one produce item per crop, a count per quality level) — D-18.
- **Audit — seeds:** starting seeds set for every crop at startup; planting refused at 0 and the seed taken only after the plot planted; one seed back per harvest; each found seed once ever (`found_seeds` saved); on load a crop missing from `farm.seeds` got its starting seeds; SeedPicker, HUD and Journal read `get_seed_count()` only. Invariant: seeds in hand + crops in the ground = starting seeds + seeds found.
- **Design:** `ItemDefinition.quality_levels` (1 = none; produce 3 = FarmManager's scale, checked); the store keeps one count per level (`add/remove(id, amount, quality)`, `get_quantity(id, quality = -1 → all)`), `get_save_data()` / `apply_save_data()` (malformed entries dropped with a warning). FarmManager's `_seeds` and `_produce` are gone; its getters (`get_seed_count`, `get_produce_count/total`, `get_basket`) forward to the store, so SeedPicker, HUD, Journal and Basket screen are unchanged. FarmManager holds the player's store (it is the only system holding items; a dedicated owner needs an autoload → `project.godot`, out of scope — O-14). Starting seeds are given once ever and recorded (`starter_seeds`), which keeps "a crop the save hasn't seen gets its starting seeds" exact.
- **Save (D-17):** `SAVE_VERSION` 2; new section `"items": {item_id: [count per quality level]}`; farm drops `seeds` / `basket`, gains `starter_seeds`. Step 1 → 2 (`_move_holdings_to_items`): `farm.seeds[crop] = n` → `items[<crop's seed item>] = [n]`; `farm.basket[crop] = [p, g, f]` → `items[<crop's produce item>] = [p, g, f]`; `farm.starter_seeds` = the crops `farm.seeds` listed; entries for crops without items dropped with a warning; no other section or farm field touched. Load: the items section is applied by FarmManager together with the farm (an empty farm = a fresh farm, as before).
- **Files:** `scripts/items/item_definition.gd`, `scripts/items/item_store.gd`, `data/items/*.tres` (produce: `quality_levels = 3`), `scripts/autoload/farm_manager.gd` and `scripts/autoload/save_manager.gd` (pins updated deliberately), `tools/check_project.py`, `tools/sims/sim_items.py`, `tools/sims/sim_save_versioning.py`, `tools/sims/sim_persistence.py`, docs. UI, FarmPlot, GameState, scenes, Player, InputManager, camera, Main, discovery code, `project.godot` untouched.
- **Known differences (malformed saves only):** a seed count that isn't a number (old: coerced by `int()`, or a script error) is now dropped with a warning; a hand-edited save whose farm is empty but whose items aren't loads a fresh farm (as an empty farm always did).
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: `quality_levels` per item (produce = the quality scale, seeds 1); the store's API, writers (`add`/`remove`/`apply_save_data`), per-quality guards, all-or-nothing removal, copies, and load validation that never drops silently; FarmManager has no seed/basket state besides the store and id maps, creates the store once and never hands it out, changes it only in the seed/basket rule functions (exact call map), reads counts from it, keeps the seed rules (refuse at 0, take after planting, one back per harvest, found once, starting once) and the harvest's clamped quality; quality rule functions pinned by body hash; farm save without seeds/basket, with `starter_seeds`; migration step 1 exists, moves every seed and basket row as-is, records `starter_seeds`, warns on drops, writes only `items`, erases only `seeds`/`basket`; the items section saved and loaded; only SaveManager reads/loads the player's items; no other script creates a store.
  - `sim_items.py`: store rules per quality + 20,000 random operations; old (pre-M04.2) vs new farm parity over 3,000 random sessions (seed counts, per-quality produce, basket rows, found seeds, invariant); save cases 1–12 (fresh, v1 with seeds / basket / both / empty seeds / empty basket / all qualities / many crops / malformed, repeated load–save, migration then autosave, unrelated sections and farm fields incl. plots unchanged), v0 and farm-less saves, a crop added later, malformed v2 items; 2,000 random v1 saves load to the same farm as the old code loaded them and stay stable. `sim_save_versioning.py` and `sim_persistence.py` updated to the v2 layout.
  - Mutation-tested with the FarmManager and SaveManager content pins **removed**: 62 code/data/config mutations (duplicate seed/basket state, the store handed out or recreated, counts not read from the store, every seed rule, quality dropped/unclamped/collapsed, quality rules and constants, farm save still holding seeds or missing `starter_seeds`, no or wrong 1 → 2 step, seeds/basket not moved or kept twice, silent drops, other sections or farm fields touched, items not saved/loaded/type-checked, store validation and copies, outside access) — all caught by `check_project.py`'s contracts; 13 model mutations caught by the simulations (one gap found and closed: the quality constants, and `sim_persistence` now checks the basket survives a relaunch).
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M04.2 seeds and basket as items").
- **Commit:** §15.


**M04.3 — Inventory autoload + discovery item rewards** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M04.3 inventory + collectibles")
- **Objective:** resolve O-14 (one owner for the player's items), then let collecting discoveries grant items — data-driven, smallest change, farming behaviour unchanged.
- **Audit:**
  - Collection: `DiscoveryInteractable` → `DiscoveryManager.discover(id)` (its only caller) → points, then `discovery_made` (first time ever) or `discovery_repeated`. All 9 discoveries are picked up (harvestable, respawning except the Ancient Seed). Listeners: Journal, Collection, Daily, Exploration, FarmManager (found seeds, both signals), HUD cards, GameState (autosave on `discovery_made` only).
  - Items: only crop seeds/produce, in FarmManager's store (M04.2). `ItemDefinition` had no link to a discovery. Nothing shows items yet (M04.4).
  - Autoload order: an Inventory must connect to DiscoveryManager (so after it), serve FarmManager's starting seeds in its `_ready` (so before it) and be filled before GameState's autosave for a first discovery (before GameState; signal handlers run in connection order).
  - Save: M04.2's `items` shape fits collectibles unchanged; but an M04.2 build loading a save with collectibles would drop them and overwrite — D-17 → bump.
- **Design:** new autoload `Inventory` (a Node holding the one `ItemStore`, forwarding its methods, never handing it out) between DailyDiscoveryManager and FarmManager — `project.godot` changed for this, deliberately (D-19). `ItemDefinition` gains `discovery_id` and the category `collectible`; 9 collectible items, one per discovery, named as the discovery (checked). Inventory connects `discovery_made` and `discovery_repeated` and adds one collectible per collection (none if the discovery has no collectible). FarmManager: no store of its own; its rules call `Inventory.add/remove/get_quantity` (same call sites); `apply_save_data(farm)` only — for an empty farm section, seeds in hand are reset to the starting seeds (`_start_fresh_seeds`), as a fresh farm always had. No UI change; no new autosave point (a repeat collection's item is saved by the next autosave or app pause, like its points).
- **Save:** `SAVE_VERSION` 3; step 2 → 3 rewrites nothing. `items` is written from and loaded into `Inventory`, before `FarmManager.apply_save_data(farm)`.
- **Known differences:** a hand-edited/corrupted save with an empty farm but items now keeps its produce and collectibles (seeds still reset to the starting seeds); M04.2 ignored its items entirely.
- **Files:** new `scripts/autoload/inventory.gd`, `data/items/<discovery>.tres` (9); `project.godot` (autoload line only); `scripts/items/item_definition.gd`; `scripts/autoload/farm_manager.gd`, `scripts/autoload/save_manager.gd` (pins updated deliberately); `tools/check_project.py`; `tools/sims/sim_items.py`, `tools/sims/sim_save_versioning.py`; docs. DiscoveryManager, DiscoveryInteractable, UI, FarmPlot, GameState, Player, InputManager, camera, Main, scenes, export settings untouched.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: the autoload list with Inventory between DiscoveryManager and FarmManager/GameState; Inventory is a plain Node with a fixed API, one store created in `_ready`, never handed out, every method a one-line forward, the store changed only by those forwards and the reward; the reward map from `collectible` items' `discovery_id`, both collection signals connected, exactly one item per collection; collectible items: existing discovery, no crop, the discovery's name, one level, at most one per discovery; seed/produce items name no discovery; no other script creates a store, changes the Inventory (only FarmManager's rules and the reward), or saves/loads items; FarmManager holds no store or copy, calls the Inventory only at the rule sites (exact map), fresh-farm seeds exactly the starting seeds; SaveManager step 2 → 3 rewrites nothing, items loaded before the farm.
  - `sim_items.py`: collectibles one per collection (first/repeat), none for a discovery without one, never touching seeds/basket, 1,000 random sessions interleaving collections and farming round-trip exactly; a v2 save loads identically through 2 → 3; empty-farm-with-items case; everything from M04.2 (store, old/new farm parity, save cases 1–12, 2,000 random v1 saves) still passes with the Inventory owner and v3. `sim_save_versioning.py` covers v3's steps.
  - Mutation-tested with the FarmManager and SaveManager pins **removed**: 40 code/data/config mutations (autoload missing or misordered, a second store or copy, the store handed out/recreated, forwards altered, outside writers/loaders, rewards on one signal only, two per collection, not data-driven, wrong category, map overwrite, extra side effects, collectible data invalid, FarmManager rewarding discoveries or mishandling a fresh farm, no bump, step 2 rewriting, wrong load order, items not saved/loaded) — all caught by `check_project.py`; 6 model mutations caught by `sim_items.py`.
- **Runtime:** no Godot executable here — static and model only. PLAYTEST REQUIRED (M01.6 checklist, "M04.3 inventory + collectibles").
- **Commit:** §15.


**M04.4 — Seed picker and basket as filtered views** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M04.4 filtered views")
- **Objective:** the seed picker and the Basket screen read the player's items as filtered views of the `Inventory` autoload — no item state of their own, nothing else changed.
- **Audit:**
  - SeedPicker: one card per *known* crop (`FarmManager.get_known_crops()`, farm progression — including crops with 0 seeds, shown disabled), count from `FarmManager.get_seed_count()`, soil note from FarmManager; refreshes on `FarmManager.seeds_changed`; plants through `FarmManager.choose_seed()`.
  - BasketScreen: rows from `FarmManager.get_basket()` (crop order = points then id: Wild Carrot, Meadow Herb, Golden Sunflower, Elderbloom — the reverse of the item files' order), quality split via `row.plain/good/fine`; refreshes on `FarmManager.produce_changed`.
  - Both already read the one store since M04.2 (FarmManager's getters forward to it) — no duplicated state existed; what was missing is a generic, category-filtered read of the Inventory. HUD (basket button, "seeds left") and Journal also use FarmManager's getters — out of this milestone's scope, unchanged.
  - Refresh timing: `seeds_changed` fires after a planting finished and the picker closed. Refreshing on every Inventory change instead would rebuild the picker (freeing the pressed card) inside that card's own `pressed` handler — kept on FarmManager's signals, which cover every seed/produce change (plant, harvest, found seed, load); a collectible never changes either screen.
  - Collectibles are still shown nowhere; the plan's "one inventory screen" is split out as M04.5.
- **Implementation:** `Inventory.get_view(category)` — one row per held item of that category, in data order, `{item, total, counts}` (a count per quality level), built fresh from the store on each call; Inventory keeps the item definitions list for it. SeedPicker: counts from `get_view("seed")` by crop (0 if none held). BasketScreen: `_basket_rows()` from `get_view("produce")` in `FarmManager.get_crops()` order; the split reads `row.counts`. FarmManager, HUD, Journal, scenes untouched.
- **Files:** `scripts/autoload/inventory.gd`, `scripts/ui/seed_picker.gd`, `scripts/ui/basket_screen.gd`, `tools/check_project.py`, `tools/sims/sim_items.py`, docs.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: `get_view()` exact and read-only (category filter, held only, every quality level, rows built fresh; the store changed only by the existing forwards/reward); the definitions list set once; SeedPicker and BasketScreen have no member state, read items only through `get_view()` (no FarmManager seed/basket getters, no `Inventory.get_quantity`), picker = known crops with seed-view counts, basket = produce view in crop order with the quality split; both keep their FarmManager refresh signals.
  - `sim_items.py`: picker cards/counts and basket rows/order/splits built from the view equal the old getters at every step of 2,000 random sessions with collectibles mixed in (41,748 comparisons), and after save/load.
  - Mutation-tested: 20 code mutations caught by `check_project.py`; 4 model mutations caught by the simulation.
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M04.4 filtered views").
- **Commit:** §15.


**M04.5 — Inventory screen** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M04.5 inventory screen")
- **Objective:** one screen showing everything the player holds, across categories, as a read-only view of the `Inventory` autoload — no second store, no counts in the UI; the seed picker, basket, farming rules and save untouched.
- **Audit:**
  - Categories in data: seed (4, one per crop), produce (4, three quality levels), collectible (9, one per discovery). `Inventory.get_view(category)` already gives held rows (data order, `{item, total, counts}`).
  - HUD screen pattern: a scene instanced in `HUD.tscn`, opened by a `ScreenButtons` button wired in `hud.gd` (`button.pressed.connect(screen.open)`); the parchment modal (dim, panel, header + ✕, scroll list), hidden by default, rebuilt in `open()`, ✕ hides. Seed picker and basket refresh on FarmManager's `seeds_changed` / `produce_changed` (after a planting finished — tap safety).
  - **Gap:** collectibles change (discovery reward, load) with no signal at all — a screen showing them could not refresh while open. The fix belongs in the one owner: `Inventory.items_changed`.
- **Architecture changes:**
  - `Inventory.items_changed` — emitted by the Inventory only, exactly after a real change: `add`/`remove` when they succeed, `apply_save_data`, a discovery reward that added. Only the Inventory screen listens; the picker and basket keep FarmManager's signals (unchanged).
  - `InventoryScreen` (`scenes/ui/InventoryScreen.tscn` = the Basket's modal with the title "Inventory"; `scripts/ui/inventory_screen.gd`): sections Seeds, Produce, Collectibles, in that order, each only if something is held; rows from `Inventory.get_view()` only — crop items in FarmManager's crop order with the crop's swatch, collectibles in data order; name `×total`; items with quality levels show the basket's split ("Good 3 · ✦ Fine 1"); "Nothing carried yet." when empty. No member state. Rebuilt on open and on `items_changed` while open.
  - HUD: an "🎒" Inventory button (always shown) between Basket and Movement opens it; `ScreenButtons` made taller for the sixth button (`HUD.tscn` pin updated deliberately).
- **Unchanged:** FarmManager, SaveManager (`SAVE_VERSION` 3, same `items`), ItemStore, item data, SeedPicker, BasketScreen, Journal, all other screens, Player, InputManager, camera, Main, `project.godot`.
- **Files:** `scripts/autoload/inventory.gd`, new `scripts/ui/inventory_screen.gd`, new `scenes/ui/InventoryScreen.tscn`, `scenes/ui/HUD.tscn`, `scripts/ui/hud.gd`, `tools/check_project.py`, `tools/sims/sim_items.py`, docs.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: `items_changed` declared by the Inventory and emitted exactly four times (add/remove after success, load, reward that added) and nowhere else; only the Inventory screen listens; the screen has no state, one section per item category (the section list = the categories in data), reads items only through `get_view()` (no FarmManager getters, no other Inventory reads), skips empty sections, crop order then data order, name/total rows, a quality split identical line-for-line to the basket's covering every level, refresh on open and on `items_changed` while open; the HUD button opens the one screen, which is instanced. Existing picker/basket contracts (FarmManager refresh signals, filtered views) still hold.
  - `sim_items.py`: the screen equals an independent render straight from the store at every step of 1,500 random sessions with collections (30,000+ renders) — all three categories, no zero rows, quality splits, collectible counts; its produce section = the basket, its seeds = the picker's counts; `items_changed` fires exactly when the items changed (farm operations, rewards, refused calls); save/reload shows the same screen; an empty inventory shows nothing.
  - Mutation-tested (FarmManager, SaveManager **and HUD.tscn** pins removed): 26 code/scene mutations caught by `check_project.py`; 7 model mutations caught by the simulation (two initially survived — the expected render shared the port's section list, and refused removes were never exercised — fixed by an independent expectation and direct emit checks).
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M04.5 inventory screen").
- **Commit:** §15.

### PHASE 05 — ECONOMY
Goal: an internal coin economy with repeat-reward protection.

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M05.1 | Wallet + append-only transaction ledger (saved) — `Wallet` autoload, D-20 | Every coin change has a ledger entry | Relaunch: empty wallet, no errors | `[~]` |
| M05.2 | Repeat-reward protection: persist exploration progress (P-02 → D-21); one-time-ever rewards (caps/diminishing returns on repeatable rewards → M05.3, rates are O-01) | Relaunch never re-awards | Relaunch test | `[~]` |
| M05.3 | Reward architecture: earn rules as data (D-22); never-respawning discoveries once-ever; caps on repeatable rewards deferred (O-01) | Rewards configurable without code; the Ancient Seed pays once ever | Relaunch after the Ancient Seed | `[~]` |
| M05.4 | Economy configuration (incl. redemption reference as unused config) — `EconomyConfig`, D-23 | No economy rate in gameplay code (only the frozen farm-quality multiplier) | — (nothing reads it; regression only) | `[~]` |
| M05.5 | Points ↔ coins relationship per O-02 → D-24: permanently independent | Decision implemented (separation enforced) | — (regression only) | `[~]` |
| M05.6 | Economy simulation in `tools/sims/` (`sim_economy.py`) | Points earn rates and abuse loops modelled; coin foundation verified at zero (coin earn/spend awaits O-01 / M06.2). | — (model only) | `[~]` |


**M05.1 — Wallet + ledger** `[~]` Implemented and verified in code — runtime check pending (M01.6 checklist, "M05.1 wallet")
- **Objective:** the foundation of the coin economy — one owner of the coin balance and an append-only, saved ledger of every change — with no earning, spending, prices or UI yet.
- **Audit:**
  - **Score, not currency:** Wriksha Points (`PointsManager`, one int, saved as `points`, shown in the HUD as "✿ N"). Earned by: every discovery collection (`DiscoveryManager`, the discovery's `points_value`), harvests (`FarmPlot`, quality-scaled), farm milestone bonuses (`FarmManager._reach`), exploration bonuses (5 sites in `ExplorationManager`), the daily discovery bonus. Never spent; `add_points` accepts any amount, including negative (unused); `set_points` only from SaveManager. Points feed no progression gate — they are a score.
  - **Currency:** none. No coin, wallet, balance or ledger anywhere; items have no value field (M04.1 deferred it to Phase 05); the Inventory holds items only.
  - Plan/decisions: coins are internal (D-10; the 1000 coins = ₹10 reference is future config, M05.4); the points ↔ coins relationship is open (O-02 → M05.5, blocked); earn rules M05.3; selling M06.2; repeat-reward protection M05.2.
  - *(Historical note added in M05.6 — this record reflects the state at M05.1. Since then: O-02 was closed by D-24 in M05.5 (points and coins permanently independent); M05.3's earn rules are points only; coin earning/spending waits for O-01 and M06.2.)*
  - So M05.1 must not turn PointsManager into the wallet or convert points: a separate owner, credited by nothing yet.
- **Decision (D-20):** a `Wallet` autoload (after Inventory, before SaveManager/GameState); the append-only ledger is the truth — the balance is its sum, never negative; only the ledger is saved.
- **Implementation:** `scripts/autoload/wallet.gd` — `get_balance()`, `can_afford(amount)`, `get_ledger()` (a copy, oldest first), `credit(amount, reason)` / `debit(amount, reason)` (refuse an amount below 1 or an empty reason with a warning; debit refuses more than the balance; a refused call records nothing), one private `_record()` that appends `{amount (signed), reason}`, moves the balance by exactly that and emits `balance_changed(balance)`; `get_save_data()` = `{"ledger": [...]}`; `apply_save_data()` replays the saved ledger from zero and keeps its longest valid prefix (whole, non-zero amounts with a reason, never below 0), warning about the rest. No caller credits or debits (M05.3 / M06.2 will).
- **Persistence (D-17):** new section `"wallet"` → `SAVE_VERSION` 4; step 3 → 4 rewrites nothing (an M04 save has no wallet and loads an empty one); an M04.5 build refuses a v4 save rather than dropping the ledger. `SECTION_TYPES` + save/load updated; every other section untouched.
- **Files:** new `scripts/autoload/wallet.gd`, `tools/sims/sim_wallet.py`; `project.godot` (one autoload line); `scripts/autoload/save_manager.gd` (pin updated deliberately); `tools/check_project.py`; `tools/sims/sim_items.py`, `tools/sims/sim_save_versioning.py` (v4); docs. PointsManager, every reward source, Inventory, FarmManager, UI, scenes untouched.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: the Wallet's exact API, state and signal; only `_record()` and a load write the balance/ledger and the ledger is only appended to; credit/debit guards and exact ±amount; `_record` = one entry + exact balance move + signal; load replays from zero, keeps the valid prefix, never negative; saved-entry validation; reads return copies; the save is the ledger only; no script credits/debits coins, reaches into the Wallet or saves/loads it (except SaveManager), or emits `balance_changed`; PointsManager/FarmManager know nothing of coins; the wallet section saved/loaded, step 3 → 4 a no-op; autoload order.
  - `sim_wallet.py`: empty start; credits, debits, refusals (insufficient, zero, negative, empty reason) recording nothing; 2,000 repeated transactions; ledger order = call order; balance = ledger sum, never negative, at every step; `get_ledger()` a copy; relaunch identical and stable; 14 malformed ledgers keep exactly their valid prefix; a v3 save → empty wallet, other sections untouched; 5,000 random sequences (77,000+ operations) equal a reference, deterministic, one signal per recorded change. `sim_save_versioning.py` round-trips a wallet ledger in the current save; `sim_items.py` unchanged in behaviour under v4.
  - Mutation-tested (SaveManager pin removed): 34 code/config mutations caught by `check_project.py`; 7 model mutations caught by `sim_wallet.py`.
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M05.1 wallet").
- **Commit:** §15.


**M05.2 — Repeat-reward protection** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M05.2 repeat rewards")
- **Objective:** one-time exploration progress survives a relaunch, so its one-time rewards are never paid again; repeatable rewards stay repeatable.
- **Audit — what was saved (v4):** points; first-ever discoveries (`discovered_ids` — `discovery_made` fires once ever); Journal entries; the daily discovery (`completed_date` — once per calendar day); farm milestones (+ their bonuses), found seeds (`found_seeds`, once ever), `garden_found`; items (collectibles per collection); the wallet (no coins flow).
- **Audit — what was lost on relaunch (ExplorationManager, all session-only):** `_reached_landmarks`, `_found_secret_locations`, `_all_secrets_bonus_awarded`, `_curiosity_bonus_given` (and the Journal's "Places" list built from them); also `_session_discovery_count`, `_awarded_thresholds`, the first/rare beats and the summary flag.
- **The exact repeat-reward problem:** after every relaunch, walking to the same places paid again — landmark +15 each (4), secret place +15 each (4), "Every Secret Found" +50, curiosity +20 (while its paired discovery is still undiscovered) — without limit, and the arrival cards replayed. Not a relaunch exploit: the discovery-count thresholds (3 → +20, 5 → +40) count *first-ever* discoveries, which are saved, so they are bounded by the 9 discoveries; first/rare beats and the summary pay nothing; repeat collection pays points and a collectible every time *by design* (M04.3) — its caps are rates (O-01) → M05.3.
- **Persistence design (D-21):** `ExplorationManager.get_save_data()` = `{landmarks, secrets, all_secrets_bonus, curiosity_bonus}`; `apply_save_data()` restores them at boot, **paying and announcing nothing**, keeping only known places of the right kind (landmark = non-secret, secret = secret), once each (the rest dropped with a warning); a bonus flag is unpaid only if absent (pre-M05.2) or saved `false` — anything malformed counts as paid. The once-ever checks already in `mark_landmark_reached` / `mark_secret_location_found` / `_maybe_award_curiosity_bonus` now hold across launches (the curiosity bonus becomes once ever instead of once per session). Session-only as before: thresholds, beats, summary. FarmManager needs nothing: `found_seeds` and `garden_found` were already saved.
- **Consequences:** an arrival card shows once ever; the Journal's Places list keeps what was visited; the session summary's "places explored" counts all places ever visited.
- **Save-version impact (D-17):** new section `exploration` → `SAVE_VERSION` 5; step 4 → 5 rewrites nothing — a v4 save has no record of places, so each place can pay once more after the update, then never. Points and exploration are written in the same file by every autosave, so they can never disagree.
- **Files:** `scripts/autoload/exploration_manager.gd`, `scripts/autoload/save_manager.gd` (pin updated deliberately), `tools/check_project.py`, new `tools/sims/sim_repeat_rewards.py`, `tools/sims/sim_save_versioning.py` / `sim_wallet.py` (v5), docs. DiscoveryManager, DailyDiscoveryManager, FarmManager, Inventory, Wallet, PointsManager, JournalScreen, HUD, landmarks, scenes, `project.godot` untouched.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: exploration pays points only at its 5 known sites; each once-ever reward is checked, recorded, then paid; its state is written only where it is paid and on load; the save shape; the load restores places of the right kind and both flags and pays/announces/notifies nothing; place validation; the flag rule (absent → unpaid, malformed → paid); session state stays unsaved; discovery collection stays repeatable (points at function level, every time; repeat signal); the `exploration` section saved/loaded, step 4 → 5 a no-op; only SaveManager saves/loads exploration.
  - `sim_repeat_rewards.py`: the pre-M05.2 model shown to re-pay after a relaunch; now nothing re-pays; loading pays nothing and load → save → load is stable; 1,500 players × 12 relaunches (with extra load/save cycles): every landmark, secret, every-secret and curiosity reward paid at most once, progress survives; the first session identical to the old behaviour; repeat collection still pays points + a collectible every time across relaunches; a fresh game starts empty; a v4 save starts empty and pays each reward at most once more; 3,000 malformed exploration states never re-pay a restored place or a flagged bonus. `sim_save_versioning.py` round-trips an exploration section.
  - Mutation-tested (SaveManager pin removed; ExplorationManager/DiscoveryManager unpinned): 30 code mutations caught by `check_project.py` (one initially survived — discovery points moved under "first time" — contract tightened); 8 model mutations caught by the simulation (one survived because the "all secrets found ⇒ paid" load rule was provably redundant — the rule was removed from code, contract and model rather than kept untested).
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M05.2 repeat rewards").
- **Commit:** §15.


**M05.3 — Reward rules as data + once-ever discoveries** `[~]` Implemented and verified in code — runtime testing pending (M01.6 checklist, "M05.3 rewards")
- **Decisions (developer, after the read-only audit):** D1 (a) repeat collection stays unlimited — no caps/diminishing returns (O-01 open); D2 (b) never-respawning discoveries become once-ever claims; D3 the harvest quality scale stays FarmManager's; D4 rules carry Wriksha Points only (no coins, no Wallet, O-02 open); D5 the daily discovery stays offline (no clock checks). Recorded as D-22.
- **Audit (summary):** 9 reward types — discovery collection (data, repeatable; relaunch respawns everything, incl. the never-respawning Ancient Seed = 100 points per launch), discovery-count thresholds (hard-coded `{3: 20, 5: 40}`, bounded), landmark/secret/every-secret/curiosity (hard-coded 15/15/50/20, once ever since M05.2), daily (hard-coded 25, once a day), harvest (crop data × FarmManager's quality scale), farm milestones (hard-coded 10/40/30/50, once ever). Once-ever discoveries by data (`respawn_seconds <= 0`): exactly `ancient_seed`, one spawn point (`AncientSeedSpawn`, Meadow).
- **Implementation:** `RewardRule` (`id`, `points`, `threshold`) + 11 files in `data/rewards/` holding exactly the old amounts; `RewardRules` (RefCounted: `points(id)` — 0 with a warning if unknown — and `thresholds()`), built in ExplorationManager, DailyDiscoveryManager and FarmManager; their bonus constants removed; the session summary shows at the highest threshold (5, as before); every signal announces the amount it paid; `DailyDiscoveryScreen` reads `get_bonus_points()`. Once-ever: `DiscoveryManager.is_claimed(id)` (never respawns and already in the saved `discovered_ids`) — `discover()` refuses it before recording or paying; `DiscoverySpawnPoint` doesn't spawn it (launch, relaunch, area reload); the daily picker skips it (the next discovery in order; every other day unchanged).
- **Save:** no change — `SAVE_VERSION` stays 5. The claim is the existing saved `discovered_ids`; a save that already found the Ancient Seed is already claimed.
- **Files:** new `scripts/rewards/reward_rule.gd`, `scripts/rewards/reward_rules.gd`, `data/rewards/*.tres` (11), `tools/sims/sim_rewards.py`; `scripts/autoload/exploration_manager.gd`, `scripts/autoload/daily_discovery_manager.gd`, `scripts/autoload/farm_manager.gd` (pin updated deliberately), `scripts/autoload/discovery_manager.gd`, `scripts/interactables/discovery_spawn_point.gd` (pin updated deliberately), `scripts/ui/daily_discovery_screen.gd`; `tools/check_project.py`; `tools/sims/sim_places.py`, `sim_repeat_rewards.py`; docs. SaveManager, PointsManager, Wallet, Inventory, FarmPlot, scenes, `project.godot` untouched.
- **Verification (in code):**
  - `tools/run_all.sh` passes.
  - New checks: RewardRule's exact fields; each rule file valid (lower_snake id = file name, whole points/threshold ≥ 0), unique thresholds; RewardRules read-only with its fixed API; every paid rule id exists and every flat rule is paid; no reward constant, literal points amount or `BONUS_POINTS` read anywhere; points paid only at the 9 known sites; thresholds and summary from data; signals carry the paid amount; daily bonus from data via the getter; `is_claimed()` exact; `discover()` refuses a claim before recording/paying; the spawn point skips a claim; the daily picker skips it; DiscoveryManager's only state is `discovered_ids`. Existing M05.2 order contracts updated to the data-driven lines; the harvest quality rules still pinned.
  - `sim_rewards.py`: the reward data equals the pre-M05.3 amounts (snapshot), thresholds and summary unchanged, rules ⇔ pay sites; the Ancient Seed pays once and never spawns or pays again over 40,000 relaunches/reloads of 2,000 players; respawning discoveries stay repeatable; a pre-M05.3 save that found it is already claimed; the daily target is never a claimed discovery and only those days move (to the next discovery). `sim_repeat_rewards.py` / `sim_places.py` read the reward data (and model the claim).
  - Mutation-tested (FarmManager and DiscoverySpawnPoint pins removed; the managers and DiscoveryManager are unpinned): 32 code/data mutations — 30 caught by `check_project.py`, the 2 data-amount changes caught by the parity snapshot (by design: amounts are data now); one gap found and closed (a second claim store in DiscoveryManager); 5 model mutations caught by the simulation.
- **Runtime:** no Godot executable here — static and model only (M01.6 checklist, "M05.3 rewards").
- **Commit:** §15.


**M05.4 — Economy configuration** `[~]` Implemented and verified in code — runtime regression pending (M01.6 checklist, "M05.4 economy config")
- **Decisions (developer, after the read-only audit):** E1 keep FarmManager's `QUALITY_POINT_SCALE [0.75, 1.0, 1.5]` where it is — a frozen farm-quality rule, not an economy rate; E2 the redemption reference as configuration only (1000 coins = 10 INR), read by no gameplay code, not wired to the Wallet, no points ↔ coins, no UI, no payments; E3 crop `points_value` unchanged, its role as crop display order documented; E4 `RewardRule`s stay separate in `data/rewards/`. Recorded as D-23.
- **Audit (summary):** after M05.3 every economy amount is data (11 reward rules, discovery and crop `points_value`) except the harvest quality multipliers; the redemption reference existed only in documents; no coin rates, prices or item values exist; UI shows only amounts passed to it; nothing in the save is affected.
- **Implementation:** `scripts/economy/economy_config.gd` — `EconomyConfig` (Resource) with exactly `redemption_reference_coins: int = 1000`, `redemption_reference_amount: int = 10`, `redemption_reference_currency: String = "INR"` and no logic; `data/economy/economy_config.tres` with exactly those values. No autoload, no consumer.
- **Save:** none — `SAVE_VERSION` stays 5 (static `res://` data).
- **Files:** new `scripts/economy/economy_config.gd`, `data/economy/economy_config.tres`, `tools/sims/sim_economy_config.py`; `tools/check_project.py`; docs. No game script, scene, data other than the new file, or `project.godot` changed.
- **Verification (in code):**
  - `tools/run_all.sh` passes (all 15 simulations).
  - New checks: EconomyConfig's exact three fields, defaults and no logic; exactly one `data/economy/` file with exactly 1000 / 10 / "INR"; no script (outside the config), scene, other data file or `project.godot` references EconomyConfig, its path, the redemption fields, "redemption", ₹ or INR; reward rules never reference it; no economy-rate constant (POINT/COIN/REWARD/BONUS/PRICE/COST/RATE/REDEMPTION/EXCHANGE) in gameplay code except FarmManager's `QUALITY_POINT_SCALE [0.75, 1.0, 1.5]`, used only by `get_harvest_points()` and nowhere outside FarmManager; no literal scaling of `points_value`. Existing: the M04.2 quality-rule contract (body hashes + constants), the Wallet and points contracts.
  - `sim_economy_config.py`: the reference is 1000 = 10 INR and read by nothing; an economy snapshot — 11 reward rules, 9 discovery and 4 crop `points_value`s, the quality scale and the full crop × quality harvest-points table — unchanged; crop order = points order (the E3 coupling).
  - Mutation-tested (FarmManager and SaveManager pins removed; FarmPlot's too for the multiplier-outside-FarmManager case): 27 code/data/config mutations caught by `check_project.py` — wrong coins/amount/currency, missing/extra fields, logic in the config, a second config, gameplay/UI/scene/Wallet/points references, an economy autoload, a reward rule referencing it, new rate constants, literal point scaling; the quality scale changed or moved and the harvest minimum removed are caught by the existing M04.2 farming contract; 3 model mutations caught by the snapshot.
- **Runtime:** nothing reads the configuration, so there is nothing new to see — a regression check only (M01.6, "M05.4 economy config").
- **Commit:** §15.


**M05.5 — Points and coins separation** `[~]` Implemented and verified in code — runtime regression pending (M01.6 checklist, "M05.5 points/coins")
- **Decision (developer, O-02 closed → D-24):** Wriksha Points and coins are permanently independent. Points stay the score (PointsManager), earned, saved and displayed exactly as before, never converted to/from or mirrored into coins; coins stay the Wallet's, with no current sources or sinks (balance 0); EconomyConfig stays an unread redemption reference, never a rate.
- **Audit:** O-02 appeared in DESIGN_DECISIONS (open list; D-20), the plan (§10 "Open", the M05.5 row, the M05.1 entry, §16) and ARCHITECTURE §10, plus comments in `wallet.gd`, `reward_rule.gd`, `economy_config.gd`; stale "coins do not exist" wording in O-02's note and the plan's status table. Code: the Wallet is used only by SaveManager (save/load); PointsManager by the 9 pay sites, the HUD and SaveManager; no bridge existed. Gaps: nothing stopped a direct write to `PointsManager.points`, a script touching both systems, a `points_changed`/`balance_changed` bridge, conversion-named logic, a Wallet referencing points, or a coins key in a reward file.
- **Implementation:** no gameplay change and no save change (`SAVE_VERSION` stays 5). Comment-only updates in `wallet.gd` and `reward_rule.gd` (their O-02 references were stale). New checker contracts; a new model simulation; documentation.
- **Files:** `scripts/autoload/wallet.gd`, `scripts/rewards/reward_rule.gd` (comments only), `tools/check_project.py`, new `tools/sims/sim_points_coins.py`, docs.
- **Verification (in code):**
  - `tools/run_all.sh` passes (16 simulations).
  - New checks: PointsManager's code never references the Wallet, coins, balance/ledger/credit/debit or the economy config, and its API/behaviour is pinned by body hashes (add/set/get, one `points` variable, the `points_changed` signal); the Wallet's code never references PointsManager or points; nobody but PointsManager writes `PointsManager.points`; no script except SaveManager touches both systems, and SaveManager never mixes them on one line; nobody listens to `balance_changed`, only the HUD to `points_changed`; no conversion/mirror/exchange-named logic anywhere; reward files carry only id/points/threshold. Existing: no Wallet credit/debit callers, RewardRule's fixed fields, EconomyConfig unread and rate constants banned, the 9-site points pay map.
  - `sim_points_coins.py`: points are paid only at the 9 audited sites and the Wallet is touched only by SaveManager's save/load (static); 2,000 random multi-launch players earn exactly the audited amounts (independent snapshot) while the wallet stays at 0 with an empty ledger; save/reload keeps both independently; 5,000 cross-mutations — points never move the wallet, the wallet never moves points.
  - Mutation-tested (FarmManager, SaveManager and FarmPlot pins removed; PointsManager/Wallet unpinned): 25 mutations — mirroring/bridges in PointsManager, Wallet, pay sites, save/load and the HUD, conversion helpers, signal bridges, direct points writes, exchange-rate constants, new/removed pay sites, coin fields in reward data, EconomyConfig as a rate — all caught by `check_project.py`; 4 model mutations caught by the simulation.
- **Runtime:** nothing changes in play — a regression check only (M01.6, "M05.5 points/coins").
- **Commit:** §15.


**M05.6 — Economy simulation** `[~]` Implemented (model only) — no runtime change
- **Scope (developer-approved after a read-only audit):** model the *current* economy only — every Wriksha Points source, bounded vs unbounded, natural repeat rates, the relaunch-respawn and daily-clock loops, harvest throughput, the save/autosave lifecycle, reload/relaunch, and the coin foundation at zero. No coin rates, prices, caps, sinks, conversion, coin UI, save fields, gameplay or GameState change; O-01 open and now M06.2's dependency; D-23 and D-24 authoritative.
- **Implementation:** `tools/sims/sim_economy.py`. (1) A source register built from the code — the 9 pay sites, their guards, what each saves — and the data (reward rules, discovery respawns, crop timings, plots). Each source is classified: once-ever (landmark, secret, every-secret, curiosity, farm milestones, the Ancient Seed), per-session bounded (discovery-count thresholds), per-day (daily), repeatable (the 8 respawning discoveries), rate-limited repeatable (harvest). A **regression snapshot** (explicitly not configuration) of classes, amounts, discovery points/respawns, crop points/cycles/starting seeds, plots, places, the quality scale and the harvest table fails on any unexpected change, missing or new source. (2) Bounded lifetime totals are computed; unbounded sources are quantified and expected (never a threshold — that would be O-01). (3) GameState's actual autosave triggers are read from the code and drive a crash/relaunch model. (4) The coin side must stay at zero.
- **Measurements (current data):** bounded lifetime totals — landmarks 60, secrets 60, every secret 50, curiosity 20, farm milestones 130, discovery thresholds at most 80, Ancient Seed 100 (500 in all). Unbounded, expected: the relaunch loop pays **187 points + 8 collectibles per relaunch** (every respawning discovery is back at launch); natural respawn farming ≈ **4,450 points/hour** (walking ignored); the daily clock loop pays **25 per clock change**; harvest throughput at most ≈ **16,285 points/hour** (upper bound: 7 plots, growth timers, seed caps wild carrot 3 / meadow herb 3 / golden sunflower 2 / elderbloom 1, best quality, tapping/walking ignored).
- **Save lifecycle (current behaviour, known limitation — unchanged):** autosaved at once: first-ever discoveries (and the threshold, daily and collectible paid with them), harvests, farm milestones, found seeds, plantings, movement-mode changes; waits for the next save (a later autosave or app pause/close): repeat discovery collections, landmarks, secret places, every-secret/curiosity, a daily bonus completed by a repeat collection. A crash before that save loses the points **together with** their claims — never one without the other — so nothing is paid twice. 3,000 random players with crashes and relaunches: no duplicate payment, reload stable.
- **Coins:** zero earn sources, zero spend sources (no `Wallet.credit/debit` caller anywhere; the Wallet touched only by SaveManager's save/load and doing nothing on its own); balance 0 and an empty ledger through every modelled loop.
- **Documentation corrected (stale since M05.3–M05.5):** O-01's "Needed by" → M06.2; D-20's wording (M05.3's earn rules are points only; M06.2 after O-01); the checker's coin-caller message; the M01.6 wallet line (M06.2); a historical note on the M05.1 record; this row's done-when; ARCHITECTURE §10 economy flows; the autosave gaps recorded as a known limitation.
- **Files:** new `tools/sims/sim_economy.py`; `tools/check_project.py` (message only); `tools/README.md`; docs. No game script, scene, data, `project.godot` or save change; `SAVE_VERSION` stays 5.
- **Verification:** `tools/run_all.sh` passes (17 simulations). Mutation-tested against the simulation alone (no content pin involved): 36 mutations — a missing pay site, an added pay site (new script or existing function), changed reward amounts/thresholds/discovery points, a new reward rule, landmark/secret/every-secret/curiosity/milestone/daily/threshold guards removed or unsaved, the Ancient Seed repeatable (claim removed or respawning data), a respawn class or rate change, harvest timers unsaved, faster growth, an extra plot, more starting seeds, the quality scale, a coin source, a coin sink, the Wallet ledger touched on load or on its own, an autosave trigger removed/added, no pause save, GameState loading before the reward systems, and model faults (reload duplication, claims not restored, wrong autosave assumptions, a crash keeping points but dropping claims) — all caught.
- **Runtime:** none required (model only); the known-limitation behaviour can optionally be observed (M01.6, "M05.6 economy lifecycle").
- **Commit:** §15.

### PHASE 06 — FARMING INTEGRATION
Goal: connect the existing farming to inventory, economy, saving and progression, then freeze it.

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M06.1 | Farming uses inventory items end to end | No seed/produce storage left in FarmManager | Farm loop on device | `[~]` (achieved by M04.2–M04.3; desktop farm loop verified; device pending) |
| M06.2 | Harvest/sell rewards through the economy (O-01 → D-25: coins only by selling produce) | Coins via ledger | Sell on device | `[~]` |
| M06.3 | UI surfaces and HUD for mobile (D-26): shared theme, top-anchored top bar, thumb-zone Basket/Inventory, Basket/Inventory/notification polish | Coherent landscape layout (built for the portrait canvas of the time; D-30 / M07.4 later locked landscape and superseded D-26's portrait canvas); touch targets ≥ 120 px; points and coins visually separate; no gameplay change | Landscape layout + touch on device (originally "portrait"; D-30) | `[~]` |
| M06.4 | Farm milestones through progression hooks *(was M06.3, renumbered by M06.3)* | One reward path | Milestone cards/unlocks as before on device | `[~]` |
| M06.5 | FarmManager reduced to farm rules/plots; farming frozen *(was M06.4)* | Responsibilities documented in ARCHITECTURE.md | — | `[x]` (docs + checker only; no game code changed) |

**M06.1 — Farming uses inventory items end to end** `[~]` Achieved in code by M04.2–M04.3; desktop farm loop verified (M06.2 runtime); device farm loop pending (M01.6)
- **Close-out (documentation only, approved after the post-M06.5 audit):** no farming code was changed for this record.
- **How the goal was met:** M04.2 moved the player's seeds and basket out of FarmManager into an `ItemStore` (save v2, `_move_holdings_to_items` migration); M04.3 made the `Inventory` autoload the one owner of every held item (save v3). FarmManager keeps only the seed/basket *rules* and reads/changes counts through `Inventory.get_quantity/add/remove`.
- **Evidence (static, enforced today):** `check_project.py` — FarmManager holds no store or seed/produce copy (`HOLDING_VARS`; no `ItemStore` beyond `load_definitions`/`crop_item_ids`); the Inventory is changed only at the rule sites (exact map: two adds per harvest, one per found seed, starting seeds once, one remove per planting, the fresh-farm reset); seed/produce counts read from the Inventory; the farm save holds no seeds or basket (`starter_seeds` only); the 1 → 2 migration contract; the M06.5 "farming frozen" API and save-key contracts. `sim_items.py` — old vs new farm parity over 3,000 sessions (seeds, per-quality basket, found seeds, seed invariant), the M04.2 move and v1 → v3 saves; `sim_persistence.py` — the seed invariant across launches.
- **Evidence (runtime, desktop):** the M06.2 rendered desktop run on Godot 4.7.2 played the full farm loop with item-based seeds and produce — 13 real harvests over three rounds (plant from the Inventory's seeds, water, harvest, one seed back, produce at Plain/Good/Fine into the Basket), then a SIGKILL and relaunch with the items intact.
- **Pending:** the farm loop on an Android device (M01.6) — the reason this stays `[~]`.

**M06.3 — UI surfaces and HUD for mobile** `[~]` Implemented and verified statically — runtime layout/touch check pending (M01.6 checklist, "M06.3 UI")
- **Decisions (developer, after a read-only audit; recorded as D-26):** this UI pass is M06.3 (the progression-hooks and FarmManager-reduction milestones become M06.4 and M06.5); the harvest card keeps its care note; Collection, Journal, Daily and the SeedPicker stay untouched (a later UI pass); 📚 📖 ⭐ 🕹 in the top bar, 🧺 🎒 bottom-right; static checks only — no rendered runs, builds or device tests in this milestone.
- **Audit — the tall-column HUD bug (pre-existing, seen in the M06.2 runtime run):** `TopBar` was a child of a full-screen `MarginContainer` with `size_flags_horizontal = 0` but the default vertical *fill*, so the bar stretched from the top margin to the bottom margin as a narrow translucent column and its HBox centred "✿ N · Discoveries" mid-screen, at any window size.
- **Implementation (presentation only):**
  - `scenes/ui/wriksha_theme.tres` (new): the shared theme — parchment/bark/leaf palette, default text 34 px, and the variations `HudPill`, `CoinChip`, `ChipLabel`, `PrimaryButton`, `SecondaryButton`, `HudButton`, `RowCard`, `SheetPanel`, `IconBadge`, `Caption`, `Header`, `Figure`, `CoinFigure`, `HudText`, `HudCaption`.
  - HUD (`HUD.tscn`, `hud.gd`): `TopArea` (top-wide, grows down) → `TopColumn` → `TopBar` (✿ `PointsPill`, discovery count, `MenuButtons` 📚 📖 ⭐ 🕹 at 120 px) and `NotificationRoot` beneath; `ScreenButtons` anchored bottom-right with 🧺 (still hidden until produce) and 🎒 at 144 px; containers ignore the mouse; `_apply_safe_area()` adds the display's safe area to a 24 px margin (re-applied on resize). Only node paths changed in the script; every signal connection and the 🧺 show/hide logic are as before.
  - Notification card (`DiscoveryNotification.tscn`, `discovery_notification.gd`): phone scale (640 / 520 px wide, height follows the text), five lines (title, name, optional note, amount, optional detail; empty lines hidden); `show_message()` gained optional `detail_text` / `note_text`, existing callers unchanged. Harvest: "✦ HARVESTED ✦" / "Wild Carrot · Fine" / care note / "+18 Wriksha Points" / "+1 Seed"; sale: "WILD CARROT" / "Fine ×2" / "+14 Coins".
  - Basket (`BasketScreen.tscn`, `basket_screen.gd`): proportional sheet; "BASKET" + `CoinChip` "Coins N" + 120 px ✕; `RowCard` per crop (104 px icon, name ×total, quality split, wrapping 120 px "Sell <Quality> · N each"); sell panel SELL / name / quality · held / How many? / − N + / You receive / +N Coins / Cancel · Sell; empty state 🧺 + "Nothing harvested yet." + hint. The M06.2 transaction code (`_basket_rows`, `_quality_split`, `_held`, the clamp, Confirm's disable rule, `Market.sell()` only on Confirm, "Coins %d") is unchanged.
  - Inventory (`InventoryScreen.tscn`, `inventory_screen.gd`): the same sheet and cards; section captions; crop icons; collectibles get a glyph for their discovery's category (via `DiscoveryDatabase`); still read-only.
- **Checker contracts (`check_project.py`, "UI surfaces and HUD"):** the theme defines the eight named variations on their base types; the HUD's two clusters, the Basket, the Inventory and the card use the theme, and every variation used exists; every button on the HUD, Basket and Inventory is ≥ 120 px (scenes) and every Sell button is built at `TOUCH_TARGET` 120 and priced by `Market.get_unit_price()`; `TopArea` is top-wide and grows down, `TopColumn`/`TopBar` never stretch vertically; the exact button split (📚 📖 ⭐ 🕹 top, 🧺 hidden + 🎒 bottom-right); HUD containers ignore the mouse; ✿ in its `HudPill`, coins in the Basket's `CoinChip`; the harvest and sale card calls; the safe-area hook; the HUD never touches the Wallet or prices; the card's five lines and `show_message` signature; no label or text mixes ✿/Points with Coins; the Inventory has only its close button and no Market / Wallet / price / Sell; the Basket's empty state. `HUD.tscn` re-pinned deliberately. Every M06.2 contract unchanged.
- **Verification (static only, as instructed):** `check_project.py` ALL CHECKS PASSED; `check_gdscript.py` 0 errors, 0 unknown; `gdparse` 0 failures over every script; `sim_items`, `sim_economy`, `sim_points_coins`, `sim_selling` pass. No Godot run, render, export or device test.
- **Not verified yet (needs a runtime pass):** the rendered layout at 1080×1920 and ~540×960 (text fit, wrapping, card heights, emoji glyph rendering in the Mobile renderer), safe-area insets on a notched phone, thumb reach and touch accuracy, the card height self-sizing after wrapping, and that no HUD element overlaps the joystick or the world taps.
- **Follow-up (recorded, not scheduled):** bring Collection, Journal, Daily and the SeedPicker onto the shared theme.
- **Files:** new `scenes/ui/wriksha_theme.tres`; `scenes/ui/HUD.tscn`, `scripts/ui/hud.gd`, `scenes/ui/DiscoveryNotification.tscn`, `scripts/ui/discovery_notification.gd`, `scenes/ui/BasketScreen.tscn`, `scripts/ui/basket_screen.gd`, `scenes/ui/InventoryScreen.tscn`, `scripts/ui/inventory_screen.gd`; `tools/check_project.py`, `tools/README.md`; docs. Untouched: FarmManager, FarmPlot, Player, FollowCamera, InputManager, PointsManager, Wallet, Market, SellRules, item data, SaveManager (`SAVE_VERSION` 5), GameState, discovery/exploration/daily systems, EconomyConfig, the joystick, `parchment_theme.tres` and the other modals.
- **Commit:** §15.

**M06.4 — Farm milestones through progression hooks** `[~]` Implemented and verified statically — runtime regression pending (M01.6 checklist, "M06.4 milestones")
- **Audit (read-only, before changing):** farm milestones already had one recording point, `FarmManager._reach()` (one of the 9 point pay sites), the `milestone_reached(id, message, bonus)` signal (GameState autosave, HUD card, `MilestoneReveal`), `get_milestones()` / `is_milestone_reached()` (Journal, reveals), plots' `unlock_on_milestone`, and saved `farm.milestones` — but **the reward was chosen at each of the 7 call sites** (a literal 0 for first seed / first Fine / grown, `_rewards.points(CONST)` for the four paid ones), so a milestone's reward was not tied to its id, and nothing checked that the ids used by scene hooks existed. Phase 13 (M13.1, O-04 open) will unify farm milestones with exploration bonuses; M06.4 stays farm-side.
- **Implementation (D-27):** `_reach(milestone_id, message)` — no amount parameter; inside, after the once-ever guard and recording, `var bonus_points := _rewards.points(milestone_id) if _rewards.has(milestone_id) else 0`, then pay, open waiting plots, announce (order unchanged). The 7 call sites pass only the id and message. `RewardRules.has(rule_id)` added (read-only). Amounts unchanged; no save, UI, signal or scene change; `SAVE_VERSION` stays 5.
- **Checker contracts (`check_project.py`):** `_reach` exact body and order; one `milestone_reached.emit`; `_rewards` read only in `_reach` (and built in `_ready`); no `PointsManager` in FarmManager outside `_reach`; every `_reach` call passes exactly id + message and names a registered milestone; every registered milestone is reachable; callers only `choose_seed` / `notify_crop_ready` / `notify_crop_harvested`; every scene `unlock_on_milestone` / `milestone_id` and every farm reward rule names a registered id; RewardRules API now `has`/`points`/`thresholds` (exact `has` body); farm-milestone rules count as paid through the registry. `farm_manager.gd` re-pinned deliberately. Pay sites unchanged (9).
- **Simulations:** new `sim_milestones.py` (registry, reward table by id = the pre-M06.4 amounts as a regression snapshot, data-only rewarding, scene hooks, event-only callers, `_reach` order, 3,000 random players once-ever across relaunches, announcement after payment and unlocks); `sim_economy.py` and `sim_rewards.py` now derive farm-milestone rewards from the registry instead of call-site amounts (their amount snapshots unchanged).
- **Verification (static only):** `check_project.py` ALL CHECKS PASSED; `check_gdscript.py` 0 errors / 0 unknown; `gdparse` 0 failures; all simulations pass. No Godot run.
- **Runtime still pending:** a regression pass that milestone cards, bonus points (+10 / +40 / +30 / +50), plot 06/07 unlocks and the garden-in-bloom reveal behave exactly as before on device.
- **Files:** `scripts/autoload/farm_manager.gd`, `scripts/rewards/reward_rules.gd`; `tools/check_project.py`, new `tools/sims/sim_milestones.py`, `tools/sims/sim_economy.py`, `tools/sims/sim_rewards.py`, `tools/README.md`; docs.
- **Commit:** §15.

**M06.5 — FarmManager reduced to farm rules/plots; farming frozen** `[x]` Completed and checked — documentation and tooling only (no game code, scene, data or save change; no runtime component)
- **Audit (read-only, approved):** the reduction D-11 asked for already happened across Phase 04–06 — seeds and produce are Inventory items (M04.2–M04.3), reward amounts data (M05.3), coins the Market's (M06.2), milestone rewards data-driven through one path (M06.4). What remains in FarmManager is farm rules, plots, crops, seed choice, counters, garden interest, found seeds, milestones, Journal read models and the farm save — all of which stay. Moving display texts, Journal read models, garden interest or the crop registry is possible but would touch pinned rules or signals; parked. Hidden couplings recorded (FarmPlot pays harvest points before reporting; FarmManager ↔ ExplorationManager; Inventory-before-farm load order; crop order = `points_value`; unused `unlock_plot()` not persisted; a stale "this session" comment in `notify_place_reached`, deliberately left).
- **Implementation:** `docs/ARCHITECTURE.md` §8 rewritten as the authoritative frozen boundary (responsibility table, public API, FarmPlot's calls, the exact farm save section, milestones, known couplings, parked moves); D-11 noted "frozen in M06.5".
- **Checker contracts (`check_project.py`, "farming frozen"):** FarmManager's 9 signals with exact signatures; its 37 public functions, in order; outside FarmManager only that API and 7 shared constants (`QUALITY_PLAIN/GOOD/FINE`, `CARE_CAREFUL`, `SOIL_MEMORY`, `GARDEN_IN_BLOOM`, `WILDLIFE_ATTRACTION_KEY`) are used, never a `_private` member; FarmPlot's calls into FarmManager are exactly its 12; the farm save keys are exactly `version` (1), `starter_seeds`, `found_seeds`, `grown`, `milestones`, `counts`, `harvested_plots`, `garden_found`, `plots`; `farm_manager.gd` / `farm_plot.gd` stay content-pinned (unchanged, no re-pin).
- **Verification (static only):** `check_project.py` ALL CHECKS PASSED; `check_gdscript.py` 0 errors; `gdparse` 0 failures; farming simulations (`sim_farming`, `sim_persistence`, `sim_area_loader`, `sim_items`, `sim_save_versioning`, `sim_milestones`, `sim_economy`, `sim_interaction`) pass unchanged; `git diff --stat` touches only docs and `tools/`.
- **Status:** `[x]` under §6's rule for milestones with no runtime component. Farming's own runtime checks remain under M01.6 (M04.x, M06.2–M06.4 entries).
- **Files:** `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md`, this plan, `tools/check_project.py`, `tools/README.md`.
- **Commit:** §15.

**M06.2 — Selling produce (coins through the economy)** `[~]` Implemented and verified in code — runtime test pending (M01.6 checklist, "M06.2 selling")
- **Decisions (developer, after the M06.1 / O-01 read-only audit; O-01 closed → D-25):** harvest → produce into the Inventory → the player sells it → the Wallet receives coins; harvest itself pays no coins; no coins from discoveries, the daily discovery, landmarks, secrets, curiosity, thresholds, milestones, collectibles, seeds or points; only produce with a `sell_value` sells; prices are their own data (never `points_value`, `QUALITY_POINT_SCALE` or EconomyConfig); quality changes the price through a separate coin rule; one ledger entry per confirmed sale, reason `sell:<item_id>:<quality>`; a new `Market` autoload is the one `Wallet.credit()` caller and GameState saves on its `produce_sold`; earn-only (no sinks); no caps or cap state; no retroactive coins; `SAVE_VERSION` stays 5; the Basket is the selling surface (quantity stepper, confirm first), the Inventory stays read-only.
- **Locked values:** `sell_value` wild_carrot 5, meadow_herb 6, golden_sunflower 8, elderbloom 12; quality percents Plain 80 / Good 100 / Fine 140; `unit = (sell_value × percent + 50) div 100`, `total = unit × quantity` → carrot 4/5/7, herb 5/6/8, sunflower 6/8/11, elderbloom 10/12/17 (3 Fine carrots = 21). Derived from growth time and seed scarcity (≈ 10 coins per plot-minute at Good, a premium for the single-seed Elderbloom), not from points.
- **Implementation:**
  - `ItemDefinition.sell_value: int = 0` (0 = unsellable); set only on the four produce items.
  - `SellRules` (`scripts/economy/sell_rules.gd`, Resource, exactly `quality_percents: Array[int]`) and `data/market/sell_rules.tres` = [80, 100, 140].
  - `Market` autoload (`scripts/autoload/market.gd`, after Inventory and Wallet, before GameState): `get_unit_price(item_id, quality)`, `sell(item_id, quality, quantity) -> int` — validate item → produce → sell_value ≥ 1 → quality → quantity ≥ 1 → held → price ≥ 1 → `Inventory.remove` → `Wallet.credit(coins, "sell:<item_id>:<quality>")` → on a refused credit `Inventory.add` of exactly what was removed → `produce_sold(item_id, quality, quantity, coins)`. No points, no saving, no other system.
  - GameState: `Market.produce_sold` → save (items and wallet in the same save).
  - Basket screen: "Coins N" in its header (the only `balance_changed` listener); per held quality a "Sell <Quality> · N each" button; the sell panel (item, quality, held, − / + stepper within 1..held, "You receive N Coins", Cancel / Sell, a message if a sale can't be made); refreshes on `FarmManager.produce_changed` **and** `Inventory.items_changed`.
  - HUD: the 🧺 button's visibility also refreshes on `Inventory.items_changed`; a sale shows "+N Coins" on the shared compact card.
- **Checker contracts (`check_project.py`):** ItemDefinition's fields incl. `sell_value`; only produce has `sell_value ≥ 1` and every produce item has one; SellRules' exact shape and one data file (a percent per quality level, rising, Good = 100); the Market's API, state, signal and exact `_ready`/`_unit_coins`/`get_unit_price`/`sell` order (validation → price → remove → credit → rollback → announce) and reason format; the Market never references points, `points_value`, `QUALITY_POINT_SCALE`, EconomyConfig, saving or other systems; exactly one `Wallet.credit()` call, in `Market.sell()`; no `Wallet.debit()` caller; only the Market reads `sell_value` and the sell rules; only the basket's Confirm calls `Market.sell()`; only GameState and the HUD hear `produce_sold`; exactly one Market autoload in order; GameState's sale save; the HUD's "+N Coins" (never points); the basket shows "Coins N" from the Wallet's balance only, keeps only its pending sale, clamps the stepper to 1..held and disables Confirm when it can't sell; `items_changed` heard only by the Inventory screen, the basket and the HUD's basket button; GameState re-pinned deliberately. Every M05.5 separation contract kept (no bridge, no mirror, PointsManager unchanged).
- **Simulations:** new `sim_selling.py` (the Market's GDScript translated line by line and executed; prices vs exact rationals; refusals; forced credit refusal; harvest vs sale; saves; old saves; 5,000 random sequences); `sim_economy.py` (the coin source in the source register and crash/relaunch model, the locked prices in its regression snapshot, coin throughput); `sim_points_coins.py` (the Wallet's three users, coins only from sales, points untouched).
- **Measurements:** coin ceiling if every harvest is sold ≈ 3,504 / 4,392 / 6,092 coins/hour at Plain / Good / Fine (7 plots, seed caps; walking, watering and replanting ignored — rotation makes all-Fine unsustainable).
- **Files:** `scripts/autoload/market.gd` (new), `scripts/economy/sell_rules.gd` (new), `data/market/sell_rules.tres` (new), `scripts/items/item_definition.gd`, the four produce `data/items/*.tres`, `project.godot` (autoload), `scripts/autoload/game_state.gd`, `scripts/ui/basket_screen.gd`, `scenes/ui/BasketScreen.tscn`, `scripts/ui/hud.gd`; `tools/check_project.py`, `tools/sims/sim_selling.py` (new), `tools/sims/sim_economy.py`, `tools/sims/sim_points_coins.py`, `tools/README.md`; docs. Untouched: FarmManager, FarmPlot, PointsManager, Wallet, SaveManager, discovery/exploration/daily, EconomyConfig, Player, camera, InputManager, `HUD.tscn`.
- **Verification:** `tools/run_all.sh` passes (checker, GDScript analyzer, gdparse, 17 simulations). Mutation-tested with every file-hash pin disabled (the contracts, not pins, must catch): **49 mutations, 0 survivors** — the checker caught 47, the simulations 32; all 26 mutations of `market.gd` (credit before remove, no/incorrect rollback, announce before credit or never, reason format, round down/up, a total rounded instead of the unit, no quantity factor, each validation guard removed, points/`points_value`/`QUALITY_POINT_SCALE`/EconomyConfig, saving itself, a debit, a second credit, seeds priced) are caught by `sim_selling.py` alone; data (seed/collectible priced, produce unpriced, a changed price or percent), GameState's sale save, the HUD (coins as points, a points bridge), coins from harvest/discovery/the basket, an auto-sell at harvest, the stepper clamp, Confirm, selling without confirming, the `items_changed` refreshes, the balance shown as ✿, another balance listener and the autoload order are each caught.
- **Runtime:** M01.6 checklist, "M06.2 selling". **Desktop: verified** on the real Godot 4.7.2 build at commit `09f23c8` (Linux, OpenGL/Compatibility renderer on Mesa llvmpipe under Xvfb, a 540 × 960 portrait window; a fresh `user://save.json`). A test-only probe autoload, added only to a throwaway copy of the project and never committed, drove the real game: plots through `FarmPlot.interact()` / `FarmManager.choose_seed()` (what a tap and the seed picker call); discoveries through their interactables; places through `ExplorationLandmark.mark_reached()`; the HUD 🧺 button and every Basket control through synthesized mouse clicks on the rendered buttons. It never called Market or Wallet. **All 28 checks passed:**
  - A1–A5: fresh save → 0 coins; 9 discoveries (incl. today's target and the Ancient Seed), 8 landmarks/secrets and their bonuses paid points only.
  - B1–B3, E0: 13 real harvests over three rounds — Plain (tired soil + 125 s real-time thirst), Good and Fine (rotation) — paid points and produce, never coins; the 🧺 button appears after the first harvest; the Basket lists produce only, split by quality, with "Sell <Quality> · N each".
  - C1–C2, D1, E1–E5: sales through the UI at every price seen — Fine herb 8, Fine sunflower 11, 3 × Fine carrot 21, carrot 4/5/7, herb 6, sunflower 8, Elderbloom Good 12. Each sale: panel item/quality/held/total correct; stepper stops at 1 and at the number held; nothing saved before Confirm; items −qty; wallet +exactly the price; points unchanged; exactly one ledger entry `sell:<item_id>:<quality>`; one "+N Coins" card (it shows for 1.87 s, the compact card's designed time); "Coins N" updated at once; panel closed; the autosave on disk already holding both the items and the ledger; `save_version` 5.
  - G1–G3: Cancel, Close mid-sale and a stepper pushed past held commit nothing — save file, wallet and items byte-for-byte unchanged, reopening shows the list; seeds and collectibles have no Sell button, and the Inventory screen has none; a double-press on Confirm sells once.
  - I1, VIS1: "✿ N" (HUD) and "Coins N" (Basket) stay separate, with no ₹; selling the last produce hides the 🧺 button; wallet = ledger sum.
  - F0–F6: the process was killed with SIGKILL right after the sales (no pause/close save); on relaunch the wallet (83), the 9-entry ledger (replayed once), the reduced items and the points (865) were exactly as before, the HUD and Basket rebuilt from them, no sale was replayed, and the relaunch didn't rewrite the save file.

  **Not verified:**
  - **Android:** no SDK, export templates, emulator or device in the test environment. Real touch input, Android autosave timing and an Android force-stop are still to test, so M06.2 stays `[~]` until the Android pass.
  - **A refused Wallet credit** can't happen in play: every credit check is repeated earlier in `sell()`. The rollback path (validate → remove → credit → restore on refusal → `produce_sold` → autosave) is proven by `check_project.py`'s exact-order contract and `sim_selling.py`, which executes the Market's own code with a forced refusal. The Wallet wasn't changed to force it at runtime.

  **Seen, not caused by M06.2** (identical on the pre-M06.2 commit `6825ae1`, left as they are):
  - At 540 × 960 the HUD top bar (✿ points, Discoveries) renders as a tall translucent column down the left edge.
  - The engine logs 9 `det == 0` errors (`basis.cpp`) at boot.
  - At a test-only `Engine.time_scale` of 8, farming logs `!v.is_finite()` render errors — none at normal speed.
- **Commit:** §15.

### PHASE 07 — VERTICAL SLICE WORLD
Goal: the small playable test area (placeholders).

| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M07.1 | Slice layout plan (meadow, garden, pond, forest edge, path, house slot, NPC spot) | Developer-approved layout | — | `[x]` approved by the developer as proposed (`docs/VERTICAL_SLICE_LAYOUT.md`) |
| M07.2 | Reusable placeholder scenes for the developer to place in the editor | Placement needs no code | Godot: place and run | `[~]` placed; editor open + desktop runtime verified (after M07.3's fixes); Android pending |
| M07.3 | Navigation, bounds and entry points for the slice, including the pond walkability decision (O-07) | Whole slice reachable; the pond behaves as decided | Walk everything | `[~]` implemented; walked on desktop (runtime verified); Android pending — O-07 → D-28 |
| M07.4 | Landscape orientation (D-30, locked): 1920×1080 canvas, sensor landscape, the joystick in the safe area | The game runs horizontally on a 16:9 phone with every UI size unchanged and all thumb controls clear of cut-outs | Android: hold either way, notch, gesture bar, thumbs | `[~]` implemented; desktop runtime verified (16:9, 20:9, 4:3, simulated cut-out); Android pending |
| M07.4a | Landscape pass: Collection, Journal and Daily on the shared theme (D-26/D-30) | The three screens read as the same landscape game UI as the HUD, Basket and cards — readable, 120 px targets, scrolling, safe area | Android: read at arm's length, thumb scrolling, notches | `[~]` implemented; desktop runtime verified (16:9, 20:9, 4:3, simulated cut-out); Android pending |
| M07.4b | SeedPicker landscape pass: the last old-style screen on the shared theme (D-26/D-30) | The seed choice reads as the same landscape game UI, docked between the thumb zones, the player in view; seed selection unchanged | Android: thumbs, gesture bar, readability | `[~]` implemented; desktop runtime verified (16:9, 20:9, 4:3, simulated cut-out/gesture bar; real taps plant through the farm); Android pending |

**Phase 07 — milestone details** (filled in before the phase starts, per §6)
- **Scope rule (developer, M07.1):** the slice stays inside the existing 64 × 64 m Meadow — no larger world, no second area (D-12; O-05 open until Phase 16). Placeholders only (§8: no final assets before Phase 16).
- **M07.1 — Slice layout plan.** Objective: an approved plan of where the slice's parts sit. Dependencies: none (planning). Files: `docs/VERTICAL_SLICE_LAYOUT.md` (with its machine-readable block), `tools/sims/sim_slice_layout.py`. Verification: the geometry simulation; the developer's approval. Runtime: none. Risks: none to the game (no scene change).
- **M07.2 — Reusable placeholder scenes.** Objective: placeholder scenes (house exterior with its door marker, NPC stand marker, forest-edge tree clusters, path patches) the developer places in the editor at the approved positions. Dependencies: M07.1 approved. Files: new `scenes/world/props/*.tscn`, `scenes/world/Meadow.tscn` (placement), the layout plan's digest updated with the scene. Verification: checker, `sim_slice_layout`, and the simulations that read the Meadow (`sim_tap_movement`, `sim_camera_bounds`, `sim_area_loader`, `sim_places`, `sim_milestones`). Runtime: Godot — place and run. Risks: Meadow contracts (navigation settings, places ↔ landmarks, plot hooks, camera bounds, spawn entry); the farm and milestone pins must stay untouched.
  - *Developer instruction (M07.2 start):* build and statically validate everything possible without Godot — the placeholders are placed directly in `Meadow.tscn` (hand-written in its existing style) at the approved positions rather than by the developer in the editor; only genuine editor/runtime checks stay pending.
- **M07.4 — Landscape orientation (D-30).** Inserted by the developer's locked product decision (mobile-first landscape, 16:9, Android phones; no portrait). Objective: the game runs horizontally with the existing UI language intact. Dependencies: none (it supersedes the portrait canvas of D-26 before Phase 08 builds on it). Files: `project.godot`, `scripts/ui/hud.gd` (the joystick in the safe area), docs, checker. Verification: checker, desktop runtime at several aspects. Runtime: Android (orientation, notch, gesture bar, thumb reach). Risks: none to gameplay (no camera, movement, tap or world value changes).
- **M07.3 — Navigation, bounds and entry points; the pond decision (O-07).** Objective: the whole slice reachable, the pond walkable or not as decided. Dependencies: M07.2; O-07 decided. Files: `Meadow.tscn` (navigation, collision), entry markers as needed. Verification: checker, `sim_tap_movement`, `sim_area_loader`. Runtime: walk everything on desktop and device. Risks: navigation bake on device (A8), tap routing.


**M07.1 — Vertical slice layout plan** `[x]` Approved by the developer as proposed (planning milestone; no runtime component; no scene change)
- **Decisions (developer, after the post-M06.5 audit):** the slice stays inside the existing 64 × 64 Meadow; the house is an exterior footprint + door only (interior M08.1); the NPC is a reserved exterior spot only; the forest edge is a zone; path extensions join the existing path to the house and the forest edge; every existing coordinate stays; a geometry simulation checks the plan.
- **Proposal (`docs/VERTICAL_SLICE_LAYOUT.md`):** house footprint 6 × 5 m centred at (-24, 0) (x -27…-21, z -2.5…2.5) on the open west side; door (-21, 0) facing the start; NPC spot (-19.5, 2.2) beside the door; forest edge west x -31…-28 (all z) and north z -31…-24 (x -31…4); trailhead (-24, -22.5); path "to_house" from `Patch1` (0.5, 3.2) to the door (~22 m) and "to_forest" from the door to the trailhead (~23 m). The inner meadow (≈ ±18 m) is fully used, so the new parts sit in the free outer ring; garden, pond, places and the existing path are unchanged.
- **Verification (static):** `sim_slice_layout.py` — 19 existing coordinates match `Meadow.tscn`; the Meadow geometry digest `89878544adee7640` is unchanged; everything inside the bounds; house, NPC, forest zones and paths clear of plots, places, the pond and every solid object by the documented margins; the connections hold. `check_project.py`, `sim_places`, `sim_camera_bounds`, `sim_tap_movement`, `sim_area_loader` pass unchanged.
- **Done when:** the developer approves the layout (then `[x]` — no runtime component). Nothing is placed before M07.2.
- **Approval (developer):** the layout is approved exactly as proposed — no changes to the house footprint, door, NPC spot, forest-edge zones, trailhead or paths. M07.1 → `[x]`; M07.2 (placement) may start.
- **Files:** new `docs/VERTICAL_SLICE_LAYOUT.md`, new `tools/sims/sim_slice_layout.py`, this plan, `docs/ARCHITECTURE.md` §12, `tools/README.md`.
- **Commit:** §15.

**M07.2 — Vertical slice placeholders placed** `[~]` Placed and verified statically; editor open and runtime checks pending (no Godot run, per the developer)
- **Decisions (developer):** M07.1 approved as proposed; place the house exterior (6 × 5 m at (-24, 0)), its door at (-21, 0) facing the path, the NPC spot (-19.5, 2.2), the west and north forest-edge placeholders and both path extensions; keep every existing geometry, landmark, plot, discovery position, navigation setting, camera bound and contract; exterior only (interior M08.1); O-07 (pond) stays M07.3; O-12 (interior camera bounds) stays M08.2; anything needing the editor or a device is marked pending, not a reason to stop.
- **Implementation:**
  - two new placeholder scenes: `scenes/world/props/HousePlaceholder.tscn` (a plain `StaticBody3D`: 6 × 5 × 3 m box collider, walls, gabled roof, door panel, a `DoorMarker` facing east) and `scenes/world/props/NpcSpotPlaceholder.tscn` (a `Marker3D` with a flat ground disc, no collider);
  - `scenes/world/Meadow.tscn`: two `ext_resource`s (ids 41, 42; `load_steps` 48 → 50) and one appended `VerticalSlice` subtree — `House`, `NpcSpot`, 36 forest-edge trees (existing `TreeTall`/`TreeRound`/`TreeWide`, ext ids 9–11; west 15 + 8, north 8 + 5, deterministic jitter/scale/rotation, the trailhead left open) and `Path/` with 13 + 14 patches of the existing path mesh and material along the approved polylines. The only removed line in the diff is the old `load_steps` header;
  - the door is a plain `Marker3D`, **not an `AreaEntry`** — the door's entry is M08.1's, and an extra entry now would change `Main._find_entry`'s lowest-id fallback;
  - no script added or changed; no pinned file touched; `SAVE_VERSION` 5; farming, inventory, wallet, market, milestones, UI, player, camera, input and the area loader untouched.
- **Contracts (`tools/check_project.py`, new section "vertical slice placement (M07.2)"):** one `VerticalSlice` Node3D at the origin; no script on any of its nodes or in the two prop scenes, and no script naming them ("placement needs no code"); it instances only the house, NPC-spot and tree placeholders; its path patches use the existing path mesh and material; the house is a `StaticBody3D` with one collision box and a plain `DoorMarker`; the NPC spot has no collider; the Meadow's only `AreaEntry` stays `meadow_start`.
- **Simulations:**
  - `tools/sims/sim_slice_layout.py` now also checks the placement: the existing-world digest (every node outside `VerticalSlice`) is still `89878544adee7640`, so no existing node moved or changed; a new `scene_digest` `076b3a88611ba905` records the whole scene; the house sits on the footprint, unrotated, with its collider and walls exactly 6 × 5 m; the `DoorMarker` sits on the door and faces out of the east wall; the NPC spot sits on the plan; each tree stands in a forest zone, inside the bounds, its canopy clear of every existing object (≥ 4.58 m), the house, the trailhead and both paths, with no gap > 5 m along either zone; the patches are centred on their paths and cover both end to end (sampled every 0.25 m). Mutation-tested: moving an existing node (named or not), rotating the house, turning the door inwards, giving the NPC spot a collider, moving a tree onto the trailhead or out of its zone, removing a patch and shrinking the house collider each fail the simulation; adding an `AreaEntry` or a script to the slice fails the checker;
  - `tools/sims/sim_tap_movement.py` (deliberate update): the house placeholder counts as an obstacle (its half-diagonal, conservative) and the NPC spot as a point that must be reachable; the 36 trees were already counted (75 obstacles, 18 points, no problems).
- **Verification (static, all passed):** `tools/run_all.sh` — checker, `check_gdscript`, `gdparse` (no script changed), every simulation.
- **Runtime pending (developer, on PC access):** open `Meadow.tscn` and both prop scenes in the Godot 4.7.2 editor without errors; the look of the house, the forest edge and the path joins; the navigation mesh bakes at load around the house and trees and tap-to-move reaches the door front, the NPC spot and the trailhead; the roof hiding the player behind the house (camera bounds unchanged); Android frame rate and load time with the added props. Listed in `docs/VERTICAL_SLICE_LAYOUT.md` → Implementation state.
- **Runtime (M07.3 audit, desktop Godot 4.7.2):** the editor opens every scene without errors or warnings; the first run found the camera collapse behind the house, the house top baked as a walkable island, and (pre-existing) the open world rim — fixed by M07.3; after the fixes the whole slice was walked on desktop (see M07.3). Android (frame rate, load time) still pending.
- **Done when:** the runtime checks above pass (then `[x]`).
- **Files:** new `scenes/world/props/HousePlaceholder.tscn`, new `scenes/world/props/NpcSpotPlaceholder.tscn`, `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/sims/sim_tap_movement.py`, `docs/VERTICAL_SLICE_LAYOUT.md`, this plan, `docs/ARCHITECTURE.md` §12, `tools/README.md`.
- **Commit:** §15.

**M07.3 — Slice navigation, bounds and the pond decision** `[~]` Implemented; desktop runtime verified (Godot 4.7.2); Android pending
- **Runtime audit first (no change):** the first real run of M07.2 (scratch copies of HEAD and of the pre-M07.2 commit `812a48b`, real screen touches and joystick input, rendered window) found three blockers — the camera's spring arm collapsing to 0.4–1.1 m behind the house (new; already at the Overlook monolith before); taps on/behind the house sending the player to the house top, baked as a walkable island at y 3.3 (new); the joystick walking off the world on every side (pre-existing) — and that the pond was fully walkable by accident. Each fix was prototyped in a scratch copy before the developer chose.
- **Decisions (developer):** apply the three isolated fixes; camera trade-off accepted (the roof may hide the player directly behind the house; no roof fade yet) → D-29; O-07 → option B, a controlled walkable pond edge with a ~2.8 m blocked core → D-28. Nothing else moves: no Meadow object, discovery, the pond or the path; `meadow_start` stays the only entry; the door is not wired to the area loader (M08.1); the pre-existing mound jitter and `Patch7` stay as recorded issues.
- **Implementation (4 scene files, no script):**
  - `scenes/camera/FollowCamera.tscn`: `collision_mask = 0` on the `SpringArm3D` (re-pinned deliberately);
  - `scenes/world/props/HousePlaceholder.tscn`: a `NavigationObstacle3D` (footprint outline, 4.5 m, `affect_navigation_mesh` + `carve_navigation_mesh`, no avoidance) — the house and its top leave the baked mesh;
  - `scenes/world/props/PondWater.tscn`: `Core` (`StaticBody3D`, cylinder radius 2.8 m) + a matching carving `NavigationObstacle3D` (16-gon, radius 2.8) inside the 3.6 m water;
  - `scenes/world/Meadow.tscn`: `WorldRim` (`StaticBody3D`, four 1.6 m box walls whose inner faces lie on the ±32 m camera-bounds edges); camera bounds and navigation settings unchanged; the existing-world digest `89878544adee7640` unchanged (it now excludes `VerticalSlice` and `WorldRim`); new `scene_digest` `6d460e2222d7ccc0`.
- **Contracts (`tools/check_project.py`, new section "slice navigation and bounds (M07.3)"):** the spring arm ignores geometry; the house and the pond each carry one carving obstacle; the pond has exactly one blocked `Core` (never a solid pond); one `WorldRim` with four walls, no script. `FollowCamera.tscn` re-pinned.
- **Simulations:** `sim_slice_layout.py` — rim walls on the bounds' edges, spanning each side, ≥ 1.2 m; the house carve = its footprint; the pond core = its carve, a walkable shallow edge left (0.45 m), every discovery in the water within the Player's `INTERACTION_RADIUS` − 0.3 m of the walkable edge (Wild Mint 1.28 m, River Stone 1.03 m). `sim_tap_movement.py` — the pond core is an obstacle; a discovery inside it must be in interaction reach of the edge. Mutation-tested (a solid 3.6 m core, the arm's collision back on, the house carve off, a rim wall moved or too low each fail).
- **Runtime (desktop Godot 4.7.2, rendered window, after the fixes):** start → garden → pond → Quiet Farm → Wildflower Clearing → house; door-front tap walks to (-20.4, 0); the door is a plain marker (not an `AreaEntry`, triggers nothing; entries `["meadow_start"]`); the joystick stops at all four house walls and walks round it; walking round by tapping works; 14 taps on the roof/walls do nothing (0 navigation polygons in the footprint; the mesh routes round the house); the camera stays at 11 m behind the house and the monolith (the roof then hides the player — accepted); the NPC spot reached by tap and crossed at full speed; both paths and the trailhead by tap and joystick; the joystick stops at ±31.68 on all four sides and the corner, never falls, walks back freely; the pond edge stops the joystick 3.12 m from the centre (south, west), the shallow edge is tappable, the core tap does nothing; Wild Mint and River Stone collected from the edge; tap replacement, joystick takeover and mode switches unchanged; the places route as before. The editor opens all changed scenes without errors or warnings.
- **Pre-existing (identical on the pre-M07.2 baseline; not fixed here):** tap-walks toward the NW mound ((-10.4, 1.2), (-13.5, 3.0)) and the NE mound (Overlook approach, (8.6, 9.0)) jitter at the first terrace edge until the next input; `Patch7` drawn into the pond; 9 `det == 0` engine errors at boot. (The audit's River Stone doubt was a probe artifact: collected in isolation before and after.)
- **Future polish:** roof fade / cutaway behind tall objects; a framed forest edge hiding the ground's rim (Phase 16 art); wading visuals at the pond edge.
- **Done when:** the whole slice is walked on Android too (then `[x]`, with M07.2).
- **Files:** `scenes/camera/FollowCamera.tscn`, `scenes/world/props/HousePlaceholder.tscn`, `scenes/world/props/PondWater.tscn`, `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/sims/sim_tap_movement.py`, `docs/VERTICAL_SLICE_LAYOUT.md`, `docs/DESIGN_DECISIONS.md` (D-28, D-29; O-07 closed), `docs/ARCHITECTURE.md` §12, `tools/README.md`, this plan.
- **Commit:** §15.

**M07.4 — Landscape orientation** `[~]` Implemented; desktop runtime verified; Android pending
- **Decision (developer, locked → D-30):** Wrikshagandha is a mobile-first landscape game — horizontal, composed for 16:9, Android phones first; desktop only for development/testing; no portrait design and no separate portrait gameplay. Chosen as the next milestone because every later camera, HUD, control and world decision (Phase 08 onward) must be made on the landscape canvas, and it is safe without a device.
- **Survey first:** HEAD run unchanged at 1920×1080 — the HUD (top-anchored bar, bottom-left joystick, bottom-right 🎒), the seed picker, the notification card and the Basket already work in landscape, because every D-26 size is in canvas pixels on the short side, which stays 1080. One gap: the joystick (bottom-left) did not follow the safe area, which in landscape holds side cut-outs and the gesture bar.
- **Implementation (no gameplay change):** `project.godot` — canvas 1920×1080 (was 1080×1920), `window/handheld/orientation` = 4, sensor landscape (either way up; was portrait); stretch `canvas_items` / `expand` unchanged. `scripts/ui/hud.gd` — `_apply_safe_area()` also moves the joystick's touch zone in by the left and bottom insets, keeping its size (no change where the window is all safe). Comments that named the 1080×1920 canvas updated (`basket_screen.gd`, `discovery_notification.gd`). Unchanged: camera values (FOV, arm, bounds), movement, tap tolerances, joystick size/feel (a thumb test on a device, M01.6), every scene and the world.
- **Contracts (`tools/check_project.py`, new section "landscape orientation (M07.4, D-30)"):** the canvas is 1920×1080, sensor landscape, `canvas_items` / `expand`; `_apply_safe_area()` keeps the joystick (its size unchanged) clear of the left and bottom insets. Mutation-tested (portrait orientation, the joystick line removed).
- **Desktop runtime (Godot 4.7.2, rendered window):** screenshots at 16:9 (960×540), 20:9 (1200×540) and 4:3 (800×600) — the HUD, Collection, Journal, Daily, Basket, Inventory, seed picker and a notification card all fit (the wider screen simply shows more world); with a simulated cut-out (48 px left, 24 px right) and gesture bar (30 px) the top bar, the 🎒 button and the joystick all move clear by exactly the insets; the real on-screen joystick, dragged by touch, walks right/up/diagonally and releases to zero, with and without the simulated insets. The M07.3 walk repeated in landscape: routes, door, house walls, walking round the house by tapping, roof taps doing nothing, the camera at 11 m, NPC spot, both paths, trailhead, the rim on every side, the pond edge and core, Wild Mint, tap replacement and mode switching — as in portrait.
- **Found while testing (pre-existing, not M07.4's):** a tap-walk from around (-6, 1.4) toward the west stalls — the navigation mesh there sits ~0.45 m above the flat ground (the same height mismatch as the NW-mound jitter); identical on the pre-M07.2 baseline and in portrait when issued directly; landscape only made that tap possible on screen. Recorded with the mound issue. *(Resolved by M08.2a: the mesh height and climb now agree with the player.)*
- **Pending (Android):** the app opens and stays in landscape both ways up; nothing under a notch, a punch-hole or the gesture bar; joystick and 🎒 comfortable for the thumbs; the 120 px targets feel right; Collection/Journal/Daily stay readable (still the older layout — a later UI pass, as before).
- **Files:** `project.godot`, `scripts/ui/hud.gd`, `scripts/ui/basket_screen.gd` (comment), `scripts/ui/discovery_notification.gd` (comment), `tools/check_project.py`, `docs/DESIGN_DECISIONS.md` (D-30), `docs/ARCHITECTURE.md` (§1 target, UI design space), `tools/README.md`, this plan.
- **Commit:** §15.

**M07.4a — Landscape pass: Collection, Journal and Daily** `[~]` Implemented; desktop runtime verified; Android pending
- **Why (developer, after M07.4):** the three oldest screens still used the pre-M06.3 parchment box — a fixed 520×680 px panel (Daily 440×220) with theme-default text (~20–26 px, the smallest in the game), a small unstyled ✕ under the 120 px target, long single columns, no safe area — so on a landscape phone they filled a third of the screen and did not read as the same game as the HUD, Basket and cards. Numbered M07.4a (a follow-on to M07.4, as M01.2a); no M07.5 was started.
- **Implementation (presentation only):**
  - `CollectionScreen` — the shared theme's sheet (the Basket/Inventory anchors); header "COLLECTION · n of N found" + the 120 px ✕; a grid of category cards (as many 520 px columns as fit: 3 at 16:9, 4 at 20:9), each with the category, "n of N found" / "✦ Complete" / "Nothing to find here yet.", a thin leaf progress bar and its entries ("???" until found); the grid scrolls.
  - `JournalScreen` — the same sheet; header "JOURNAL · n discoveries · m of 8 places"; two columns scrolling on their own: Places (✓ in leaf green / "???") and the garden's record card (notes as captions, milestones as whole marks that wrap) on the left, a card per discovery (name, rarity, description, "+N Wriksha Points") on the right; the empty-state line kept.
  - `DailyDiscoveryScreen` — a centred card: big ⭐ / ✓, status, the teaser ("Find something common." — the old "Find a common." read wrong) or the find, the reward from `get_bonus_points()` shown before it is earned ("+25 Wriksha Points when you find it"; after: "· a new one tomorrow"), a 360×120 "Keep exploring" button that closes it as the ✕ does.
  - `scripts/ui/hud.gd` — `_apply_safe_area()` also keeps every modal sheet (these three, the Basket, the Inventory) clear of the safe area: a sheet moves in only as far as a cut-out reaches past its designed margin (no change on a phone without one).
  - Unchanged: every data source (CollectionManager, DiscoveryManager, JournalManager, ExplorationManager, FarmManager's frozen public reads, DailyDiscoveryManager), saves, rewards, farming, inventory, wallet, movement, camera, the world, M07.4's settings, the HUD scene (pinned).
- **Contracts (`tools/check_project.py`):** the three scenes joined the M06.3 UI checks (shared theme, theme variations, every button ≥ 120 px); new section "landscape UI pass (M07.4a)": display-only screens (no reward, discovery, item, coin, seed or save call), "???" for anything undiscovered/unvisited, the Daily find named only once found and its reward from `get_bonus_points()`, "Keep exploring" closes, cards pass drags to the scrolling lists, every modal sheet in the safe area. Mutation-tested (spoilers in Collection and Daily, a 100 px ✕, a 90 px "Keep exploring", a write call, a card blocking drags, sheets left out of the safe area, the old theme back).
- **Desktop runtime (Godot 4.7.2, rendered window, real progress made through the game's APIs in a scratch save):** screenshots at 1920×1080, 2400×1080 (20:9) and 1440×1080 (4:3), empty and with progress; every ✕ measured 120×120 and "Keep exploring" 360×120 canvas px; Collection 3 columns at 16:9 and 4:3, 4 at 20:9; touch-drag scrolling moves the Collection grid and both Journal columns; a tap on "Keep exploring" closes the card; with a simulated cut-out (110 px left, 60 px right, 40 px gesture bar) the sheets' left edge moves from 96 to 134 px (cut-out + edge margin) while the others keep their larger designed margins. The editor opens all three scenes without errors or warnings.
- **Pending (Android):** reading the cards at arm's length; thumb scrolling (momentum, overscroll); the ✕ and "Keep exploring" reach on a real notched phone.
- **Files:** `scenes/ui/CollectionScreen.tscn`, `scenes/ui/JournalScreen.tscn`, `scenes/ui/DailyDiscoveryScreen.tscn`, `scripts/ui/collection_screen.gd`, `scripts/ui/journal_screen.gd`, `scripts/ui/daily_discovery_screen.gd`, `scripts/ui/hud.gd`, `tools/check_project.py`, `docs/ARCHITECTURE.md` (UI), `tools/README.md`, this plan.
- **Commit:** §15.

**M07.4b — SeedPicker landscape pass** `[~]` Implemented; desktop runtime verified; Android pending
- **Why (developer):** the SeedPicker was the last screen on the pre-M06.3 parchment theme — a fixed 740 × 350 box placed for the portrait canvas that, in landscape, sat in the middle of the screen **over the player and the plot**; theme-default 18–26 px text; a 64 × 64 grey ✕ under the 120 px target; no safe area.
- **Baseline first:** a probe on HEAD (`2612bc0`) opened the picker through real screen taps on a garden plot and recorded the behaviour to keep — 3 cards (206 × 256), a card tap plants exactly that crop (`seed_choice_closed`, `crop_planted`, the plot to PLANTED, seeds −1), the ✕ cancels without spending a seed, walking away cancels, a crop with no seeds is a disabled card that ignores taps, no seeds at all shows the hint.
- **Implementation (presentation only):** `scenes/ui/SeedPicker.tscn` — the shared theme's sheet, docked at the bottom centre (anchors bottom-centre, growing up), title "What will you plant here?", a card row with the 120 px ✕ at its end, the hint as a caption; the root still ignores the mouse and has no dim (non-modal). `scripts/ui/seed_picker.gd` — cards 240 × 270 (min 160 wide), narrowing evenly only when more crops are known than fit between the thumb zones (300 px kept clear each side); swatch, name (30), seeds left and the soil note (28, captions). `scripts/ui/hud.gd` — `_apply_safe_area()` keeps the picker above the gesture bar and centred between side insets. Unchanged: opening/closing on FarmManager's signals and on walking away, `choose_seed(crop)` / `cancel_seed_choice()`, the counts from `Inventory.get_view("seed")`, the soil note, the open animation, the HUD scene (pinned), farming, inventory, saves, rewards.
- **Contracts (`tools/check_project.py`):** the SeedPicker joined the M06.3 UI checks (shared theme, variations, 120 px ✕); new section "landscape seed picker (M07.4b)": non-modal (root ignores the mouse, no dim), docked bottom-centre growing up, code-built cards ≥ 120 px (CHOICE_SIZE, CHOICE_MIN_WIDTH) and never focused, the behaviour pinned (opens/closes on FarmManager's signals, a card calls only `choose_seed(crop)`, the ✕ only `cancel_seed_choice()`, no seeds = disabled), the HUD keeps it in the safe area. Mutation-tested (modal root, mid-screen dock, 64 px ✕, 100 px cards, a double plant, a ✕ that only hides, an enabled empty card, focusable cards, no safe area, the old theme back). The M04.4 view contracts and `sim_items` (picker counts = the old getter over 2000 sessions) still pass unchanged.
- **Desktop runtime (Godot 4.7.2, rendered window, real taps):** the same probe after the change at 1920 × 1080, 2400 × 1080 (20:9), 1440 × 1080 (4:3) and with a simulated cut-out (110 px left, 60 px right) and gesture bar (70 px): every behaviour above identical to the baseline (same signals, the same plot states and seed counts, including a fourth crop — Elderbloom, found through the Ancient Seed — planted from its card); cards 240 × 270, ✕ 120 × 120; the panel 984 px wide for 3 crops, 1244 px for 4 (x 338–1582 at 16:9, clear of the joystick and the 🎒); its top at y 645 of 1080, the player and the plot in view above it; the gesture bar lifts it by exactly its height and side insets re-centre it. One defect found and fixed during the pass: a two-line crop name ("Golden Sunflower") overflowed the card at the first card size.
- **Pending (Android):** thumb comfort on the cards and the ✕; readability at arm's length; with a tall gesture bar the panel's top meets the player's feet (seen with the simulated 70 px bar) — check on a real phone.
- **Files:** `scenes/ui/SeedPicker.tscn`, `scripts/ui/seed_picker.gd`, `scripts/ui/hud.gd`, `tools/check_project.py`, `docs/ARCHITECTURE.md` (UI), `tools/README.md`, this plan.
- **Commit:** §15.

### PHASE 08 — HOUSES / NPCS
| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M08.1 | Area transition architecture: GameArea, AreaRouter, areas as data, AreaDoor (Enter/Exit), the house door, the Meadow parked while indoors, the fade (D-31–D-35) | Enter/exit with world, farm and progress intact; a bare interior as the target | Android: transition, taps, fade | `[~]` implemented; desktop runtime verified; Android pending |
| M08.2 | Home interior on the M08.1 base: the furnished 8 × 6 m room (non-interactive placeholder furniture, HomeSlot markers, warm light, carving obstacles, landscape framing) | Interior playable, every slot reachable, nothing interactive but the door | Walk the interior | `[~]` implemented; desktop runtime verified; Android pending |
| M08.2a | Meadow route-stall fix: navigation mesh height and climb agree with the player (finer cells, detail sampling, no climb) | Tap-walks from `meadow_start` reach the house door, NpcSpot and every Meadow destination without stalls | Android: route feel | `[~]` implemented; desktop runtime verified; Android pending |
| M08.3 | NPC framework: NPC definition + scene, idle/wander on navmesh, Talk (one greeting in the speech panel) | NPC placed in editor, no NPC-specific code in Player/InputManager | Tap NPC | `[~]` implemented; desktop runtime verified; Android pending |
| M08.4 | Minimal data dialogue: a short line sequence from data in the speech panel (narrowed by the developer, D-37 — conditions and outcomes deferred) | One NPC conversation of several lines, Next to advance, Goodbye to end | Read on device | `[~]` implemented; desktop runtime verified; Android pending |
| M08.5 | Relationships (saved value per NPC): friendship per NPC id, +1 for a completed conversation once a day, save v6 (D-38) | Survives relaunch | Relaunch | `[~]` implemented; desktop runtime verified; Android pending |
| M08.6 | Requests (world-driven: problem → explore → solution → response): one data-driven request — the villager asks for 2 River Stones; offer → pending → hand-over ("Give") → 20 points once; save v7 (D-39) | One request completable without quest markers | Complete it | `[~]` implemented; desktop runtime verified; Android pending |
| M08.7 | Services (e.g. a trade/gift): the villager buys 3 River Stones for 6 coins after `villager_stones` is completed — repeatable, coins only (D-40) | One service works via economy/inventory | Use it | `[~]` implemented; desktop runtime verified; Android pending |

**M08.1 — Area transition architecture and the house door** `[~]` Implemented; desktop runtime verified; Android pending
- **Decisions (developer, approving the Phase 08 proposal):** keep the Meadow alive while indoors — park it outside the tree and restore the same instance (D-33); the outdoor world, farming included, pauses indoors (O-11 → D-31); interior camera bounds limit the camera's focus, with small bounds and a ~7.5 m preferred distance, no camera rewrite (O-12 → D-32); AreaRouter plus areas as data, Main the single authority that swaps, parks and restores; a relaunch from inside starts at `meadow_start`, no save change, `SAVE_VERSION` stays 5 (D-34); doors use the existing interaction flow, walking into a door never travels (D-35). M08.1 only — no interior gameplay, NPC, storage, rest, crafting or quest.
- **Implementation:**
  - `scripts/world/game_area.gd` (`GameArea`): every area's root — `area_id`, an empty `attach_player()`, the navigation bake at load (moved from `meadow.gd`); `MeadowArea` now extends it.
  - `scripts/world/area_definition.gd` (`AreaDefinition`: `id`, `display_name`, `scene_path`, `keep_alive_when_left`, `camera_distance`) and `data/areas/meadow.tres` (kept alive, free zoom), `data/areas/home.tres` (freed when left, 7.5 m).
  - `scripts/autoload/area_router.gd` (`AreaRouter`, the 16th autoload, last): loads the definitions; `travel(area_id, entry_id)` refuses mid-trip and unknown areas, then emits `travel_requested`; `notify_arrived()` / `notify_travel_failed()`; `area_changed`; `get_current_area_id()`. Never saved.
  - `scripts/world/area_door.gd` + `scenes/world/props/AreaDoor.tscn` (`AreaDoor`, an Interactable on the interactables layer that detects nothing): exports its target area, entry and verb; offers ENTER or EXIT (appended to `Interactable.Verb` as 8, 9), none mid-trip; `interact()` only asks `AreaRouter.travel()`.
  - `HousePlaceholder.tscn` instances an AreaDoor on its door (ENTER → home/home_door); `Meadow.tscn` gains `VerticalSlice/HouseDoorEntry` (`house_door`, (-19.8, 0.2, 0), facing east) and `area_id = "meadow"`.
  - `scenes/world/HomeInterior.tscn`: a bare 8 × 6 m room (GameArea "home"), its own environment, light and navigation, a low camera-side wall with full-height collision, `home_door` entry, an EXIT AreaDoor → meadow/house_door, 3 × 2 m focus bounds. The travel target only; M08.2 builds the interior on it.
  - `scripts/ui/transition_fade.gd` + `scenes/ui/TransitionFade.tscn` under Main (CanvasLayer 10): `cover()` (0.25 s) takes every touch until `reveal()` (0.3 s).
  - `scripts/main.gd`: `_on_travel_requested()` (definition → scene → cover → `_swap_area()` → reveal); `_swap_area()` reuses a parked instance, captures the old area's plots, parks it if its data keeps it alive (else frees it), re-registers a restored area's plots through `FarmManager.register_plot()` (attaching only a fresh area), applies bounds and the area's camera distance (the player's zoom kept and given back), reports the arrival; parked areas freed on exit.
  - `scripts/farming/farm_plot.gd` (re-pinned): `restore()` first replaces a crop visual the live plot already shows, so a parked plot is restored in place, never doubled.
  - `scripts/player/player.gd` (re-pinned) — **a pre-existing bug fixed because it broke the door:** `_interact_with()` pruned its spent list with `_spent_interactables = _spent_interactables.filter(...)`; `filter()` returns an untyped Array, so once a one-shot discovery had been collected every later interaction aborted with a script error (on the pre-M08 baseline too: after the flower, a farm-plot tap left the plot EMPTY). Now `_spent_interactables.assign(...filter(...))` — same contents, typed. No other Player change.
  - Unchanged: FarmManager (its frozen API), SaveManager / save format (v5), GameState, InputManager, FollowCamera, the HUD scene, rewards, inventory, wallet, the Meadow's existing geometry (digest unchanged).
- **Contracts (`tools/check_project.py`):** new section "area transitions (M08.1)" (GameArea; AreaDefinition fields; each area file and scene; no area/entry/scene named in code; AreaRouter's API, guard, arrival, never saving or touching the tree, its only callers; AreaDoor's exports, verbs, `interact()`, no walk-in reaction, its scene; the two doors lead to real entries; Main's trip, park/restore order, data-driven keep-alive, plots re-registered via `register_plot`, parked areas freed; `FarmPlot.restore()` guard; Main's children and the fade); deliberately updated: verbs (AreaDoor ENTER/EXIT), autoloads (+AreaRouter), navigation (baked by GameArea), area swap callers, camera bounds per area, camera distance only from data, the M07.2 slice rules (the door's AreaDoor and entry), `farm_plot.gd` and `player.gd` pins with the spent-list contract. A latent checker bug fixed (module-level loops rebinding the `attrs` helper). **Mutation-tested: 40 mutations, all killed.**
- **Simulations:** `sim_area_loader.py` — M08.1 section: park/restore rules read from source; one trip keeps the same Meadow, its day, a collected discovery's timer, thirst and growth; free-and-reload shown to reset the day and respawn discoveries (exploit), kept-registered plots shown to thirst indoors, an unguarded in-place restore shown to double a crop; router double requests refused; 3,000 random sessions. `sim_slice_layout.py` — the AreaDoor on the door and the `house_door` entry (out from the door, facing out, clear of the house, in range); `scene_digest` updated in `docs/VERTICAL_SLICE_LAYOUT.md` (existing-world digest unchanged).
- **Desktop runtime (Godot 4.7.2, rendered window under Xvfb, 960×540 window of the 1920×1080 canvas, real screen touches and joystick deflection; teleports only to skip the known pre-existing NW-mound stall on the way to the house):**
  - Enter by tapping the house door: the fade covers, the swap happens at alpha 1.00 with the veil taking touches (every trip, 25-round loop included), the player stands at `home_door` (0, 1.2) facing north, camera 7.5 m, focus bounds 3 × 2 m, one navigation region (the Meadow's left the map). Exit by tapping the interior door: back at `house_door` (-19.8, 0) facing east, camera 11 m; a player zoom of 13 m before entering is restored on leaving.
  - Inside: tap-walks to both corners, the joystick stops at every wall (±3.68, ±2.68), never falls (min y 0.0); a tap during the fade reaches nothing.
  - Walking into either door with the joystick for several seconds never travels; a double tap on the door starts exactly one trip; exiting after a joystick approach + tap works.
  - Repeated entry/exit: 25 / 25 clean round trips, the same Meadow instance every time, node count back to its starting level (1276–1279, no growth), 0 orphans outdoors, points / coins / inventory identical.
  - Time of day: ~30 s indoors advanced the Meadow's day by 2.1 s (the outdoor parts of the fades), not 30 s.
  - Discoveries (after the player.gd fix): a collected Meadow Flower stays gone across 4 trips of 6 s indoors each (its respawn timer moved ~1.1 s per trip, outdoor fade time only), points unchanged; after a trip its timer still fires outdoors and the flower respawns.
  - Farm: across 17.1 s away, a thirsty plot's thirst rose +1.47 s (outdoor fade time) and a growing plot's stage timer −1.08 s; each crop shows exactly one visual; a save made indoors holds both plots; afterwards watering and growth continue normally.
  - Relaunch after saving inside: the game starts in the Meadow at `meadow_start` (0, 5), router "meadow", farm and progress as saved.
  - Pre-M08 baseline (`3d0f4aa`) vs this build, the same scripted route (flower, farm plot, house door front, house wall, south along the house, joystick to the NPC area): identical positions, timings and blocks, except 8 more nodes (door, entry, fade) and — the deliberate fix — the plot tap after the flower now prepares the soil (the baseline left it EMPTY with a script error).
  - Headless editor: the project and every new or changed scene open with no error or warning; boot shows only the 9 known `det == 0` engine errors.
- **Found while testing (pre-existing, not fixed — farming is frozen, D-11):** a thirsty plot's thirst is lost across a relaunch when it is longer than the time since boot (`FarmPlot.restore()` stamps `now − thirsty_for`, which goes negative early in a session and then reads as "not thirsty"): 20.1 s saved → not thirsty after relaunch, identical on the baseline. The NW-mound/(-6, 1.4) tap-walk stall (recorded in M07.3/M07.4) still stops a tap-walk from the start to the house. For later interiors: the parked Meadow's WorldSimulation stays connected to `FarmManager.garden_interest_changed`; nothing indoors can change garden interest in M08.1, but an interior that can must make that relay tree-safe first.
- **Pending (Android):** the fade's feel and timing; tapping the doors (the interior door sits low on the screen from the entry); thumb reach to the exit; transition performance on a phone; the 7.5 m interior framing at arm's length.
- **Files:** new `scripts/world/game_area.gd`, `scripts/world/area_definition.gd`, `scripts/world/area_door.gd`, `scripts/autoload/area_router.gd`, `scripts/ui/transition_fade.gd`, `scenes/world/HomeInterior.tscn`, `scenes/world/props/AreaDoor.tscn`, `scenes/ui/TransitionFade.tscn`, `data/areas/meadow.tres`, `data/areas/home.tres`; changed `scripts/main.gd`, `scripts/world/meadow.gd`, `scripts/interactables/interactable.gd`, `scripts/farming/farm_plot.gd`, `scripts/player/player.gd`, `scenes/Main.tscn`, `scenes/world/Meadow.tscn`, `scenes/world/props/HousePlaceholder.tscn`, `project.godot`, `tools/check_project.py`, `tools/sims/sim_area_loader.py`, `tools/sims/sim_slice_layout.py`, `tools/README.md`, `docs/VERTICAL_SLICE_LAYOUT.md`, `docs/DESIGN_DECISIONS.md` (D-31–D-35; O-11, O-12 closed), `docs/ARCHITECTURE.md`, this plan.
- **Commit:** §15.

**M08.2 — Home interior** `[~]` Implemented; desktop runtime verified; Android pending
- **Request (developer):** build the cozy 8 × 6 m Wrikshagandha home on the M08.1 architecture — walls, the low camera-side wall, warm lighting, bed, chest, desk with journal, rug, hearth, shelves, a window-light patch, navigation obstacles, HomeSlot markers, the entrance and exit door, mobile landscape camera framing. All furniture non-interactive; no rest, storage, crafting, NPC or other gameplay system.
- **Implementation:**
  - Furniture as placeholder prop scenes in `scenes/world/props/home/` (no scripts, no Area3D): `Bed`, `Hearth` (stone base, glowing firebox, mantel, chimney, kettle, a warm `FireLight`), `Shelves` (jars, books, a basket), `Desk` (an open journal, candle, ink pot), `Stool`, `Chest` — each a `StaticBody3D` with one box collider and a carving `NavigationObstacle3D` exactly over it (the M07.3 pattern: no furniture top bakes as a walkable island) — and two flat pieces without colliders: `Rug` and `WindowLight` (the window with an emissive pane on the east wall and the light patch it casts on the floor).
  - `scenes/world/HomeInterior.tscn` rebuilt: warm ambient, one room lamp, the hearth's light (no omni shadows; the directional light keeps its shadows), the 8 × 6 m room, three full walls, the low camera-side wall with door posts and the mat, `Furniture` and `HomeSlots` groups, the `home_door` entry and the EXIT door unchanged, focus bounds and the 7.5 m distance from M08.1 unchanged.
  - `scripts/world/home_slot.gd` (`HomeSlot`): a data-only Marker3D (`slot_id`, group `home_slot`) — `bed`, `hearth`, `shelves`, `desk`, `chest`, each on reachable floor in front of its furniture, facing it. Nothing reads them yet.
  - **Defect found and fixed (from M08.1):** the low south wall's collider was invisible and still 2.6 m tall, so taps on the floor in the southern part of the room hit it and did nothing (confirmed on the M08.1 commit: two of six floor taps there did nothing, a third reached the exit door's tap tolerance instead). Its collider is now 0.6 m: the player's 0.32 m capsule can't step over it, and a tap whose ray lands on it is within InputManager's walkable snap (0.6 m up, 1 m across), so it walks to the floor beside it.
  - Unchanged: every script except the new `home_slot.gd` (no M08.1 code touched), the Meadow, saves, farm, input, camera.
- **Contracts (`tools/check_project.py`, new section "home interior (M08.2)"):** HomeSlot's exact shape and that nothing reads it; the home's scripts; the exact furniture list from `scenes/world/props/home/` and the exit door as the only other instance; slots exactly the five; furniture without scripts, Area3D or instances; solids with one collider and one carving obstacle, flats without; the low wall's own collider; warm lights (red ≥ green ≥ blue), at most 3 lamps, no omni shadows. **Mutation-tested: 25 mutations, all killed** (one more — a stool moved onto open floor — survived and was dropped as not a defect).
- **Simulation (new `tools/sims/sim_home_layout.py`):** the room; furniture inside, no overlaps, carve = collider footprint and at least its height; the window on a wall and its patch on the floor; 5 cm walkability with the agent's radius — 29.2 m² of free floor in one connected area, the exit door and every slot reachable; slots 0.6–0.8 m from their furniture, facing it; camera framing at 16:9, 20:9 and 4:3 (the whole room, all furniture and the exit door on screen from the entry; the player within the screen's safe band from all 11,677 reachable spots and never hidden by furniture; slots, entry and door tappable; 0.6 % of the floor hidden behind furniture; taps landing on the low wall's collider always within snap range — a full-height collider is rejected).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps and joystick):**
  - Screenshots from the entry and every slot at 16:9 (1920 × 1080), 20:9 (2400 × 1080) and 4:3 (1920 × 1440): the whole room reads at once — shelves, hearth and bed against the far wall, desk and stool on the west, window, light patch and chest on the east, the rug in the middle, the door and mat at the bottom; the player stays in view; the fire light was toned down after the first pass washed out the chimney.
  - The exit door is the room's only Interactable; the navigation region carves every solid piece (closest walkable point 0.75–1.4 m from their centres).
  - Tap-walks reach all five slots; the joystick pushed into each piece from its slot stops against it (never climbs, y 0.0); a joystick sweep of the room never falls or sticks.
  - Taps on furniture: on the bed or desk top nothing happens; on the hearth, shelves, stool, chest walk up to their front; on the rug or the window's patch walk there.
  - Six floor taps against the south wall walk to within 0.03–0.27 m of the spot (before the fix: nothing, on the same spots); the joystick stops at the low wall at every x and at the door gap, and walking into the exit never travels.
  - Regression (the M08.1 phases on this build): enter/exit by tap and after a joystick approach, the swap at alpha 1.00 with touches blocked, entry and exit positions and facing, 7.5 m / 11 m / a 13 m zoom given back, double tap = one trip, no walk-in trips; 25 / 25 round trips with the node count back to 1276; time of day paused indoors; a collected flower stays gone across 4 trips (its timer moves ~1.1 s per trip); the farm's thirst +1.56 s and growth −1.07 s over 17.3 s away; relaunch from inside starts at `meadow_start`; the baseline route identical to M08.1; no script error in any run. About 32 fps inside the furnished room under software rendering.
  - Headless editor: the project and every new scene open without errors or warnings.
- **Pending (Android):** reading the furniture at arm's length on a phone; fps inside the furnished room on a device; the window patch and fire light on a real screen; tapping near the south wall with a thumb.
- **Files:** new `scripts/world/home_slot.gd`, `scenes/world/props/home/{Bed,Chest,Desk,Hearth,Rug,Shelves,Stool,WindowLight}.tscn`, `tools/sims/sim_home_layout.py`; changed `scenes/world/HomeInterior.tscn`, `tools/check_project.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, this plan.
- **Commit:** §15.

**M08.2a — Meadow route-stall fix** `[~]` Implemented; desktop runtime verified; Android pending
- **Why (developer, after the post-M08.2 audit):** a tap-walk from `meadow_start` toward the house (and the NPC spot, M08.3's) stalled near (-6, 1.4) every time — every M08.1/M08.2 probe teleported past it — and walks toward the terraced mounds jittered (recorded in M07.3/M07.4). Fix the underlying problem: no waypoints, no special routes, Player/InputManager untouched.
- **Diagnosis (desktop probe):** no obstacle there — the only collider is the flat ground. The baked navigation mesh floated 0.40–0.62 m above the ground around (-12…-6, 0…4) (the NW mound's slope smeared into the ground polygons), 0.30 m elsewhere. The player's NavigationAgent3D advances to its next path point only within `path_desired_distance` (0.4 m) **in 3D**; with the point 0.48 m above the player's feet it was never reached and the player circled it until the 1 s stall timer ended the walk. Cause: 0.25 m cells (the mesh sits up to two cells above a surface — 0.30 m measured) plus Godot's default detail error (1 m). Second, at the mounds: the mesh treated the 0.15 m tiers as climbable (`agent_max_climb` 0.25) though the player's capsule can only ride up ≈ 0.065 m (radius 0.32, floor angle 0.65 rad, no step-up) — the joystick can't climb them either (identical on the pre-M08 baseline) — so walks across a mound stalled at the first tier; a 0.1 m climb still let the voxel-quantised tier through.
- **Fix (navigation settings only, both areas, shared):** `cell_height` 0.25 → **0.1** with the navigation map's `3d/default_cell_height=0.1` (`project.godot`); detail sampling **1 m / 0.05 m**; `agent_max_climb` 0.25 → **0** (every walkable surface here is flat). Cell size, agent size, the bake from the `navigation_source` group, NavigationObstacle3D carves, Player, InputManager and every scene's geometry unchanged. The mounds' tops stay unreachable as they always were — now the mesh agrees (paths route round, a tap on a top ends cleanly at the nearest reachable point); whether to make them reachable is open question **O-15**.
- **Contracts:** `tools/check_project.py` — `NAV_PINS` re-pinned (cell height 0.1, climb 0, detail 1 m / 0.05 m) for every area; `project.godot` keeps the map's cell height at 0.1 and its cell size at the default. New `tools/sims/sim_nav_height.py` — every area shares the settings and the map matches; worst-case path-point height (2 cells + detail error = 0.25 m) ≥ 0.1 m under the agent's 0.4 m reach (the pre-M08.2a settings shown to fail: 1.50 m); climb a whole number of cells; every mound tier either within the capsule's step or taller than the climb plus one cell (0.25 m and 0.1 m climbs shown to fail); the agent's size matches. **Mutation-tested: 10 mutations, all killed** (old cell height, default detail error, detail sampling off, map mismatch, map setting removed, climb 0.25, climb 0.1, the home diverging, a shorter agent reach — plus a benign control that correctly survives).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps, no teleports for routes):**
  - Navigation mesh vs the real surface over the whole Meadow (1 m grid, 3,612 walkable points): mean 0.200 m, worst 0.200 m above the surface, none above 0.3 m (before: up to 0.62 m).
  - From `meadow_start` by tapping: the **house door**, **NpcSpot**, the farm, the pond edge, Wild Mint from the shallow edge, the NW mound's east side, the Overlook's base, the forest trailhead, the Golden Leaf and the Ancient Seed — **10 / 10 arrive, 0 stalls**. The traced walk past (-6, 1.4) now arrives at its target.
  - Taps on mound tops: the walk ends at the end of its path (no stall timer, no sliding along a tier).
  - Regression (the M08.1/M08.2 phases on this build, no script error in any): area transitions (swap at alpha 1.00 with touches blocked, entry/exit positions, zoom, double tap = one trip, no walk-in trips); 25 / 25 round trips, node count 1276 → 1276; Meadow parked (same instance, time of day paused); discovery anti-respawn (timer ~1.1 s per trip, points unchanged); farm pause (thirst +1.42 s, growth −1.07 s over 17.1 s away); relaunch from inside at `meadow_start`; the home interior (all five slots by tapping, south-wall taps walk, furniture taps as before); the baseline route. The house-door walks the probes used to teleport past now arrive by tapping.
  - Headless editor: the project, the Meadow, the home and Main open without errors or warnings.
- **Pending (Android):** route feel on a phone; navmesh bake time with the finer cells (desktop: no visible delay).
- **Files:** `scenes/world/Meadow.tscn`, `scenes/world/HomeInterior.tscn` (NavigationMesh settings), `project.godot` (`[navigation]`), `tools/check_project.py`, new `tools/sims/sim_nav_height.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (O-15), this plan.
- **Commit:** §15.

**M08.3 — NPC framework** `[~]` Implemented; desktop runtime verified; Android pending
- **Decisions (developer, approved before implementation → D-36):** one neutral placeholder villager, explicitly not a Rishi (R-01–R-07 stay open); at the existing `NpcSpot` beside the house; idle plus a ~2 m wander, stopping and facing the player within ~4 m, no schedules; the existing interaction pipeline (tap → walk into range → `interact()` → TALK), Player/InputManager NPC-unaware; `TALK = 10` appended; solid collision that never breaks navigation; one greeting from `NpcDefinition` in a new lightweight speech panel (bottom-centre between the thumb zones, shared theme, safe area, 120 px ✕, walking away closes it, built for M08.4 to extend); `NpcDefinition` data in `data/npcs/`; no NPC save state (`SAVE_VERSION` 5); the NPC pauses with the parked Meadow; furniture stays data-only.
- **Implementation:**
  - `scripts/npc/npc_definition.gd` (`NpcDefinition`: `id`, `display_name`, `greeting`, `wander_radius`) and `data/npcs/villager.tres`.
  - `scenes/npc/Npc.tscn` + `scripts/npc/npc.gd` (`Npc`, a CharacterBody3D on the world layer — solid, never in the static bake): idles 2.5–5.5 s, then walks (0.9 m/s, its own NavigationAgent3D on the area's map) to a random walkable point within the definition's radius of where it was placed, ≥ 1.5 m from every AreaEntry; holds still and faces the player from the tap that chooses it and while the player is within 4 m; steps aside to one committed side (the other if blocked by its leash or a door) when a player is about to walk into it (≤ 1 m, heading at it) or presses against it (≤ 0.75 m). Placed as `VerticalSlice/NpcSpot/Villager` in `Meadow.tscn` (the marker is its authored position).
  - `scripts/npc/npc_talk.gd` (`NpcTalk`, an Interactable on the interactables layer with the shared Indicator): offers TALK; `interact()` opens the SpeechPanel with the definition's name and greeting; `set_highlighted(false)` closes it.
  - `scenes/ui/SpeechPanel.tscn` + `scripts/ui/speech_panel.gd` (`SpeechPanel`, group `speech_panel`) in the HUD, docked by `_apply_safe_area()` like the seed picker; it holds the conversation's only state (its speaker), opens once per speaker, closes on the ✕, for its own speaker, or when the speaker leaves the tree (the Meadow parked).
  - `scripts/interactables/interactable.gd`: `TALK = 10`; a read-only `is_tap_selected()` (Player alone sets the selection).
  - **No autoload** (the brief asked whether a global conversation state was needed): the panel owns the state and NpcTalk reaches it through its group, so nothing global was added.
  - Unchanged: Player, InputManager, Main, AreaRouter, GameArea, saves, farming, inventory, wallet, points, the camera, furniture.
- **Two issues found by testing and fixed during the milestone:** (1) the model showed an NPC that only stops on proximity can drift up to ~4 m across its wander disk before the player is close, so the player could arrive at an empty spot (5 of 4,000 random approaches) — it now holds still from the tap; (2) a walk whose straight line crossed the NPC deadlocked on its body (it moves, so the mesh can't carve it) — the step aside fixed it, then a contact rule (head-on the collision cancels the player's velocity), a fallback side (near the door entry) and a committed side (it dithered across the player's line) made it reliable.
- **Contracts (`tools/check_project.py`, new section "NPC framework (M08.3)"):** NpcDefinition's fields; each NPC file valid and never a Rishi; exactly the villager; Npc exports only its definition; notice beyond the interaction reach, step-aside at contact range, slow walk, leash, door clearance; stops and faces the player once tap-selected or within notice; wander targets from the area's own map within the radius, clear of doors; no navigation of its own; the step-aside rule; no save/game-system/travel/Player-internals access; no script names the NPC or its words; the Npc scene's solid body, agent and talk Interactable; NpcTalk's greeting-from-data and walk-away close; TALK = 10 with earlier verbs unchanged; `is_tap_selected()` read-only and never overridden; exactly one NPC at NpcSpot with no own transform; the SpeechPanel's non-modal bottom-centre dock, 120 px ✕, speaker state and safe-area docking; no global conversation state. Deliberate updates: verbs (NpcTalk TALK), UI scenes (SpeechPanel joins the shared-theme checks), the VerticalSlice NPC exception, `HUD.tscn` re-pinned, the NPC's `_physics_process` in the per-frame pin. **Mutation-tested: 38 mutations, all killed.**
- **Simulations:** new `tools/sims/sim_npc.py` (approach over 4,000 random cases never misses — proximity-only stopping shown to miss 5, never stopping shown to miss; facing ≤ 25° by 0.5 s; closes at 2.9 m; wander targets home-bound and clear of entries; walks across the NPC pass with the step aside, never overlapping, within the leash, and lock without it); `sim_slice_layout.py` (the villager is the NPC spot's only child, at the spot; `scene_digest` updated in `docs/VERTICAL_SLICE_LAYOUT.md`, the existing-world digest unchanged).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps and joystick):**
  - Wander (30 s, player far): 5.4 m walked, at most 1.33 m from its spot, ≥ 1.83 m from the house_door entry, always on the mesh.
  - The full flow from every on-screen start (4 starts; 2 more start where the NPC is off screen, untappable for a player too): tap → `interact(NpcTalk)` → the player walks up → the NPC stands still (speed 0, 0 m drift after noticing, 0 m from where it was tapped) and faces the player (0.0–0.1°) → TALK → "Villager — Oh, hello! It's a calm day in the meadow, isn't it?" within 1.0–3.3 s, from 2.4 m → walking away closes it at 2.9 m.
  - A double tap opened it once; five rapid taps while talking opened nothing new; one panel in the HUD; the ✕ (120 × 120 canvas px) closes it.
  - Collision: the joystick into the NPC stops at 0.64 m centre to centre (the two capsules), never overlapping, player y 0.0; **10 / 10** walks whose straight line crosses the NPC arrive (closest approach 0.64–0.68 m).
  - The house door beside it: talking, then entering, closes the panel; the NPC is out of the tree (parked) while indoors, back as the same instance at the same spot; 10 talk + house cycles — every greeting shown, one NPC, node count 1296 → 1296; points, coins, inventory and farm unchanged.
  - Screenshots at 1920 × 1080, 2400 × 1080 and 1920 × 1440: the panel bottom-centre (880 × 226), clear of the joystick and 🎒, the player and the villager in view above it; with simulated cut-outs (110 px left, 60 px right, 70 px gesture bar) it moves up 70 px and right 25 px, exactly by the insets.
  - Regression (M08.1/M08.2/M08.2a phases on this build, no script error in any): 10 / 10 Meadow routes by tap, mesh 0.200 m above the surface; transitions (swap at alpha 1.00, double tap one trip, no walk-in trips); 25 / 25 round trips, 1296 → 1296 nodes; discovery anti-respawn (~1.1 s per trip, points unchanged); farm pause (+1.45 s thirst, −1.06 s growth over 17.2 s); the home (all five slots, south-wall taps); relaunch at `meadow_start`; the baseline route.
  - Headless editor: the project and every new or changed scene open without errors or warnings.
- **Pending (Android):** arm's-length readability of the panel; how tapping the villager feels; thumb reach to the ✕; NPC movement smoothness; transition/NPC performance on a phone; the real safe area.
- **Files:** new `scripts/npc/npc.gd`, `scripts/npc/npc_definition.gd`, `scripts/npc/npc_talk.gd`, `scripts/ui/speech_panel.gd`, `scenes/npc/Npc.tscn`, `scenes/ui/SpeechPanel.tscn`, `data/npcs/villager.tres`, `tools/sims/sim_npc.py`; changed `scripts/interactables/interactable.gd`, `scripts/ui/hud.gd`, `scenes/ui/HUD.tscn`, `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-36), `docs/VERTICAL_SLICE_LAYOUT.md`, this plan.
- **Commit:** §15.

**M08.4 — Minimal data dialogue** `[~]` Implemented; desktop runtime verified; Android pending
- **Scope (developer brief → D-37):** the plan's "conditions, outcomes" narrowed to a minimal data-driven dialogue: a short sequence of lines with explicit progression and a clear end, through `NpcDefinition` and new dialogue data only; the M08.3 `SpeechPanel` extended, not replaced; no relationships, affection, quests, requests, services, schedules, save state or branching; TALK = 10 and every verb unchanged; tap → walk → interact unchanged; the NPC still and facing the player while talking; the panel non-modal and safe-area aware; only the dialogue control advances; walking away or entering the house closes it; rapid taps never duplicate it; `SAVE_VERSION` 5; furniture not interactive; no global ConversationManager.
- **Audit before changing anything:** M08.3's panel held only its speaker (`open(speaker, name, text)`, a ✕, `close_for`, closed on the speaker's `tree_exiting`); `NpcDefinition` had one `greeting`; NpcTalk opened it from `interact()` and closed it from `set_highlighted(false)`; the HUD docked the panel in `_apply_safe_area()`; Player and InputManager pinned; the NPC holds still from the tap and within 4 m (> 2.9 m reach). The extension needed no change to any of those boundaries.
- **Implementation:**
  - New `scripts/npc/dialogue_definition.gd` (`DialogueDefinition`: exactly `id` and ordered `lines`, no logic) and `data/dialogues/villager_hello.tres` (three lines; not a Rishi).
  - `scripts/npc/npc_definition.gd`: `greeting` replaced by `dialogue: DialogueDefinition`; `data/npcs/villager.tres` refers to `villager_hello`.
  - `scripts/ui/speech_panel.gd` / `scenes/ui/SpeechPanel.tscn`: the panel keeps the conversation's whole state (speaker, lines, index). `open(speaker, name, lines)` starts at line 1 (a no-op for the speaker already shown); `advance()` (only from the new Next button — 220 × 120 primary, never focused, "Next ▸", "Goodbye" on the last line) shows the next line or, past the last, ends complete; a "n / total" caption; the ✕, `close_for` (walking away) and the speaker leaving the tree end it early; every end goes through `_end()`, which emits the panel's one signal `conversation_ended(speaker, completed)` — the M08.5 hook, with no listener yet. Wider sheet (1068 px) for two-line text; same dock.
  - `scripts/npc/npc_talk.gd`: offers TALK while the dialogue has lines; `interact()` opens the definition's dialogue.
  - **No ConversationManager / autoload:** the panel owns the state; nothing global was added.
  - Unchanged: Player, InputManager, Main, AreaRouter, `npc.gd`, `Npc.tscn`, `hud.gd`, `HUD.tscn`, the Interactable base, saves, farming, inventory, wallet, points, furniture.
- **One issue found by testing and fixed during the milestone:** the panel grew 22 px on the last line ("Goodbye" is wider than "Next ▸"), shifting the sheet; the Next button's minimum width now fits both (the sheet stays 1068 px on every line).
- **Contracts (`tools/check_project.py`, new section "dialogue (M08.4, D-37)"; NPC section updated):** DialogueDefinition is exactly id + lines; each dialogue file valid (id = file name, 2–8 lines of ≤ 120 characters, never a Rishi); NPC dialogues live in `data/dialogues/`; NpcTalk opens the definition's dialogue; the panel's only signal; `open()` start/no-op rules; `advance()`; Next-only progression (no input handler in the panel, no other `advance()` caller); `_end()` the single emit and `close()` delegating to it; the Next/Goodbye texts and progress caption; no `conversation_ended` listener yet; the Next button's type, theme and focus. **Mutation-tested: 30 mutations, all killed** (any-tap / unhandled-input / re-tap advance, restart on re-tap, double emit on close and on completion, silent close, silent end, a listener, a branch field, a condition function, one-line / over-long / Rishi / mis-named dialogue, Next unwired, the Goodbye and Next texts, no Goodbye on the last line, no progress, hard-coded lines, off-by-one end, no index reset, no close on the speaker leaving, no walk-away close, focusable or small Next, TALK ≠ 10, `SAVE_VERSION` 6, an NPC without dialogue — the two text mutations first survived and the texts are now pinned). Re-checked M08.3 mutations (tap hold, notice distance, door clearance, TALK verb) still killed.
- **Simulations:** new `tools/sims/sim_dialogue.py` (20,000 random sessions; restart-on-retap, silent close, double announce and any-tap-advance designs shown to break; the reach 2.9 m < notice 4.0 m); every other simulation unchanged and passing.
- **Desktop runtime (Godot 4.7.2, rendered window, real taps):**
  - Tap the villager → the player walks up → line 1 "1 / 3" with "Next ▸"; the NPC at speed 0, facing error 0.0°, 2.43 m away.
  - Next → line 2, Next → line 3 with "Goodbye"; Goodbye closes it, ended once, complete.
  - Five rapid taps on the villager mid-conversation: no new conversation, the line unchanged. Touches on the sheet and the progress caption: nothing; a touch on a mouse-ignoring HUD label passes to the world as a move (as before M08.4) and never advances the line.
  - Wander resumes 3.3–3.8 s after the player leaves (idle 2.5–5.5 s).
  - Talking again starts at line 1; walking away mid-conversation closes it (ended, not complete) at 2.91 m; entering the house mid-conversation closes it and parks the NPC; back outside, talking starts at line 1; the ✕ closes it. 4 conversations, 4 endings; points, coins, items and discoveries unchanged.
  - Safe area: at 1920 × 1080, 2400 × 1080 and 1920 × 1440 the sheet (1068 × 268, 24 px above the bottom edge) is clear of the joystick and 🎒 on every line; with simulated cut-outs (110 px left, 60 px right, 70 px gesture bar) it moves up and right with them, still clear (closest: 72 px from the joystick at 4:3).
  - Regression (M08.1/M08.2/M08.2a/M08.3 phases on this build, no script error in any): NPC (approach from every on-screen start, 10 talk + house cycles, one NPC, same instance, no side effects), the NPC crossing trace, 10 / 10 Meadow routes, mesh 0.200 m above the surface at all 3,612 grid points, mound climb blocked and mound paths, transitions (swap at alpha 1.00, veil blocks taps, no walk-in trips), 25 / 25 round trips with the same Meadow, the home (all five slots, chest path, south-wall and door-gap taps), farm pause (+1.60 s thirst, −1.05 s growth over 17.4 s), discovery anti-respawn (4 trips, points unchanged), relaunch at `meadow_start` with the farm restored.
  - **Baseline comparison (the M08.4 gate):** D, B, L, NPC and a scene-tree audit run on a clean copy of `ed6ca58` (M08.3) and on this tree with the same probe, start state and timing. Every mismatch reproduced on M08.3 or was explained, and none is an M08.4 regression (details under "Pre-existing issues" below). Node counts: the M08.4 tree has exactly 2 more nodes at boot (1298 vs 1296), the new `NextButton` and `ProgressLabel`. The other ±3 ("1301 → 1298") is the ambient `BirdSilhouette` (3 nodes), which `BirdFlyoverSpawner` spawns at random intervals; it showed up in the M08.3 run as well (B: 1296 → 1299). Steady state 1298 → 1298, so there's no leak and the NPC contract is unchanged.
  - Headless editor: the project and every changed scene open without errors or warnings; the dialogue and NPC data load.
- **Pre-existing issues found by the baseline comparison (documented, not fixed; all reproduce identically on M08.3 `ed6ca58`):**
  - *L — tap-walk after the loop times out* — **probe/test artifact, pre-existing.** The probe's goal (-12, 4) isn't on the navigation mesh: it sits on the foot of the north-west mound, and the closest walkable point is (-11.86, 2.01), 2.0 m away, beyond the probe's 0.8 m arrival radius. So successive taps resolve to alternating sides and the 30 s wall-clock limit runs out. The tap-by-tap trace (targets and player positions) is identical on both commits; only the wall-clock cut-off falls one tap apart.
  - *B — the joystick to the NPC area is blocked 1.69 m short* — **pre-existing M08.3 behaviour (player physics plus the probe target), not navigation.** The joystick walks a straight line and doesn't path-find (by design); that line runs into `Vegetation/Bush4`'s collider at (-13, 2), stopping at (-13.08, 2.70) on both commits. The goal is also off the mesh (above).
  - *D — the flower hasn't respawned after "the remaining time"* — **environment/software-rendering artifact; the respawn behaviour is correct.** The spawn Timer runs on game (process) time; the probe waits on the wall clock. At ~17 fps under software rendering, game time falls behind the wall clock: after a 45.5 s wall-clock wait the timer still had 6.8 s (M08.4) / 7.7 s (M08.3) left. The flower respawned once that remaining game time had passed (8.4 s / 9.4 s more wall clock). There was no early respawn on any house trip.
  - *M08.3 coverage gap (found re-checking M08.3 mutations):* removing the line that keeps a fallback step-aside side committed (`_yield_side = candidate`) isn't caught by the checker or `sim_npc`; only the primary side's commit is. Behaviour today is correct. Left for a later NPC milestone, outside M08.4's scope.
  - *A touch on a mouse-ignoring HUD label (e.g. Discoveries) goes to the world as a move* — the M06.3 HUD design (its containers ignore the mouse). The conversation never advances from it.
- **Pending (Android):** arm's-length readability of two-line text; thumb reach to Next / Goodbye and the ✕; the real safe area; how a three-line conversation feels in play.
- **Files:** new `scripts/npc/dialogue_definition.gd`, `data/dialogues/villager_hello.tres`, `tools/sims/sim_dialogue.py`; changed `scripts/npc/npc_definition.gd`, `scripts/npc/npc_talk.gd`, `scripts/ui/speech_panel.gd`, `scenes/ui/SpeechPanel.tscn`, `data/npcs/villager.tres`, `tools/check_project.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-37), this plan.
- **Commit:** §15.

**M08.5 — Relationships** `[~]` Implemented; desktop runtime verified; Android pending
- **Audit, then decisions (developer, approved before implementation → D-38):** the audit found the plan requires persistence ("Survives relaunch") and D-17 requires a version bump for any new or reshaped saved data, so implementation stopped until the bump was approved. Approved: save v6 with a new `relationships` section and a 5 → 6 step that rewrites nothing; one whole-number friendship per NPC id, default 0, clamped 0–10, no other stat; a dedicated `Relationships` autoload (state must outlive the parked Meadow, and every saved system is an autoload SaveManager calls; GameState stays thin); +1 for a completed conversation (`conversation_ended(…, completed = true)`), at most once per calendar day per NPC on DailyDiscoveryManager's date source, nothing for ✕ / walking away / entering the house, saved at once through GameState; NpcTalk is the hook's listener and reports the stable `NpcDefinition.id`; nothing shown to the player; unknown ids and invalid values dropped or clamped following the existing save validation. Out of scope: gifts, requests, services, schedules, romance, relationship effects or rewards, branching/conditional/relationship-based dialogue, furniture mechanics, other NPC persistence.
- **One consequence recorded with D-38:** the once-a-day rule must survive a relaunch, so each NPC's record also keeps the day friendship last rose (`last_gain_date`), as DailyDiscoveryManager keeps `completed_date`. It's bookkeeping for the approved rule, not a relationship stat.
- **Implementation:**
  - New `scripts/autoload/relationships.gd` (`Relationships`, registered after ExplorationManager, before SaveManager/GameState): `friendship_changed(npc_id, friendship)`, `MAX_FRIENDSHIP` 10, known NPC ids from `data/npcs/` (via ResourceDirectory), `get_friendship`, `record_completed_conversation` (unknown → nothing, already today → nothing, at 10 → nothing, else +1, day recorded, announced), `get_save_data` / `apply_save_data` (known ids only, malformed records dropped with a warning, clamp, nothing announced).
  - `scripts/autoload/save_manager.gd`: `SAVE_VERSION` 6, the `relationships` section (dictionary type), saved and loaded, step 5 → 6 `pass`; header records why.
  - `scripts/autoload/game_state.gd`: saves on `Relationships.friendship_changed`.
  - `scripts/npc/npc_talk.gd`: connects once to the panel's `conversation_ended` from `interact()`; its own completed conversation → `Relationships.record_completed_conversation(npc.definition.id)`.
  - `scripts/ui/speech_panel.gd`: comment only (who hears the hook). `project.godot`: the autoload.
  - Unchanged: Player, InputManager, Npc, the HUD, SpeechPanel behaviour, dialogue data, TALK = 10, farming, inventory, wallet, points, exploration, areas, furniture.
- **Contracts (`tools/check_project.py`, new section "relationships (M08.5, D-38)"):** Relationships' exact shape and API; known ids from `data/npcs/`; the order of `record_completed_conversation`; one emit, never on load; the state written only by a gain and on load; the date code identical to DailyDiscoveryManager's; load validation (known ids, malformed dropped, clamp, silent); the save shape; Relationships touches no other system, no node, no dialogue; only SaveManager saves/loads it, only NpcTalk reports, only GameState listens, nothing else reads or shows friendship; Player, InputManager, the panel, `npc.gd` and the HUD never mention it; NpcTalk's guarded connect and its own-completed-only filter by definition id; SaveManager v6 (section, type, step 5 `pass`); GameState saves on a rise. Deliberate updates: the autoload list; `save_manager.gd` and `game_state.gd` re-pinned; the M08.4 rule "no listener yet" becomes "exactly one listener, NpcTalk". Simulations updated deliberately: `sim_save_versioning` (section, step 5, round trip), `sim_economy` (the new autosave trigger, which pays nothing), `sim_repeat_rewards` / `sim_selling` (their version pins become ≥ 5). **Mutation-tested: 37 mutations, all killed** (one — a second listener connected from NpcTalk's `_ready()` — first survived; NpcTalk is now held to exactly one `conversation_ended.connect`), with `save_manager.gd` and `game_state.gd` re-pinned after each mutation so only semantic contracts or simulations can catch it. They cover no unknown-id check, no daily limit, no cap, cap 20, +2, the day not recorded, no announcement, announcing on load, no clamp on load, keeping unknown ids, the load not clearing, the day not saved, a UTC date, hard-coded or name-derived known ids, an extra stat, a points reward, Relationships saving itself, counting any end, any speaker, keying by node name, an unguarded connect, friendship in the dialogue, the panel / HUD reporting or showing friendship (each with and without an NPC literal), a second listener, no save on a rise, the section not saved / not loaded / wrong type, the version not bumped, a migration that rewrites data, and the autoload removed. The M08.4 suite was re-run on this code: 30 / 30 killed (its version mutation now 6 → 7).
- **Simulations:** new `tools/sims/sim_relationships.py` (20,000 random multi-day sessions with relaunches; scripted default/gain/early-end/same-day/next-day/cap/unknown-id/round-trip/v5-migration/malformed cases; count-any-end, no-daily-limit, forget-the-day and no-clamp designs shown to break); every simulation passes (24).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps):**
  - Fresh start: friendship 0, no save file. Tap the villager → walk up → Next, Next, Goodbye → friendship 1, exactly one `friendship_changed` (`villager=1`), and the save on disk already reads `v6 … {"villager":{"friendship":1,"last_gain_date":"2026-10-03"}}`.
  - Closing early with the ✕ and by walking away: friendship stays 1, no change announced. A second completed conversation the same day, after 5 rapid re-taps on the NPC mid-conversation (0 new opens): stays 1.
  - Next day (the probe moves the saved gain date back; the game reads the system date): completed → 2 (`villager=2`), saved.
  - Into the house and back: friendship 2 throughout; the NPC parked indoors, the same instance outside; the dialogue still opens at line 1 afterwards. Points, coins, items, discoveries, plot states, farm counts and milestones identical before and after.
  - Relaunch on the same save: friendship 2 for `villager`, save v6. A completed conversation the same day leaves it at 2 (the day is saved).
  - Migration: a real v5 save written by the M08.4 build (`e971842`, a planted plot and spent seed) loads on this build with friendship 0 and the same points, items, plots, counts and milestones. Its next save is v6 with an empty `relationships` section, and every other section is unchanged except one existing farm field (below; identical on the M08.4 build).
  - Regression (every M08.1–M08.4 phase on this build, no script error in any):
    - M08.4: the dialogue phase is unchanged (tap → line 1, Next, Next, Goodbye; re-taps and stray touches change nothing; walking away, entering the house and the ✕ close it; wander resumes).
    - M08.3: NPC approach and 10 talk + house cycles (one NPC, same instance, no side effects); the crossing trace.
    - M08.2a: 10 / 10 Meadow routes; mesh 0.200 m above the surface at all 3,612 grid points; mounds blocked to climbing; mound paths.
    - M08.1/M08.2: transitions; 25 / 25 round trips; the home (all slots, chest path, south-wall and door-gap taps); farm pause; discovery anti-respawn; relaunch with the farm restored.
    - Safe area: the speech panel is clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs.
    - Compared with the M08.4 baseline: L, D and B give the same results as on `e971842` (pre-existing, M08.4 record). The node count is exactly one more (1299 vs 1298), the `/root/Relationships` autoload node. A +3 seen once late in the NPC phase is the random `BirdSilhouette` flyover; a repeat run held 1299 → 1299.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues seen while testing (not fixed; reproduced on `e971842`):**
  - Loading and re-saving a v5 save resets a thirsty plot's `thirsty_for` (11.738 → −1.0) on the M08.4 build exactly as on this one. This is the farm thirst-across-relaunch issue already recorded in M08.1 (farming frozen, D-11), not the migration.
  - `docs/ARCHITECTURE.md`'s autoload table still calls ExplorationManager "not saved" (stale since M05.2's `exploration` section). Left as is.
  - The D/B/L probe mismatches recorded in M08.4 still apply.
- **Pending (Android):** a relaunch on a device keeps friendship and the day; a backgrounded/killed app keeps a just-earned point (it is saved at once); the device's local date at midnight; that nothing relationship-related appears on screen.
- **Files:** new `scripts/autoload/relationships.gd`, `tools/sims/sim_relationships.py`; changed `project.godot`, `scripts/autoload/save_manager.gd`, `scripts/autoload/game_state.gd`, `scripts/npc/npc_talk.gd`, `scripts/ui/speech_panel.gd` (comment), `tools/check_project.py`, `tools/sims/sim_save_versioning.py`, `tools/sims/sim_economy.py`, `tools/sims/sim_repeat_rewards.py`, `tools/sims/sim_selling.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-38), this plan.
- **Commit:** §15.

**M08.6 — Requests** `[~]` Implemented; desktop runtime verified; Android pending
- **Audit, then decisions (developer, approved before implementation → D-39):** the plan asks for one request, world-driven and without quest markers, and the pillars rule out a conventional quest grind. The checked records and contracts allowed it without conflict. Two records change wording, recorded in D-39: D-22's per-definition amounts now include requests, and D-37's last button may read "Give" for a hand-over.
  - Approved: save v7 with a `requests` section (step 6 → 7 rewrites nothing); a dedicated `Requests` autoload; one request, the villager asking for 2 River Stones (placeholder content, not a Rishi); acceptance by finishing the offer, with no Accept button.
  - Reward: 20 Wriksha Points from `RequestDefinition.reward_points` at one checked pay site — no coins, items or friendship bonus.
  - Conversations: chosen whole (offer / pending / hand-over / usual) and locked while open; the hand-over's last button reads "Give" through an optional `SpeechPanel.open()` label; ✕ never completes.
  - The HUD's existing card ("✓ Request Complete"); no quest log, tracker or marker.
  - A malformed saved state for a known request counts as completed; unknown ids are dropped; D-38 unchanged; GameState saves on acceptance and completion; single-quality items only.
- **Implementation:**
  - New `scripts/npc/request_definition.gd` (`RequestDefinition`: id, npc_id, item_id, quantity, reward_points, offer / pending / hand-over dialogues; no logic). New data `data/requests/villager_stones.tres` (villager, `river_stone` × 2, 20 points) and three ordinary dialogues, `villager_stones_offer` / `_pending` / `_handover`.
  - New `scripts/autoload/requests.gd` (`Requests`, after Relationships):
    - `conversation_for(npc_id)`: offer / pending / hand-over, or nothing.
    - `accept()`: once.
    - `complete()`: accepted → items held → `Inventory.remove()` → completed → `PointsManager.add_points(reward_points)` → `request_completed`.
    - Save and load: unknown ids dropped; malformed counts as completed; nothing announced.
    - Only valid requests are used: a real NPC, a real single-quality item, quantity 1–9, reward ≥ 1, one per NPC.
  - `scripts/npc/npc_talk.gd`: asks Requests for the conversation only when none of its own is open (the lock), labels the hand-over "Give", and on its own completed conversation accepts (offer) or completes (hand-over) before the unchanged Relationships report.
  - `scripts/ui/speech_panel.gd`: `open(…, end_text := "Goodbye")`, set when a conversation starts and reset when it ends; the panel knows nothing of requests.
  - `scripts/ui/hud.gd`: `request_completed` → the usual card ("✓ Request Complete", "Smooth River Stone ×2", "+20 Wriksha Points").
  - `scripts/autoload/save_manager.gd`: `SAVE_VERSION` 7, the `requests` section, step 6 `pass`. `scripts/autoload/game_state.gd`: saves on `request_accepted` and `request_completed`. `project.godot`: the autoload.
  - Unchanged: Player, InputManager, the camera, FarmManager/FarmPlot, Main and area parking, furniture, Relationships, `DialogueDefinition`, `NpcDefinition`, Npc, Inventory, Market, Wallet, PointsManager.
- **Contracts (`tools/check_project.py`, new section "requests (M08.6, D-39)"):**
  - RequestDefinition's exact fields; exactly one valid request, at most one per NPC.
  - Requests' exact shape and API; `complete()`'s checked → removed → recorded → paid → announced order (one removal, no addition, one payment); `accept()` once; the state written only by accept / complete / load, each announced once.
  - Load validation (unknown dropped, malformed → completed, silent); `conversation_for()`'s four outcomes; validity rules; Requests touching no coins, friendship, saving, nodes or UI.
  - Who may call what: only SaveManager saves/loads, only NpcTalk drives, only GameState hears acceptance, only GameState and the HUD hear completion. Player, InputManager, the panel, `npc.gd`, Relationships, Inventory, Market and the Wallet never mention requests.
  - NpcTalk's lock, "Give" label and own-completed-only accept/complete; the HUD's exact card; save v7; GameState saving on both.
  - Deliberate updates: the autoload list; `save_manager.gd` / `game_state.gd` re-pinned; item writers and points pay sites gain `Requests.complete()`; the panel's `open()` / last-button rules; M08.5's NpcTalk rule (the request step before the unchanged Relationships report) and its v6 rule (now ≥ 6).
  - Simulations updated deliberately: `sim_save_versioning` (section, step 6), `sim_economy` (the request registered as a once-ever source, its amount snapshotted, two autosave triggers), `sim_points_coins` (10 audited pay sites), `sim_relationships` (NpcTalk's reworked handler, version ≥ 6).
  - **Mutation-tested: 53 mutations, all killed**, with `save_manager.gd` and `game_state.gd` re-pinned after each, so only semantic contracts or simulations can catch them. One (a HUD acceptance listener) was first caught only by an unrelated rule; re-tested with a named handler, the request rule caught it. The earlier suites were re-run on this code: M08.5 37 / 37 and M08.4 30 / 30 killed (four mutations whose target text changed in M08.6 were ported to the new lines, and the version mutations moved to v7).
- **Simulations:** new `tools/sims/sim_requests.py`:
  - scripted offer / ✕ / accept / pending / hand-over / ✕ / Give / never-twice / never-without-items;
  - save, relaunch while accepted and completed, v6 migration, malformed and unknown states;
  - 20,000 random sessions in which stones are collected even mid-conversation and the NPC is re-tapped;
  - pay-before-check, accept-on-any-end, no-lock and malformed-as-offered designs shown to break.
  - Every simulation passes (25).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps):**
  - Fresh start, request not offered. The offer opens ("The stepping stones by my door washed away…"). ✕ and walking away leave it not offered. Finishing it (Next, Next, Goodbye) accepts it, and the save already reads `v7 … {"villager_stones":"accepted"}`.
  - With 0 stones and with 1 stone the pending reminder opens; finishing it changes nothing.
  - Two River Stones collected by tapping the stone by the pond (the second after its respawn).
  - The hand-over opens; its last button reads "Give". ✕ keeps both stones. Four rapid re-taps during the hand-over open nothing new.
  - Give: request completed, exactly 2 stones removed, +20 points, one card ("✓ Request Complete | Smooth River Stone ×2 | +20 Wriksha Points"), the save already `completed`.
  - Talking again: the usual dialogue; two more conversations pay nothing. Through the house: completed throughout, the NPC parked indoors and the same instance outside.
  - Coins 0 → 0, seeds unchanged. Friendship rose once (the offer conversation, D-38's once a day), not on later conversations the same day.
  - Relaunch after completion: completed, points kept, the usual dialogue, nothing paid. Relaunch after only accepting: accepted, the pending reminder opens.
  - Migration: a real v6 save written by the M08.5 build (`ae8ca9a`) loads with no request offered, and its next save is v7 with an empty `requests` section. Every other section is identical, except the pre-existing farm `thirsty_for` reset (below).
  - Regression (every M08.1–M08.5 phase on this build, no script error in any):
    - M08.5: relationships unchanged — +1 once a day, early ends nothing, survives the house and a relaunch, world unchanged.
    - M08.4: dialogue — Next-only progression, re-taps change nothing, walking away / the house / ✕ close it, one ending per conversation. A fresh save now meets the villager's request conversations first, as M08.6 intends; the rules held with them, and the usual dialogue returns after completion (REQ phase).
    - M08.3: NPC approach and 10 talk + house cycles (one NPC, same instance, no side effects); the crossing trace.
    - M08.2a: 10 / 10 Meadow routes; mesh 0.200 m above the surface at all 3,612 grid points; mounds blocked; mound paths.
    - M08.1/M08.2: transitions; 25 / 25 round trips; the home (slots, chest path, south-wall and door-gap taps); farm pause; discovery anti-respawn; relaunch with the farm restored.
    - Safe area: the speech panel, with the usual dialogue and with the hand-over's "Give" line, is clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs. "Give" fits the 220 × 120 button; the sheet stays 1068 × 268.
    - Compared with the M08.5 baseline: L, D and B give the same pre-existing results. The node count is exactly one more (1300 vs 1299): the `/root/Requests` autoload node; NPC cycles held 1300 → 1300.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):**
  - The save file is written in place (no temporary file and rename): a crash mid-write would leave a truncated file that the loader ignores, losing progress. It can't duplicate a reward.
  - The farm `thirsty_for` reset on load and re-save (recorded in M08.1, reproduced in M08.5).
  - ARCHITECTURE's "ExplorationManager not saved" line and the tools README's "12 autoloads" are stale.
  - The M08.4 D/B/L probe findings still apply.
- **Pending (Android):** readability of the request lines and "Give" at arm's length; ≥ 120 px targets and the panel in the real safe area; collecting the stones and handing them over by touch; the reward card being noticeable; accepted / completed surviving the app being killed right after the save.
- **Files:** new `scripts/autoload/requests.gd`, `scripts/npc/request_definition.gd`, `data/requests/villager_stones.tres`, `data/dialogues/villager_stones_offer.tres`, `data/dialogues/villager_stones_pending.tres`, `data/dialogues/villager_stones_handover.tres`, `tools/sims/sim_requests.py`; changed `project.godot`, `scripts/autoload/save_manager.gd`, `scripts/autoload/game_state.gd`, `scripts/npc/npc_talk.gd`, `scripts/ui/speech_panel.gd`, `scripts/ui/hud.gd`, `tools/check_project.py`, `tools/sims/sim_save_versioning.py`, `tools/sims/sim_economy.py`, `tools/sims/sim_points_coins.py`, `tools/sims/sim_relationships.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-39), this plan.
- **Commit:** §15.

**M08.7 — Services** `[~]` Implemented; desktop runtime verified; Android pending
- **Review (read-only, before any code):** the plan asks for one service "via economy/inventory". D-25 kept services, trade and gifts for coins out of M06.2, and D-11 freezes the seed invariant, so the options were weighed against both:
  - (A) selling Elderbloom seeds — unfreezes farming, probably save v8;
  - (B) the villager buying produce through `Market.sell()` — a copy of the Basket;
  - (C) the villager buying collectibles for coins — amends D-25, no save change;
  - (D) a gift — needs a relationship or reward amendment to mean anything.

  C was recommended.
- **Decisions (developer, approved → D-40):** option C, as recorded in D-40:
  - `villager_stone_trade` — the villager buys 3 Smooth River Stones for 6 coins, unlocked only once `villager_stones` is completed, repeatable with no cap;
  - a dedicated pitch conversation while fewer than 3 are held; the trade's last button reads "Sell";
  - coins only (no points, no friendship);
  - `SAVE_VERSION` stays 7;
  - a stateless `Services` autoload;
  - `Market.trade()` owns the transaction (D-25 amended: a second coin source, the Market still the only credit caller, the Basket still produce-only, still no sinks);
  - farming and D-11 completely frozen.
- **Implementation (scope confirmed by the developer):**
  - New `scripts/npc/service_definition.gd` (`ServiceDefinition`: id, npc_id, item_id, quantity, coins, unlocked_by_request, pitch / trade dialogues; data only). New data `data/services/villager_stone_trade.tres` (villager, `river_stone` × 3, 6 coins, unlocked by `villager_stones`) and the two approved dialogues `villager_stone_pitch` / `villager_stone_trade`.
  - New `scripts/autoload/services.gd` (`Services`, stateless, after Requests): `conversation_for(npc_id)` (locked until the request is completed; pitch below 3, trade at 3+) and `trade(service_id)` (unlocked only → `Market.trade()` with the service's values). Reads Inventory and Requests; writes neither; no Wallet, points, friendship or saving.
  - `scripts/autoload/market.gd`: `trade(item_id, quantity, coins, service_id) -> int`. It validates (known item, collectible, one quality level, quantity ≥ 1, coins ≥ 1, held), removes, makes one `Wallet.credit(coins, "trade:<service_id>")`, restores the exact items if that credit is refused, and emits `items_traded(item_id, quantity, coins)`. No points. `sell()` is unchanged (produce only).
  - `scripts/npc/npc_talk.gd`: after an unfinished request (unchanged, first) it asks `Services.conversation_for()`, labels the trade "Sell", and on its own completed trade calls `Services.trade()` before the unchanged Relationships report. It never touches the Inventory, the Wallet or the Market.
  - `scripts/ui/hud.gd`: `items_traded` → the sale-style card ("SMOOTH RIVER STONE / ×3 / +6 Coins"). `scripts/autoload/game_state.gd`: saves on `items_traded`. `project.godot`: the autoload.
  - Unchanged: SaveManager (v7, no section), Requests, Relationships, SpeechPanel, Inventory and Wallet APIs, PointsManager, FarmManager/FarmPlot (D-11), Player, InputManager, the camera, area parking, furniture.
- **Contracts (`tools/check_project.py`, new section "services (M08.7, D-40)"):** as listed in `tools/README.md`. Deliberate updates: the Market's API, signals, exact `trade()` body and item rule; the coin-source rule (`Market.sell()` and `Market.trade()` the only credit callers, once each; the Basket's `sell()` still produce only); the autoload list; `game_state.gd` re-pinned; the M08.6 NpcTalk rule (the service branch after the request branch). Simulations updated deliberately: `sim_economy` (the trade registered as a repeatable, respawn-bound coin source of at most 160 coins/hour against produce's 3,504–6,092; the second credit site; the `items_traded` save trigger), `sim_points_coins` and `sim_selling` (the Market's second credit site and function), `sim_requests` (the request before the service), `sim_relationships` (the report still follows a completed trade conversation). **Mutation-tested: 43 mutations, all killed**, with `game_state.gd`, `save_manager.gd`, `player.gd` and `input_manager.gd` re-pinned after each, so only semantic contracts or simulations can catch them. One (the HUD reading Services) was first caught only by the literal-NPC rule; re-tested without the literal, the services rule caught it. The earlier suites were re-run on this code with every relevant simulation: M08.6 52 / 52, M08.5 33 / 33, M08.4 30 / 30. Five mutations whose target text changed were ported to the new lines.
- **Simulations:** new `tools/sims/sim_services.py`:
  - scripted lock / pitch 0–2 / trade 3 / ✕ / another NPC / Sell / repeat / refused credit / Basket / relaunch / friendship;
  - 20,000 random sessions (stones collected mid-conversation, re-taps, early ends, refused credits, relaunches, new days);
  - credit-without-items, no-restore, no-lock, trade-on-any-end, no-unlock, points-on-trade and basket-sells-collectibles shown to break.
  - Every simulation passes (26).
- **Desktop runtime (Godot 4.7.2, rendered window, real taps):**
  - Fresh start: no service. Talking opens the request's offer; accepting it still leaves the service locked.
  - The request completed through the real hand-over and Give (its 2 stones added by the probe as setup). Then the pitch with 0 stones (last button "Goodbye"; finishing it trades nothing), with 1 stone collected by a real tap on the stone by the pond, and with 2.
  - With 3: the trade opens, its last button reads "Sell". ✕ keeps all 3 stones and the coins.
  - Sell, after 4 rapid re-taps on the villager (0 new opens): exactly 3 stones removed, +6 coins, +0 points, +0 friendship, one card ("SMOOTH RIVER STONE | ×3 | +6 Coins"), and the save already holds the `trade:villager_stone_trade` entry. A second trade adds +6 (two ledger entries).
  - The trade open at the door, then into the house and back: +0 coins, stones kept.
  - The Basket: `river_stone` unit price 0, `Market.sell("river_stone")` → 0.
  - Seeds, plot states, farm counts and milestones unchanged.
  - Relaunch: the state as of the last save (after the second trade) — 12 coins, both entries, 0 stones, the request completed; the villager opens the pitch. (Stones the probe added after that save were never saved, as expected — adding items that way triggers no save.)
  - Regression (every M08.1–M08.6 phase on this build, no script error in any):
    - M08.6: the request — offer / pending / hand-over / Give; 20 points once; relaunch while accepted and completed. After completion the villager now opens the trade pitch instead of the usual dialogue, as D-40's order intends.
    - M08.5: friendship +1 once a day, the day saved across a relaunch.
    - M08.4: dialogue rules.
    - M08.3: NPC cycles (one NPC, same instance, no side effects) and the crossing trace.
    - M08.2a: 10 / 10 routes; mesh 0.200 m at all 3,612 grid points; mounds blocked; mound paths.
    - M08.1/M08.2: transitions, round trips, the home, farm pause, discovery anti-respawn, relaunch.
    - Safe area: the speech panel on the usual, "Give" and "Sell" lines is clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs; both labels fit the 220 × 120 button.
    - Compared with the M08.6 baseline (`778ffd1`): L, D and B give the same pre-existing results; the node count is exactly one more (1301 vs 1300), the `/root/Services` autoload node.
    - Baseline and scope audit: only the M08.7 files changed. Player, InputManager, the camera, farming, Main and area parking, Relationships, Requests, the Inventory / Wallet / Points APIs, SaveManager, SpeechPanel, the Basket and all item, NPC and request data are byte-identical to `778ffd1`; `Market.sell()` is identical; `SAVE_VERSION` 7.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):** the save file is written in place; the farm `thirsty_for` reset on load and re-save (M08.1); stale lines in ARCHITECTURE ("ExplorationManager not saved") and the tools README ("12 autoloads"); the M08.4 D/B/L probe findings.
- **Pending (Android):** not part of this milestone's checks (the developer asked to leave mobile testing for later); the Android pass will cover the pitch and trade lines, the "Sell" target, collecting and selling stones by touch, and the trade card.
- **Files:** new `scripts/autoload/services.gd`, `scripts/npc/service_definition.gd`, `data/services/villager_stone_trade.tres`, `data/dialogues/villager_stone_pitch.tres`, `data/dialogues/villager_stone_trade.tres`, `tools/sims/sim_services.py`; changed `project.godot`, `scripts/autoload/market.gd`, `scripts/autoload/game_state.gd`, `scripts/npc/npc_talk.gd`, `scripts/ui/hud.gd`, `tools/check_project.py`, `tools/sims/sim_economy.py`, `tools/sims/sim_points_coins.py`, `tools/sims/sim_selling.py`, `tools/sims/sim_requests.py`, `tools/sims/sim_relationships.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-40; D-19 and D-25 notes), this plan.
- **Commit:** §15.

### PHASE 09 — LIVING WORLD
| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M09.1 | NPC routines on time-of-day phases: the villager's `routine` on `NpcDefinition` — morning/afternoon by the pond path, dawn/evening/night at its NpcSpot (D-41) | NPC follows a daily routine | Watch a day | `[~]` implemented; desktop runtime verified; Android pending |
| M09.2 | Save time of day: a small `WorldClock` autoload (day number + fraction, the one authoritative clock), a `world_time` section, save v8; no time passes while the app is closed; `time_of_day.gd` stays pinned (D-42) | Survives relaunch | Relaunch | `[~]` implemented; desktop runtime verified; Android pending |
| M09.3 | Simple weather: Clear and Rain on a seeded schedule tied to game time; visual and event-driven only, never farming; not saved (derived from the world time) (D-43) | Weather visible, event-driven | Watch | `[~]` implemented; desktop runtime verified; Android pending |
| M09.4 | Environmental reactions to NPCs/weather (reuse event layer): Rain beginning triggers the existing wildlife-disturbance (birds flee) through `EnvironmentalEvent`; its pin reopened deliberately (D-44) | One reaction | Observe | `[~]` implemented; desktop runtime verified; Android pending |

- **Phase 09 audit and decisions (developer, approved before M09.1):**
  - Scope: four separate milestones in plan order, two local commits each; the plan's table is the whole Phase 09 text, and the rows above are filled in from those decisions (§6).
  - M09.1: two routine spots (pond path; the existing NpcSpot), data on `NpcDefinition`.
  - M09.2: `WorldClock` and save v8; no time while the app is closed.
  - M09.3: Clear/Rain, seeded and tied to game time, visual and event-driven only, not saved.
  - M09.4: Rain → the birds-flee effect through the event layer, the `environmental_event.gd` pin reopened on purpose.
  - The pre-existing in-place save write stays documented and out of scope.
- **World-direction constraint (developer):** no Wrikshagandha Tree, scenic relaxation spots, automatic sitting, cinematic rest cameras or relaxation music in Phase 09. Those authored rest spots — the Wrikshagandha Tree (the village's emotional centre), the waterfall, the Secluded Pond Nook, a forest clearing, the hill viewpoint, each with a sit-down relaxation interaction (cinematic camera, minimal UI, location ambience and music) — are a separate, later world-experience milestone. Phase 09's routine spots stay plain data so they can come later.

**M09.1 — NPC routines on time-of-day phases** `[~]` Implemented; desktop runtime verified; Android pending
- **Implementation:**
  - New `scripts/npc/npc_routine_spot.gd` (`NpcRoutineSpot`: a data-only `Marker3D`, `spot_id`, group `npc_routine_spot`).
  - New Meadow node `NpcRoutine` with `VillagerHome` (exactly the NPC spot, (-19.5, 2.2)) and `VillagerPond` ((4.0, -7.0) — the only point 1.2–3 m beside the existing pond path that keeps the NPC spot's clearance rules, found with `sim_slice_layout`'s own object list).
  - `scripts/npc/npc_definition.gd`: `routine: Dictionary`. `data/npcs/villager.tres`: morning/afternoon `villager_pond`, dawn/evening/night `villager_home`.
  - `scripts/world_simulation/world_simulation.gd`: `TIME_GROUP`; its `TimeOfDay` joins it in `_ready` (`time_of_day.gd` unchanged and still pinned).
  - `scripts/npc/npc.gd`: once its area's navigation mesh is usable, it finds the clock and listens to `time_updated`, reading the phase from the fraction. The first phase places it at that spot; later phases set home to the new spot and it walks there (straight home when further than its radius). A step aside on the way keeps clear of doors without the home leash. The hold rule is unchanged and always wins.
  - Unchanged: Player, InputManager, NpcTalk, SpeechPanel, Requests, Services, Relationships, dialogue data, saves (v7), farming, the camera, area parking, furniture.
- **Two issues found by testing and fixed during the milestone:**
  - `sim_routines` showed that trusting `phase_changed` misses a boundary. `TimeOfDay` caches its start fraction's phase, so a fraction set just before the morning boundary (M09.2's restore) ticks into morning without the event, and the NPC would stay home all morning. The NPC now reads the phase from `time_updated`'s fraction; the old design is kept in the sim as one shown to break.
  - The first runtime run placed the NPC at the origin. The navigation map's id was non-zero before the Meadow's mesh was baked, so `map_get_closest_point` answered (0, 0). Placement now waits until the closest point to the NPC's own spot lies right there.
- **Contracts (`tools/check_project.py`, new section "NPC routine (M09.1, D-41)"):** as listed in `tools/README.md`. Deliberate updates: the `NpcDefinition` field list (M08.3); `sim_slice_layout` treats `NpcRoutine` as added content, with the two spots and the new scene digest recorded in `docs/VERTICAL_SLICE_LAYOUT.md` (the existing-world digest unchanged). The M08.3 NPC rules (hold, wander, step aside, no saving) all hold unchanged. Mutation suite: **26/26 caught** (24 by the checker; a pond spot moved into the pond is caught by `sim_slice_layout`, a third spot added by `sim_routines`/`sim_slice_layout`) — a missing phase, an all-pond routine, an unknown spot, the home spot moved, spot logic added, another script reading spots, cached-phase-first, trusting `phase_changed`, jumping on every phase, walking off mid-talk, the leash while travelling, no travel branch, no navigation wait, placing at the raw spot, home not updated, the NPC setting the clock, system time, saving, `time_of_day.gd` modified, the group not joined, Player or InputManager knowing routines, spots under VerticalSlice, the wrong `routine` type.
- **Simulations:** new `tools/sims/sim_routines.py`:
  - scripted placement at evening and morning, the walk home at evening, holding while talking, the stale-cache case, the leash during travel;
  - 20,000 random days with taps, conversations and parking;
  - cached-phase-first, trust-phase-changed, jump-every-phase, walk-off-mid-talk and leash-while-travelling designs shown to break;
  - `sim_slice_layout` checks the spots' placement and clearance.
  - Every simulation passes (27).
- **Desktop runtime (Godot 4.7.2, rendered window; the probe can start the clock at a chosen fraction and shorten the day to 120 s — test setup only):**
  - Launch placement: at 0.5 (afternoon) the villager is placed at the pond spot (0.78 m), and talking to it there opens the request's offer; at 0.7 (evening) it is placed at home (0.78 m).
  - A full day from 0.09: dawn at home; morning — it walks to the pond (arriving by 0.306) and stays through the afternoon; evening — it walks home, arriving during the night; it stays through dawn and sets off again at morning. The largest single-frame move was 0.02 m (no jumps).
  - Talking to it on its way home: it held completely still (0.00 m), then walked on and reached home. Talking across the dawn → morning change: held still (0.00 m), the panel open. While the player stays within 4 m it keeps holding; with the player gone it set off for the pond (0.33 → 5.30 m from home in 6 s).
  - The house trip: the clock moved 0.006 and the NPC 0.63 m, both during the outdoor door fades (≈ 0.7 s); nothing while parked.
  - Regression (every M08.1–M08.7 phase on this build, started at 0.66 so the villager is at home where those phases expect it; 32 runs, no script error in any):
    - M08.7: the trade — pitch / Sell at 3 stones; 6 coins once; relaunch after the trade.
    - M08.6: the request — offer / pending / hand-over / Give; points once; relaunch while accepted and completed.
    - M08.5: friendship +1 once a day, the day saved across a relaunch.
    - M08.4: dialogue rules.
    - M08.3: NPC cycles (node count steady, one NPC, same instance, no side effects); 10 / 10 crossing walks.
    - M08.2a: mesh 0.200 m at all 3,612 grid points; mounds blocked; mound paths.
    - M08.1/M08.2: transitions, 25 / 25 clean round trips, the home, farm pause, discovery anti-respawn, relaunch.
    - Safe area: the speech panel on the usual, "Give" and "Sell" lines is clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs (18 runs, every verdict clear).
    - Compared with the M08.7 baseline (`a098965`, same probe): L, D and B give the same pre-existing results (L's walk after the loop stops at (−14.9, 3.4) on both trees); SVC/SVC2 identical, including the probe's three `!is_inside_tree()` messages while indoors. The node count is exactly three more (1304 vs 1301): `NpcRoutine`, `VillagerHome`, `VillagerPond`; no new autoload.
    - Routes: 9 / 10 in the scripted run — the probe's "NpcSpot" destination is where the villager stands, so whether the walk ends within 0.9 m depends on where it has wandered. Run side by side at 0.66, M09.1 arrived and `a098965` stuck; not a regression.
    - Baseline and scope audit: only the M09.1 files changed. `time_of_day.gd`, Player, InputManager, NpcTalk, SpeechPanel, the HUD, Requests, Services, Relationships, SaveManager, farming, Main and area parking and all item, request, service and dialogue data are byte-identical to `a098965`; `SAVE_VERSION` 7.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):**
  - The save file is written in place.
  - The farm `thirsty_for` resets on load and re-save.
  - Stale lines in ARCHITECTURE and the tools README.
  - The M08.4 D/B/L probe findings.
- **Pending (Android):** deferred by the developer — the villager's walk and placement on a phone.
- **Files:** new `scripts/npc/npc_routine_spot.gd`, `tools/sims/sim_routines.py`; changed `scripts/npc/npc.gd`, `scripts/npc/npc_definition.gd`, `data/npcs/villager.tres`, `scripts/world_simulation/world_simulation.gd`, `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-41, D-36 note), `docs/VERTICAL_SLICE_LAYOUT.md`, this plan.
- **Commit:** §15.

**M09.2 — Saved world time (one authoritative clock)** `[~]` Implemented; desktop runtime verified; Android pending
- **Decisions (developer, approved before implementation):**
  - Save the day number + the day fraction (not only the fraction), so weather and later time-based systems progress across relaunches.
  - `WorldClock` is the only system that sets or advances game time; no time-skip. `TimeOfDay` stays the presentation/phase system.
  - Option A: `time_of_day.gd` is not reopened. `WorldSimulation` switches its own advance off, drives `WorldClock` and presents it through `TimeOfDay`'s existing signals.
  - A new game and a migrated v7 save start at day 1 at 0.28. The fraction advances by `delta / 600`; each crossing of 1.0 raises the day exactly once.
  - Time pauses indoors (the parked Meadow gets no frames) and resumes exactly. The existing save triggers only (no new autosave).
  - The `save_manager.gd` re-pin approved (save v7 → v8, the `world_time` section).
- **Contract:** D-42, written before the code.
- **Implementation:**
  - New `scripts/autoload/world_clock.gd` (`WorldClock`, autoload before SaveManager): `_day`, `_fraction`; `DAY_LENGTH_SECONDS` 600, `START_DAY` 1, `START_FRACTION` 0.28; `get_day()`, `get_fraction()`, `advance(delta)`, `get_save_data()`, `apply_save_data()` (empty or malformed → day 1 at 0.28, never half-restored).
  - `scripts/world_simulation/world_simulation.gd`: `_ready` switches `TimeOfDay`'s processing off and gives it the clock's fraction; `_process` is the one caller of `WorldClock.advance()`, then `_present_time()` writes the fraction into `TimeOfDay` and emits its `time_updated` (every frame) and `phase_changed` (when the fraction's phase changes); `configure()` gives wildlife the phase read from the fraction (not the cached `get_phase()`).
  - `scripts/autoload/save_manager.gd` (re-pinned): `SAVE_VERSION` 8, the `world_time` section saved and loaded, step 7 → 8 rewrites nothing.
  - `project.godot`: the `WorldClock` autoload.
  - Unchanged: `time_of_day.gd` (still pinned), `npc.gd` and every M09.1 rule, GameState and its save triggers, Main and area parking, the lighting, wildlife, events, farming, Player, InputManager, the HUD.
  - Behaviour change, intended: a free-and-reload area swap (the debugger's `load_area()`; no door does this) no longer restarts the day — a fresh area presents `WorldClock`.
- **Contracts (`tools/check_project.py`, new section "world clock (M09.2, D-42)"):** as listed in `tools/README.md`. Deliberate updates: the autoload list (`WorldClock`), the per-frame list (`WorldSimulation._process`), the `save_manager.gd` pin (save v8), and the M08.6/M08.7 checks that pinned `SAVE_VERSION` to exactly 7 now require 7 or later (their substance — requests saved, no services section — unchanged). Mutation suite: **35/35 caught** — every one by the checker, and 28 also by a simulation (`sim_world_clock`; `sim_save_versioning` for the migration and version mutations; `sim_routines` for the NPC reading `WorldClock`). The required kinds: TimeOfDay's own clock re-enabled (in `_ready` or `configure`), both clocks advancing (TimeOfDay on, `advance()` twice, WorldClock advancing itself, TimeOfDay advanced by hand), a reset on area load (in Main, in `_ready`, TimeOfDay's start fraction), a reset on configure (WorldClock or TimeOfDay), a lost day increment (removed, `fmod`), a double increment (×2, +1 again), a corrupted v7 migration (an invented time, the step missing, an absent section keeping the old clock, day 0), a fraction-only save (WorldClock or SaveManager), a wrong restore (fraction, day off by one, day ignored, section not loaded). Also: no wrap, the cached phase, `phase_changed` every frame, the NPC reading `WorldClock`, a scene overriding the day length, a different day length, no version bump, a time-skip function, another script writing the fraction, `time_of_day.gd` modified. Caught only by the checker (outside what the simulation executes): WorldClock advancing itself, the reset in Main, the scene override, the day length, the time-skip function, another script writing the fraction, `time_of_day.gd` modified.
- **Simulations:**
  - New `tools/sims/sim_world_clock.py`: the real GDScript (WorldClock, WorldSimulation's driver, TimeOfDay's own frame code, SaveManager's `world_time` path) translated and executed in an engine model — fresh launch, v7 migration, malformed sections, save/load and 20 cycles, the boundary (exactly 1.0, tiny/zero steps, a long hitch), the door trip, a fresh area, repeated `configure()`, the NPC/wildlife/lighting on the restored time, 3,000 random sessions against a reference clock; nine broken designs applied to the real source shown to break.
  - `sim_save_versioning` (the `world_time` section and the 7 → 8 step), `sim_requests` and `sim_services` (save version 7 or later) updated deliberately.
  - Every simulation passes (28).
- **Desktop runtime (Godot 4.7.2, rendered window; the probe sets `WorldClock` directly for start times and speeds the engine up with `Engine.time_scale` for the whole-day tests — test setup only, outside the repository):**
  - Fresh launch: day 1 at 0.28 (0.283357 two seconds in); `TimeOfDay` never processing, equal to the clock on every frame.
  - The house: the clock froze indoors (6 s, identical before and after) and resumed from exactly that point; the day unchanged; `TimeOfDay`'s processing still off after the trip.
  - Midnight: from 0.997 the day went 1 → 2 exactly once, the fraction wrapped to 0.0037; `phase_changed` gave night then dawn; `TimeOfDay` matched the clock on every frame.
  - The close-time save (GameState's own `NOTIFICATION_WM_CLOSE_REQUEST` path): save_version 8, `world_time` {day 2, fraction 0.70095764833333}.
  - Relaunch: `WorldClock` was day 2 at 0.70095764833333 — exactly the file — before the Meadow was ready; the day did not rise on load; the villager was placed at home for evening (0.78 m), not at the pond.
  - A v7 save (the same file without `world_time`, version 7, 37 points): loaded at day 1 at 0.28 with its points; the next save was version 8 with `world_time` {day 1, …}.
  - M09.1 on the new clock: placed at the pond at 0.5 and at home at 0.7; a whole day reached pond (morning, afternoon) and home (evening, night, dawn) with no jumps; held still (0.00 m) while talked to on the way and across dawn → morning, walked off when the player left; nothing moved while parked.
  - Regression (every M08.1–M09.1 phase on this build, started at 0.66; 41 runs, no script error in any):
    - M08.7: the trade — pitch / Sell at 3 stones; 6 coins once; relaunch after the trade.
    - M08.6: the request — offer / pending / hand-over / Give; points once; relaunch while accepted and completed.
    - M08.5: friendship +1 once a day, the day saved across a relaunch (the file now v8).
    - M08.4: dialogue rules.
    - M08.3: NPC cycles (node count steady, one NPC, same instance, no side effects); 10 / 10 crossing walks.
    - M08.2a: mesh 0.200 m at all 3,612 grid points; mounds blocked; mound paths.
    - M08.1/M08.2: transitions, 25 / 25 clean round trips (the day still pauses indoors), the home, farm pause, discovery anti-respawn, relaunch.
    - Safe area: the speech panel on the usual, "Give" and "Sell" lines clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs (18 runs, every verdict clear).
    - Compared with the M09.1 baseline (`d167a32`, the same probe, started at 0.66 through its old TimeOfDay hook): L, D, B, RT, T, NPC, NX, SVC and REQ give the same results line for line (numbers aside) — including the pre-existing L walk after the loop (TIMEOUT at (−14.92, 3.49) on both), the routes' 9 / 10 (the probe's "NpcSpot" destination, where the villager stands, FAILED on both) and the probe's three `!is_inside_tree()` messages in SVC and REQ (both). The steady node count is exactly one more (1305 vs 1304): the `/root/WorldClock` autoload; B's end count (1305 vs 1307) differs only by the randomly spawned 3-node bird silhouette (as documented in M08.4). The fades outdoors moved the day 0.00357 vs 0.00355.
    - Baseline and scope audit: only the M09.2 files changed. `time_of_day.gd`, `npc.gd`, GameState, Main, Player, InputManager, the HUD, the lighting, wildlife, events, farming, Requests, Services, Relationships and all data are byte-identical to `d167a32`; `SAVE_VERSION` 8.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):**
  - The save file is written in place.
  - The farm `thirsty_for` resets on load and re-save.
  - Stale lines in ARCHITECTURE and the tools README (outside what M09.2 touched).
  - The M08.4 D/B/L probe findings.
- **Pending (Android):** deferred by the developer — a relaunch keeping the day and time on a phone.
- **Files:** new `scripts/autoload/world_clock.gd`, `tools/sims/sim_world_clock.py`; changed `scripts/world_simulation/world_simulation.gd`, `scripts/autoload/save_manager.gd`, `project.godot`, `tools/check_project.py`, `tools/sims/sim_save_versioning.py`, `tools/sims/sim_requests.py`, `tools/sims/sim_services.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-42), this plan.
- **Commit:** §15.

**M09.3 — Simple weather (Clear and Rain, derived from the world time)** `[~]` Implemented; desktop runtime verified; Android pending
- **Decisions (developer, approved before implementation):**
  - One fixed seed in a weather data resource; no per-save seed — the weather is derived entirely from the saved `WorldClock`.
  - Four 150 s slots per day; each slot Clear or Rain by a deterministic integer hash of seed + day + slot (no `randf()`, random state, wall-clock or calendar time); the seed and the slot chance are data.
  - Day 1 always Clear; the schedule from day 2.
  - The weather changes only at slot boundaries; the rain ramps over about 6 s at a spell's edges, derived from the clock position (a relaunch mid-rain or mid-ramp reconstructs it); nothing saved; loading never triggers an event.
  - Visuals: a modest rain particle effect around the player and rain-dimmed sky/sun/ambient through `EnvironmentController`; no camera change, no post-processing, no large particle system.
  - `WeatherController` inside `WorldSimulation`; `weather_changed(weather)` only on a change during play (silent on the first resolution, a load, area trips and a return outdoors); enough state for M09.4 without another clock reader; no reactions in M09.3.
  - Indoors: paused with the Meadow; no rain inside; the same position resumed silently.
  - NPC routines, wildlife, farming (rain never waters), requests, services, relationships, dialogue and discoveries unchanged.
  - Option 1: `WorldSimulation` stays the only reader of `WorldClock` and passes the day and fraction to the weather; the M09.2 contract updated only for that.
  - Determinism: the same seed, day and fraction resolve the same weather and intensity regardless of launch count, save/load, machine time, calendar date or frame timing.
  - Android performance a deferred validation item; the particle budget kept conservative.
- **Contract:** D-43, written before the code.
- **Implementation:**
  - New `scripts/world_simulation/weather_schedule.gd` (`WeatherSchedule`, data only) and `data/weather/weather_schedule.tres` (seed 917, 4 slots, chance 0.25, ramp 0.01 day, day 1 Clear).
  - New `scripts/world_simulation/weather_controller.gd` (`WeatherController`): `apply_time(day, fraction)`, the pure `weather_at()` / `rain_intensity_at()`, a 32-bit integer hash; `get_weather()`, `is_raining()`, `get_rain_intensity()`; `weather_changed(weather)`; keeps the rain emitter above the player from `apply_time()` (no frame loop of its own).
  - `scenes/world_simulation/WorldSimulation.tscn`: the `Weather` node and the `Rain` emitter (`CPUParticles3D`, 240 drops, off while Clear). Nothing in `Meadow.tscn` (layout and digests unchanged).
  - `scripts/world_simulation/world_simulation.gd`: gives the weather the clock's day and fraction in `_ready` and in `_present_time` (before `time_updated`), the player in `configure()`, and the lighting the rain intensity.
  - `scripts/world_simulation/environment_controller.gd`: `apply_time(fraction, rain)` dims the sun (to 45 %), greys the sky (60 % towards grey, scaled by daylight) and lowers the ambient light (to 70 %) at full rain.
  - Unchanged: `time_of_day.gd`, `environmental_event.gd` (M09.4), `npc.gd`, wildlife, farming, SaveManager (save v8), GameState, Main, Player, InputManager, the camera, the HUD.
- **Contracts (`tools/check_project.py`, new section "weather (M09.3, D-43)"):** as listed in `tools/README.md`. Deliberate update: the M09.2 world-clock contract now requires `WorldSimulation` to give the weather the clock's day and fraction (in `_ready`, and in `_present_time` before `time_updated`); its one-driver and reader rules unchanged. Mutation suite: **34/34 caught** — 33 by the checker; 27 also fail a simulation, 23 of them by behaviour (`sim_weather`, often `sim_world_clock` too; `sim_routines` for the NPC) and 4 because the changed code cannot even run where the weather lives (`RandomNumberGenerator`, `FileAccess`, and `WorldClock` twice, are not available to the controller). The required kinds: random weather (`randf`, a randomised RNG), wall-clock and calendar time, the wrong seed (in code, in the data), the wrong day (in the controller, passed by WorldSimulation), the wrong slot (count, off by one), day 1 not Clear (check removed, data 0), weather advancing the clock (the controller, WorldSimulation again), the controller reading `WorldClock`, weather persisted (a save section, a file), a wrong reconstruction (no initial resolution, the fraction ignored), an accumulated or unramped intensity, events on load and on area return, a weather clock of its own and weather from engine ticks (time going on regardless of the paused world), rain watering crops, the NPC hiding from rain. Also: wildlife reacting early, the lighting ignoring rain or a frame behind, the emitter not following the player (the simulation only), GPU particles, a 4,000-drop emitter, `time_of_day.gd` modified. Caught only by the checker: the save section, an area-return event, the weather's own clock, rain watering crops, GPU particles, the big emitter, `time_of_day.gd`.
- **Simulations:**
  - New `tools/sims/sim_weather.py`: the real `WeatherController` and schedule driven by the real WorldSimulation/WorldClock/TimeOfDay/save path, against an independent reference from D-43 — new-game weather, every slot and boundary of days 1–399, the pinned calendar of days 1–12, day rollover, the ramps and midnight neighbours, determinism (fresh, after history, repeated, any frame timing, ticking `Time`/`OS`/`randf` stand-ins), events only at real flips, loads resolved before the first frame, parked = paused, relaunch reconstruction, no weather saved, the clock untouched, the lighting and emitter, the NPC and wildlife phase; 600 random sessions; nine broken designs shown to break.
  - New `tools/sims/gd_port.py` (not a simulation): the GDScript translator and engine model, moved out of `sim_world_clock.py` unchanged and extended (static functions, NodePath literals, the weather controller in the modelled Meadow); `sim_world_clock` now imports it and runs with the real weather in the loop.
  - A relaunch keeps the fraction to Godot's 14 significant digits (M09.2's JSON), so a mid-ramp intensity can move by ~1e-13; the weather is exactly the restored clock's.
  - Every simulation passes (29).
- **Desktop runtime (Godot 4.7.2, rendered window; the probe sets `WorldClock` directly for start times — test setup only, outside the repository):**
  - Fresh launch: day 1, Clear, intensity 0, no events, the emitter off.
  - A spell beginning (day 4, 0.75): exactly one `rain` event at 0.7501; the intensity ramped smoothly (largest frame step 0.024) to 0.987 by 0.7599 (the 6 s point); the emitter on above the player; the sun dimmed.
  - Midnight inside a spell (day 4 → 5, both rainy): no event, the intensity held at 1.
  - The house during rain: the clock and the weather frozen exactly (5 s), no event going in or out; outdoors again, the same rain, silently, the emitter above the player at the door.
  - The spell ending (day 5, 0.25): exactly one `clear` event; the emitter off; the light back.
  - Full rain at 0.60 dims the sun to 0.41 (≈ 0.91 when clear).
  - The close-time save mid-spell: version 8, `world_time` {day 5, fraction 0.60111190092593}, no weather key.
  - Relaunch: the clock exactly the file's before the Meadow existed; rain at intensity 1, the emitter on, the sun dimmed, no event; the villager at the pond for afternoon.
  - Test artefacts (the probe writing the clock directly): a jump into a fade shows as one large intensity step; one jump made mid-frame after a door trip showed TimeOfDay one frame behind until `WorldSimulation` presented it — game code never writes the clock mid-frame.
  - Regression (every M08.1–M09.2 phase on this build; 48 runs, no script error in any):
    - M08.1–M08.7 as before: transitions and 25 / 25 clean round trips, the home, farm pause, discovery anti-respawn, relaunch; mesh 0.200 m at all 3,612 grid points; 10 / 10 crossing walks and steady NPC cycles; dialogue; friendship once a day (file v8); the request and the trade with their relaunches.
    - M09.1 on this build: placed at the pond at 0.5 and at home at 0.7; a whole day reaching pond (morning, afternoon) and home (evening, night, dawn); held still (0.00 m) while talked to on the way and across dawn → morning; walked off when the player left; nothing moved while parked.
    - M09.2 on this build: a fresh launch at day 1 / 0.28, TimeOfDay never processing; paused exactly indoors; midnight once (1 → 2); the close-time save and an exact relaunch restore; a v7 save → day 1 at 0.28, re-saved as v8.
    - Safe area: the speech panel on the usual, "Give" and "Sell" lines clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs (18 runs, every verdict clear).
    - Compared with the M09.2 baseline (`065cf82`, the same probe): L, D, B, RT, T, NPC, NX, SVC, REQ and RTB give the same results line for line (numbers aside), except a `y` printed `-0.00` instead of `0.00` in T and NX's per-frame trace (frame timing; every NX result within 0.01 m). The pre-existing findings are unchanged: the routes' 9 / 10 (the probe's "NpcSpot", where the villager stands, FAILED on both), L's walk after the loop (TIMEOUT on both — first at (−11.74, 1.84), on a rerun at (−14.91, 3.46), exactly the baseline's point: run-to-run variance of the documented NW-mound finding) and the probe's three `!is_inside_tree()` messages in SVC and REQ (both). The steady node count is exactly two more (1307 vs 1305): the `Weather` and `Rain` nodes.
    - Pre-existing, found here: in RTA (the whole-day test run at 5× `Engine.time_scale` to fit the fixed 600 s day) the engine logs ~19,500 "!v.is_finite()" transform errors — 19,506 on the M09.2 baseline too, none at normal speed over the same stretch. Cause, located with a scratch probe: `wildlife_butterfly.gd` (`position.y = lerp(position.y, target_height, 4.0 * delta)`, unchanged since the event layer, `f83d52c`) overshoots once a frame lasts over 0.5 s and diverges to infinity — here ≈ 2 s frames (5× at ~2.3 fps of software rendering). A very long real frame (resuming from the background) might do the same. Not fixed (outside M09.3); proposed fix: clamp the factor to 1.
    - Baseline and scope audit: only the M09.3 files changed. `time_of_day.gd`, `world_clock.gd`, `environmental_event.gd`, `npc.gd`, wildlife, farming, SaveManager (save v8), GameState, Main, Player, InputManager, the camera, the HUD, `Meadow.tscn` and all other data are byte-identical to `065cf82`.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):**
  - The save file is written in place.
  - The farm `thirsty_for` resets on load and re-save.
  - Stale lines in ARCHITECTURE and the tools README (outside what M09.3 touched).
  - The M08.4 D/B/L probe findings.
  - The butterflies' unclamped vertical lerp diverging on frames over 0.5 s (above; found by M09.3's regression, present since `f83d52c`) — fixed afterwards in its own commit (below).
- **Pending (Android):** deferred by the developer — the rain's frame cost and look on a phone (the particle budget kept conservative), and a relaunch keeping the weather.
- **Files:** new `scripts/world_simulation/weather_controller.gd`, `scripts/world_simulation/weather_schedule.gd`, `data/weather/weather_schedule.tres`, `tools/sims/sim_weather.py`, `tools/sims/gd_port.py`; changed `scripts/world_simulation/world_simulation.gd`, `scripts/world_simulation/environment_controller.gd`, `scenes/world_simulation/WorldSimulation.tscn`, `tools/check_project.py`, `tools/sims/sim_world_clock.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-43), this plan.
- **Commit:** §15.

**Fix (after M09.3) — butterfly height interpolation** — not a milestone and not part of the weather (D-43)
- **What:** a pre-existing numerical-stability bug, older than M09.3 (present since `f83d52c`, the environmental event layer) and discovered by M09.3's regression. `wildlife_butterfly.gd` moved the height with `lerp(position.y, target_height, 4.0 * delta)`: past a factor of 1 the step overshoots, and on a frame longer than 0.5 s it diverged to infinity (non-finite transforms). Seen in the whole-day test run at 5× `Engine.time_scale`; a very long real frame (resuming from the background) could have done the same.
- **Fix:** one line — the factor clamped, `minf(4.0 * delta, 1.0)`. No other wildlife change.
- **Coverage:** new `tools/sims/sim_wildlife_stability.py` reads that real line and executes it for frames from 1/120 s to 1,000 s (0.5 s and just over included, the 5× run's ≈2.2 s frames), six start heights, both targets and alternating targets: the height stays finite, never overshoots, settles; the unclamped line is shown to break and to reach infinity (after 347 frames of 2.2 s). With the old line restored the simulation fails.
- **Results:** the 5× whole-day run (RTA) logged 19,560 "!v.is_finite()" transform errors before and none after; a per-frame scan found seven butterflies going non-finite before and no node after; the villager's routine in that run unchanged. Static suite: checker 0 errors, GDScript 0 errors, all 30 simulations pass; headless import clean. M09.3's weather unchanged (`sim_weather`, `sim_world_clock` pass; the weather runtime phases repeat M09.3's results).
- **Files:** `scripts/world_simulation/wildlife_butterfly.gd`, `tools/sims/sim_wildlife_stability.py`, `tools/README.md`, this plan.
- **Commit:** its own commit, directly after `37fd5ca`.

**M09.4 — Environmental reaction to weather (rain beginning startles the birds)** `[~]` Implemented; desktop runtime verified; Android pending
- **Decisions (developer, approved before implementation):**
  - Reopen the `environmental_event.gd` pin deliberately, for the smallest change: a `trigger_weather` mechanism; every proximity behaviour kept; re-pinned.
  - A new dedicated `RainBirdDisturbance` of the existing `WILDLIFE_DISTURBANCE` type; `StoneRingBirdDisturbance` neither changed nor reused.
  - Rain beginning startles all five existing `SmallBird`s — no butterflies, no rabbits, no new actors.
  - Event-driven only, on a real change to rain during play; no rain-state behaviour.
  - Silent: a load or relaunch into rain, a return outdoors into rain, midnight inside a spell.
  - `repeatable = true`, 60 s cooldown, the existing cooldown semantics.
  - The existing `startle()` accepted as it is (no player-distance filter).
  - No NPC reaction (`npc.gd` unchanged; the plan title's "NPCs" does not widen the scope); no audio (M09A).
  - A new top-level `WeatherEvents` node in `Meadow.tscn`; `EnvironmentalEvents` untouched; the existing-world digest kept, only the scene digest updated (the M09.1 `NpcRoutine` precedent).
  - The M09.3 rule "nothing connects `weather_changed`" replaced by "exactly one production connection: WorldSimulation → EnvironmentalEventController".
- **Contract:** D-44, written before the code.
- **Implementation:**
  - `scripts/world_simulation/environmental_event.gd` (pin reopened and re-pinned): one export, `trigger_weather` (`""` = proximity, as before).
  - `scripts/world_simulation/environmental_event_controller.gd`: the distance loop skips weather-triggered events; new `on_weather_changed(weather)` fires the events whose `trigger_weather` matches through `can_trigger()` and `fire()`.
  - `scripts/world_simulation/world_simulation.gd`: `configure()` connects `weather_controller.weather_changed` to `environmental_event_controller.on_weather_changed` — the one listener.
  - `scenes/world/Meadow.tscn`: the `WeatherEvents` node and `RainBirdDisturbance` (`WILDLIFE_DISTURBANCE`, `trigger_weather = "rain"`, repeatable, 60 s, `SmallBird1`–`5`), appended after the existing content.
  - Unchanged: WeatherController and the M09.3 weather, `time_of_day.gd`, `world_clock.gd`, `npc.gd`, wildlife scripts, farming, SaveManager (save v8), GameState, Main, Player, the camera, the HUD, `StoneRingBirdDisturbance` and every existing event.
- **Contracts (`tools/check_project.py`, new section "weather reaction (M09.4, D-44)"):** as listed in `tools/README.md`. Deliberate updates: the M09.3 listener rule (exactly one connection), the `environmental_event.gd` pin, `sim_slice_layout`'s added content (`WeatherEvents`) and the recorded scene digest (`docs/VERTICAL_SLICE_LAYOUT.md`, `6df9120437fcec76`; the existing-world digest `89878544adee7640` unchanged). Mutation suite: **23/23 caught** — 22 by the checker (a reaction on load only by `sim_weather_reactions`); 21 also fail a simulation: 17 by behaviour (`sim_weather_reactions`; `sim_weather`/`sim_world_clock` for a second, wildlife listener), and 4 otherwise — the audio call cannot run in the model (`AmbientAudioManager` is not available to the event), the NPC and farming listeners are caught by `sim_weather_reactions`' source checks, and the event moved under `EnvironmentalEvents` by `sim_slice_layout`'s existing-world digest. Covered: no distance-loop skip, the skip reversed, presence tracked for the weather event, `trigger_weather` defaulting to rain, any weather change firing, the event set to fire on clear, `can_trigger()` bypassed, the firing logic duplicated (bypassing `fire()`), a one-shot rain event, a 600 s cooldown, a reaction on load, no connection, a bird missing, a butterfly or a rabbit added, `StoneRingBirdDisturbance` made a rain event, the rain event moved into `EnvironmentalEvents`, a second (wildlife) listener, the NPC listening, farming reacting, an audio call, the reaction saved, `time_of_day.gd` modified. Caught only by the checker: the reaction saved, `time_of_day.gd`.
- **Simulations:**
  - New `tools/sims/sim_weather_reactions.py`: the real event layer, built from `Meadow.tscn`, in `gd_port`'s engine model with the real clock, weather and save path — Clear → Rain once for each of the five birds and nothing else; Rain → Rain, Rain → Clear, a load, a relaunch, a return outdoors and a fresh area silent; every spell of days 2–40 reacting; cooldown and `repeatable` kept; the rain event never fired nor tracked by distance; the five proximity events firing and startling frame for frame as the pre-M09.4 rules did over 120 random walks; NPC, farming and audio apart; eight broken designs shown to break.
  - `tools/sims/gd_port.py` now runs the real `EnvironmentalEvent` / `EnvironmentalEventController` in its modelled Meadow (translator: `enum`, `match`, typed arrays, node methods, a SceneTree stand-in with timers), so `sim_world_clock` and `sim_weather` run with the real event layer too. `sim_slice_layout`: `WeatherEvents` is added content.
  - Every simulation passes (31).
- **Desktop runtime (Godot 4.7.2, rendered window; the probe sets `WorldClock` directly — test setup only, outside the repository):**
  - Fresh launch, day 1 (Clear): nothing flees.
  - A spell beginning (day 4, 0.75): one `rain` event; `SmallBird1`–`5` each entered flee once, no butterfly or rabbit; the rain event's cooldown started.
  - Midnight inside the spell, the house trip and the return outdoors into rain, and Rain → Clear (day 5, 0.25): nothing fled.
  - A second spell (day 5, 0.5) once the 60 s cooldown had ended: the five birds fled once again. (A first run jumped the probe's game clock to the second spell only ~25 s of engine time after the first, so the cooldown — engine time, as for every event — was still running and nothing fled: correct, and impossible in play, where spells begin at least a 150 s slot apart.)
  - The close-time save during rain, then a relaunch into rain: nothing fled; the rain event untouched.
  - Regression (every M08.1–M09.3 phase on this build; 52 runs, no script error in any):
    - M08.1–M08.7 as before: transitions and 25 / 25 clean round trips, the home, farm pause, discovery anti-respawn, relaunch; mesh 0.200 m at all 3,612 grid points; 10 / 10 crossing walks and steady NPC cycles; dialogue; friendship once a day (file v8); the request and the trade with their relaunches.
    - M09.1: placed at the pond at 0.5 and at home at 0.7; the whole day (5×) reaching every spot with no jumps; held still across dawn → morning; nothing moved while parked.
    - M09.2: day 1 at 0.28, paused indoors, midnight once, the exact relaunch restore, a v7 save → day 1 at 0.28.
    - M09.3: day 1 Clear; one `rain` event at 0.75 with the ramp; midnight inside a spell silent; paused indoors; one `clear` event at 0.25; a silent relaunch at full rain.
    - The whole-day 5× run (RTA): no non-finite transform errors (the butterfly fix, `d5f1c1b`).
    - Safe area: the speech panel on the usual, "Give" and "Sell" lines clear of the joystick and 🎒 at 16:9, 20:9 and 4:3, with and without simulated cut-outs (18 runs, every verdict clear).
    - Compared with the M09.3 baseline (`d5f1c1b`, the same probe): L, D, B, RT, T, NPC, NX, SVC, REQ, RTB and the weather phases WX1/WX2 give the same results line for line (numbers aside), except a `y` printed `-0.00` instead of `0.00` in T. The pre-existing findings are unchanged: the routes' 9 / 10 (the probe's "NpcSpot", where the villager stands, FAILED on both), L's walk after the loop (TIMEOUT at (−14.9, 3.5) on both), the probe's three `!is_inside_tree()` messages in SVC and REQ (both), and in RTB at 5× the probe's first tap missing the villager (off screen, 15 m ahead at ~2.7 fps) so no conversation opened and the "moved 0.97 m during the conversation" line is it walking home — identical on the baseline; a rerun opened the conversation and the villager held at 0.00 m. The steady node count is exactly two more (1309 vs 1307): `WeatherEvents` and `RainBirdDisturbance` (the ±3 swings are the randomly spawned bird silhouette).
    - Baseline and scope audit: only the M09.4 files changed. The weather (`weather_controller.gd`, `weather_schedule.gd`, its data, `WorldSimulation.tscn`), `world_clock.gd`, `time_of_day.gd`, `npc.gd`, the wildlife scripts, farming, SaveManager (save v8), GameState, Main, Player, InputManager, the camera, the HUD and every data file are byte-identical to `d5f1c1b`; in `Meadow.tscn` only the appended `WeatherEvents` block is new — the existing-world digest `89878544adee7640` is unchanged.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):**
  - The save file is written in place.
  - The farm `thirsty_for` resets on load and re-save.
  - Stale lines in ARCHITECTURE and the tools README (outside what M09.4 touched).
  - The M08.4 D/B/L probe findings.
  - Event cooldowns are SceneTreeTimers (engine time), so they keep running while the Meadow is parked — unchanged since the event layer; harmless for the rain event (rain can only begin outdoors, and spells are at least 150 s apart).
- **Pending (Android):** deferred by the developer — the birds' reaction on a phone.
- **Files:** changed `scripts/world_simulation/environmental_event.gd`, `scripts/world_simulation/environmental_event_controller.gd`, `scripts/world_simulation/world_simulation.gd`, `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/gd_port.py`, `tools/sims/sim_slice_layout.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-44), `docs/VERTICAL_SLICE_LAYOUT.md`, this plan; new `tools/sims/sim_weather_reactions.py`.
- **Commit:** §15.

### PHASE 10 — EXPLORATION
| Milestone | Objective | Done when | Runtime test | Status |
|---|---|---|---|---|
| M10.1 | Discoveries/secrets/hidden locations as data | New ones need no code | — | `[~]` proven by the Hidden Hollow (data + scene only, no script changed; D-45) |
| M10.2 | Collectibles via inventory; exploration rewards via economy (capped) | Exploration rewards are bounded by one-time progression rewards; repeatable discovery points remain intentionally repeatable under D-21/D-22 (D-45) | Explore | `[~]` the Hollow pays the once-ever `secret_location` reward only; no coins, items or new progression |
| M10.3 | Hidden location in the slice with a clue trail | Found by observation | Find it on device | `[~]` implemented; desktop runtime verified; Android pending |

**M10 — The Hidden Hollow (a fifth secret found by a clue trail; D-45)** `[~]` Implemented; desktop runtime verified; Android pending
- **What:** a new secret place, the Hidden Hollow, 13.0 m north-east of the Secluded Pond Nook, added as data and scene content only — the M10.1 proof:
  - `data/places/hidden_hollow.tres`: "Hidden Hollow", order 55 (in the Journal right after the Nook), secret, no arrival text, no curiosity pairing.
  - Under a new top-level `HiddenPlaces` node in `Meadow.tscn`: its `ExplorationLandmark` (`hidden_hollow`, SECRET_LOCATION, radius 3) at (19.0, −24.0); the clue trail out of the Nook — two `Footprints` (yaw 157°, pointing along the trail), an `UnusualFlowerPatch`, `GlowingMotes` at the hollow's mouth; the ring on its far side — `TreeRound` ×2, `TreeTall`, `MushroomCluster`. Existing prop scenes only; the landmark is the only scripted node; no event, mound top (O-15) or new mechanic.
- **Reward (existing machinery, unchanged):** the first arrival pays the once-ever `secret_location` reward (15 points), saved in the existing `exploration` section (no new field; `SAVE_VERSION` stays 8), shown in the Journal's Places. "Every secret found" now needs five: no migration and no retroactive payment — a paid bonus stays paid (its saved flag); a save with the four older secrets and the bonus unpaid pays 15 + 50 on the Hollow. No coins, items, collectibles or new progression. The bounded lifetime points rise from 520 to 535 (`sim_economy`).
- **M10.2 (reconciled, D-21/D-22 unchanged):** exploration rewards are bounded by one-time progression rewards; repeatable discovery points remain intentionally repeatable under D-21/D-22; exploration generates no coins (D-25).
- **Contracts (`tools/check_project.py`, new section "hidden places (M10, D-45)"):** as listed in `tools/README.md`. Deliberate updates: `sim_slice_layout`'s added content (`HiddenPlaces`, its node-by-node plan and clearance rules; the Hollow's ring exempt from the forest-edge rules, which it checks itself) and the recorded scene digest (`docs/VERTICAL_SLICE_LAYOUT.md`, `97d36b491f83d13d`; the existing-world digest `89878544adee7640` unchanged); the `sim_places` snapshot (the Hollow added, secret count 5) and `sim_economy`'s (`"secrets": 5`). Mutation suite: **36/36 caught**, none by a crash — data (not secret, order before the Nook, a duplicate order, arrival text, a curiosity pairing, made the garden, renamed, file removed), scene (landmark removed, kind 0, radius 5, moved into the Nook's zone, outside the bounds, moved without the plan, a script on a ring tree, an event under `HiddenPlaces`, a nested node, a tree crowding the centre, clues out of order, a gap in the trail, motes outside the hollow, mushrooms on the Nook, a second landmark, an existing node moved, the group renamed, the trail moved into the existing world), script (the Hollow named in a script, four secrets hard-coded, the bonus ignoring its flag, a new save field, coins for a secret, `SAVE_VERSION` 9), reward data (secret 20, every secret 60) and the plan (a clue forgotten, a stale scene digest). Caught only by a simulation: the moved landmark (3), the plan and layout cases, an existing node moved, both reward changes. Caught only by the checker: a script on a ring tree, the Hollow named in a script.
- **Simulations:**
  - New `tools/sims/sim_hidden_hollow.py`: the real `ExplorationManager`, `ExplorationLandmark` and `ExplorationLandmarkController` translated with `gd_port`, on the project's place, reward and scene data — the trail walked frame by frame from the Nook reaches only the Nook and then the Hollow (+15); re-entry and a relaunch pay nothing (restored as found); the Journal row after the Nook; the fifth-secret cases; the save section and version unchanged; no coin or item call; 16 broken designs, all caught by behaviour.
  - `sim_slice_layout`: the Hollow at (19.0, −24.0), clue steps 4.7 / 2.1 / 2.2 / 1.5 / 2.6 m, 8 props, clearance ≥ 0.86 m beyond the rules.
- **Runtime (desktop, Godot 4.7.2, the real game driven by synthesized touches and joystick; probe outside the repository):**
  - HH1 (fresh save, tap): the navigation path Nook → hollow is 13.0 m (straight 13.0); every clue on the navigation mesh (0.00 m); tapping clue to clue reached each, the Hollow unfound until the hollow (3.20 m away at the motes), then "✦ Secret Spot Found ✦ Hidden Hollow +15" once; out to the Nook and back in: 65 → 65; the Journal "3 of 9 places", "✓ Hidden Hollow" right after "✓ Secluded Pond Nook" ("???" before); saved as v8 with `hidden_hollow` in `exploration.secrets`.
  - HH2 (relaunch): found on boot, the Journal row kept, walking into the hollow 65 → 65.
  - HH3 (fresh save, joystick): clue to clue, the Hollow found at the motes (2.74 m, inside its zone), +15 once; out and back 65 → 65.
  - HH4 (prepared v8 saves, the four older secrets): bonus unpaid → +15 and "★ Every Secret Found ★" +50 (60 → 125), kept after a relaunch (125 → 125); bonus paid → +15 only (110 → 125), relaunch 125 → 125. No coins in any run.
  - Regression (the M09.4 set, 52 runs: SVC, REQ, REL, DLG, NPC, NX, RT, NG, MC, MP, T, L, D, F, H, HC, HT, B, the relaunch pairs, the 18 safe-area runs with and without simulated cut-outs, WC1–WC3, RTP, RTA, RTB, WX1/WX2, WR1/WR2), compared with the M09.4 baseline (`5bdc4a6`, the same probe): identical line for line (numbers aside) except two villager taps, both rerun on both trees — NPC identical on the rerun; RTB at 5× (~2.7 fps) misses the villager with its first tap on both (the documented pre-existing finding; only where the miss lands differs). Script errors 0 / 0; non-finite transforms 0 / 0; the engine's `ERR_CANT_OPEN` (75) and `det == 0` (689) lines identical in number on both. The parked Meadow holds exactly 41 more nodes (`HiddenPlaces`, the landmark and the 39 nodes of the eight prop instances); the steady outdoor count +42 (the extra one the randomly spawned bird silhouette). The pre-existing findings are unchanged (routes 9/10, L's walk after the loop, the probe's `!is_inside_tree()` messages, RTB's tap).
  - Baseline and scope audit: no script, `project.godot`, pinned file or save code changed; every data file but the new place is byte-identical to `5bdc4a6`; in `Meadow.tscn` only the appended `HiddenPlaces` block is new (`load_steps` and ext resources unchanged) — the existing-world digest `89878544adee7640` is unchanged.
  - Headless editor: the project imports and opens without errors or warnings.
- **Pre-existing issues (documented, not fixed):** as M09.4; and a save from before M05.2 (version < 5) with four secrets has no bonus flag, which `_was_paid` reads as unpaid, so such a save would pay the 50 on the Hollow (dev-era saves only; unchanged rule from D-21).
- **Pending (Android):** deferred by the developer — M10.3's "Find it on device".
- **Files:** changed `scenes/world/Meadow.tscn`, `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/sims/sim_places.py`, `tools/sims/sim_economy.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-45), `docs/VERTICAL_SLICE_LAYOUT.md`, this plan; new `data/places/hidden_hollow.tres`, `tools/sims/sim_hidden_hollow.py`.
- **Commit:** `e5483d0` (§15).

### PHASE 11 — FIVE ELEMENTS (one at a time)
| Milestone | Objective | Done when | Status |
|---|---|---|---|
| M11.0 | Element definitions + element ids on places/items/discoveries | Data only | `[x]` completed and checked (no runtime component; D-46) |
| M11.1 | Earth prototype mechanic — Nurture (D-47; O-09 resolved for Earth) | Distinct mechanic playable | `[~]` implemented and verified on desktop (D-47); Android pending |
| M11.2 | Water prototype | 〃 | `[!]` O-09 |
| M11.3 | Fire prototype | 〃 | `[!]` O-09 |
| M11.4 | Air prototype | 〃 | `[!]` O-09 |
| M11.5 | Space prototype | 〃 | `[!]` O-09 |

**M11.0 — Element definitions + element ids on places, items and discoveries (D-46)** `[x]` Completed and checked (data and schema only; no runtime component)
- **Objective:** the data foundation for the Five Elements, so later element milestones can be data-driven — an `ElementDefinition` resource, the five elements as static data, an optional `element_id` on places, items and discoveries, the approved initial mapping, and toolkit validation. **Data and schema only: no gameplay behaviour.** M11.1–M11.5 (the element mechanics) stay blocked on O-09.
- **Inputs:** D-03, D-04 (themes), D-05 (the Meadow/Garden is the first Earth prototype; the order Earth, Water, Fire, Air, Space), D-06 (no Rishi content); the data-definition pattern of M03.6 (`PlaceDefinition`), M04.1–M04.3 (`ItemDefinition`) and `DiscoveryDefinition`; the checker's exact field-set contracts.
- **Dependencies:** none outstanding — O-09 blocks only M11.1–M11.5; Android testing is deferred by the developer and does not block a milestone without a runtime component (M10.3 stays `[~]`, Android pending).
- **Files (planned):**
  - New: `scripts/elements/element_definition.gd`; `data/elements/earth.tres`, `water.tres`, `fire.tres`, `air.tres`, `space.tres`.
  - Schema (one line each, plus the comment): `scripts/world_simulation/place_definition.gd`, `scripts/items/item_definition.gd` (its stale "an element arrives with the first item that needs it" comment corrected), `scripts/discoveries/discovery_definition.gd`.
  - Data (`element_id = "earth"`): `data/places/quiet_farm.tres`; `data/items/wild_carrot_seed.tres`, `wild_carrot.tres`, `meadow_herb_seed.tres`, `meadow_herb.tres`, `golden_sunflower_seed.tres`, `golden_sunflower.tres`, `elderbloom_seed.tres`, `elderbloom.tres`.
  - Toolkit and docs: `tools/check_project.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_DECISIONS.md` (D-46), this plan.
  - **Not changed:** `Meadow.tscn` and every scene (existing-world digest `89878544adee7640`, scene digest `97d36b491f83d13d`), `project.godot` (no autoload), `save_manager.gd` and save data (`SAVE_VERSION` 8), every pinned file, `npc_definition.gd`, `crop_definition.gd`, the Journal, HUD and UI, rewards, economy, Wallet, ExplorationManager, NPC, weather, WorldClock, wildlife, farming, camera, player, environmental events.
- **Implementation:**
  - `ElementDefinition`: `extends Resource`, `class_name ElementDefinition`, exactly `@export var id: String = ""`, `@export var display_name: String = ""`, `@export var order: int = 0`; no function, enum or other export.
  - The five elements: `earth` "Earth" 1, `water` "Water" 2, `fire` "Fire" 3, `air` "Air" 4, `space` "Space" 5 — static resources; nothing loads them at runtime.
  - `@export var element_id: String = ""` appended once to each of the three definitions; nothing reads it.
  - The mapping: `"earth"` on the nine files above; every other place, item and discovery left `""` (the conservative mapping — nothing Water, Fire, Air or Space; the pond, hidden places, Overlook, Stone Ring, Mystery Grove Tree, Ancient Seed, Golden Leaf and the herbs stay unresolved by decision).
  - Items carry explicit values — no inheritance through `discovery_id`/`crop_id`.
- **Verification (`tools/check_project.py`, new section "elements (M11.0, D-46)"):**
  - Schema: `element_definition.gd` extends Resource, `class_name ElementDefinition`, exactly `{id: String, display_name: String, order: int}`, no function or enum.
  - Data: exactly five `ElementDefinition` resources in `data/elements/`; file name = id; ids and orders unique; sorted by order the ids are `earth, water, fire, air, space`, the names `Earth, Water, Fire, Air, Space`, the orders `1–5`; no other field set.
  - Fields: `PLACE_FIELDS` and `ITEM_FIELDS` gain `element_id: String` (deliberate updates); a new exact field-set contract for `DiscoveryDefinition` (its eight existing exports plus `element_id`); each of the three declares `@export var element_id: String = ""` exactly once; `NpcDefinition` and `CropDefinition` have no `element_id`.
  - References: every non-empty `element_id` names one of the five; the whole `{file: element_id}` map over `data/places`, `data/items` and `data/discoveries` equals the approved mapping.
  - Integrity: seed and produce items of a crop share one value; a collectible's value equals its discovery's.
  - No consumer: outside the four schema scripts no script names `element_id`, `ElementDefinition` or `data/elements`; inside the three definitions `element_id` appears only in its declaration; no scene and no other resource sets `element_id`; the autoload list is unchanged; the save holds no element.
  - Mutation suite (crash kills reported separately): schema (an extra field, `order` typed String, `order` missing, `class_name` changed, a function); element data (a sixth element, one missing, a duplicate id, a duplicate order, swapped orders, a file name ≠ id, a wrong display name, an extra field); fields (`element_id` removed from each of the three, typed int, a non-empty default, added to `NpcDefinition`, added to `CropDefinition`); references (an unknown id, a wrong-case id, an unapproved assignment, a seed/produce mismatch, a collectible/discovery mismatch); consumers (the Journal, the HUD, a gameplay manager reading `element_id`, an element database autoload, a resource loader for `data/elements`, a Meadow node setting `element_id`, a save section).
  - Static suite (`tools/run_all.sh`), every existing simulation unchanged and passing.
- **Runtime test:** **M11.0 has no gameplay/runtime component** — nothing reads the new data. Verification is therefore a headless editor import (no new error or warning), a headless resource load of the five elements and every place, item and discovery (each has `element_id`, every non-empty value resolves), the schema and checker validation, the static simulations, the mutation suite, and a desktop regression compared with `e5483d0` (expected identical). No player-facing runtime requirement.
- **Definition of done:** the files above exactly; the checker section passing with the approved mapping; every mutation caught; the static suite, import and load checks clean; the regression identical to `e5483d0`; digests, `SAVE_VERSION` 8 and pins unchanged; D-46, ARCHITECTURE and the tools README updated. Then `[x]` (completed and checked; no runtime component, §6).
- **Result (implemented and verified):**
  - Implemented exactly as planned: `ElementDefinition` (three exports, nothing else); the five elements; one `element_id` on each of the three definitions (the stale `ItemDefinition` comment corrected); `"earth"` on the nine approved files, the other 26 places, items and discoveries empty.
  - Checker: the new "elements (M11.0, D-46)" section passes; `PLACE_FIELDS` and `ITEM_FIELDS` gained `element_id` and `DiscoveryDefinition` got its first exact field-set contract (deliberate updates). `tools/run_all.sh`: every check and simulation passes, unchanged.
  - Mutation suite: **36/36 caught, none by a crash** — schema (6), element data (8), fields (7), references (7), consumers (8); all by the checker (the Meadow mutant also by `sim_places`, `sim_hidden_hollow` and `sim_slice_layout`). The seed/produce and collectible/discovery rules were also shown to fire on their own.
  - Headless editor import: no error or warning (as on `e5483d0`). Headless resource load (Godot's own `ResourceLoader`): 5 elements (script variables exactly `id`, `display_name`, `order`), 9 places, 17 items, 9 discoveries all load with `element_id`; the 9 non-empty values resolve; no problem.
  - Desktop regression (the 52-run set plus the Hidden Hollow HH1/HH2), compared with `e5483d0` (the same probe): 53 of 54 logs identical line for line (numbers aside); in L the documented pre-existing walk after the loop times out at the same spot on both, the baseline fitting one more re-tap before its 30 s timeout (timing only). Script errors 0 / 0; non-finite 0 / 0; the engine's `ERR_CANT_OPEN` (54) and `det == 0` (493) lines identical in number; node counts identical (1351 outdoors; 346 indoors with 1114 parked).
  - Scope audit: exactly the planned 23 files; no scene, `project.godot`, autoload, save, Journal, HUD, manager or pinned file changed; existing-world digest `89878544adee7640` and scene digest `97d36b491f83d13d` unchanged; `SAVE_VERSION` 8.
- **Commit:** `c66f895` (§15).

**M11.1 — Earth prototype mechanic: Nurture (D-47)** `[~]` Implemented and verified on desktop; Android pending
- **Objective:** the first playable elemental prototype. Earth as nurture: the player uses one dormant Earth-responsive wild plant in the Meadow and it visibly awakens, holds briefly and relaxes back to dormant — repeatable; "the world responds to care". A distinct Earth interaction based on growth and living physical response — not farming, a spell, a reward or a progression step.
- **Decision:** D-47 resolves O-09 for Earth only. M11.2–M11.5 (Water, Fire, Air, Space) stay `[!]` on O-09.
- **Inputs:** D-03, D-04 (Earth: plants, physical life), D-05 (the Meadow/Garden is the first Earth prototype); D-08, D-09 (the decided Use verb), D-15, D-16 (the generic tap interaction and its range); D-11, D-14 (farming frozen); D-13 (placeholder art); D-17 (save versioning); D-21, D-22, D-24, D-25 (rewards and coins); D-45 (the Hidden Hollow's clue language); D-46 (element data, no runtime consumer); D-47. The `Interactable` contract (availability is `monitorable`; `remove_on_harvest`; verbs as data; the proximity reaction on the root's scale) and the generic Player flow; the grow-in language of `MilestoneReveal` as a visual reference only (it is farming's and is not reused); the slice clearance rules (`docs/VERTICAL_SLICE_LAYOUT.md`).
- **Dependencies:** D-47 and this contract; M11.0 `[x]`, unchanged. Android testing stays deferred under the existing workflow and does not block desktop implementation.
- **Implementation (boundary):**
  - One reusable component, `EarthNurture` (`extends Interactable`), configured only through its own exports and child nodes — no place-specific logic, Meadow node path, place or element id, autoload, farming, reward, save, HUD or element-data dependency. No Meadow-specific script; nothing hard-coded in `Meadow.tscn`, which only instances and configures it.
  - It offers `Verb.USE` while dormant; `USE = 11` is appended to `Interactable.Verb` (D-09's decided verb — no new Nurture verb, not Water; enum values are appended, never renumbered).
  - The cycle: dormant → awakening (each child visual node grows in over 0.7 s, staggered 0.2 s) → hold 6 s → relax 1.5 s → dormant. `interact()` returns once the grow-in has played; hold and relax continue on their own. Unavailable for the whole cycle, so a second interaction cannot restart, stack, duplicate or corrupt it; usable again without limit. The timings may be exports with these meanings.
  - Only child visual nodes animate — never the root's `scale` (the `Interactable` base sets it every frame for proximity feedback).
  - The object: a dormant wild sapling / small wild plant growing from natural ground, placeholder art (D-13), never resembling a farm plot (no tilled mound, seedling stake, farm UI or crop state).
  - The Meadow: exactly one instance, under a new top-level `EarthPrototype` node outside the existing-world digest (unchanged, `89878544adee7640`); the whole-scene digest re-recorded deliberately.
  - Placement (D-47): the closest visually appropriate, navigationally valid location associated with the Quiet Garden within the existing clearance rules (solids, places' zones, decoration, paths, interactable separation, reachability, the world bounds; never a mound top, O-15). This contract fixes no coordinates: not automatically inside the Garden (its 5 m zone has no fully compliant cell), not automatically the first comfortable cell about 10–11 m away. Any exception to a layout rule is stopped and brought for approval before it is implemented.
  - `player.gd` and `input_manager.gd` (pinned) stay unchanged; if the implementation audit finds an unexpected architectural need to change them, implementation stops and reports it.
- **Files (expected; the implementation audit confirms the minimum set before coding):**
  - New: `scripts/elements/earth_nurture.gd`, `scenes/elements/EarthNurture.tscn`, `tools/sims/sim_earth_nurture.py`.
  - Modified: `scripts/interactables/interactable.gd` (`USE = 11` appended — nothing else), `scenes/world/Meadow.tscn` (the `EarthPrototype` block and its scene's ext_resource), `tools/check_project.py`, `tools/sims/sim_slice_layout.py`, `tools/sims/sim_tap_movement.py`, `tools/README.md`, `docs/VERTICAL_SLICE_LAYOUT.md`, `docs/DESIGN_DECISIONS.md`, `docs/ARCHITECTURE.md`, this plan.
- **Explicit exclusions:** no persistence (no save section, key, migration or autosave; `SAVE_VERSION` 8); no reward (points, coins, items, discoveries, Journal entries — D-21, D-22, D-24, D-25); no progression (O-04); no farming change (D-11, D-14; `scripts/autoload/farm_manager.gd`, `scripts/farming/farm_plot.gd`, crop data, the farm API, state, saves and rewards); no runtime element data (`data/elements/`, `element_id`, `ElementDefinition` — D-46's no-consumer rule unchanged); no particles, audio, elaborate VFX, shaders, soil dust or `HarvestBurst`, glowing motes, HUD effects, Journal or discovery cards; no change to the player, input, HUD, Journal, save code, `project.godot` or element data; no other element's mechanic; no new element mapping; no mound-top access (O-15); no Rishi content.
- **Verification:**
  - Static checker coverage (`tools/check_project.py`): the verb list (`USE` from D-09, offered by `EarthNurture`); the component's contract (extends `Interactable`, offers only `USE`, persistent, no reward, save, farming, HUD, autoload or element-data dependency, never sets the root's scale); its scene; exactly one Meadow instance under `EarthPrototype`; D-46's elements section unchanged and still passing.
  - An Earth-specific behavioural simulation, `tools/sims/sim_earth_nurture.py`: the cycle, availability, refusal while active, repeat, no side effects.
  - Mutation tests (kills by a crash reported separately): reward insertion, save insertion, root-scale animation, missing relaxation, re-trigger during the active cycle, farming dependency, HUD dependency, element-data runtime dependency, non-repeatable behaviour, incorrect interaction behaviour.
  - Headless import; layout validation (`sim_slice_layout`: the new group, its plan line, the clearance rules, the existing-world digest unchanged, the scene digest re-recorded); reachability (`sim_tap_movement` and a navigation-mesh walk).
  - Desktop runtime verification; the full desktop regression against `c66f895` (the 52-run set and the Hidden Hollow runs); digest, `SAVE_VERSION` and pinned-file audits.
- **Runtime test requirement:** desktop (the real game, synthesized taps and joystick): reach and use it by tap and by joystick; the full cycle; repeated use; a second interaction during the cycle; a relaunch (dormant); no change to points, coins, items, discoveries, the Journal or the save. **Android ("Use it on device"): deferred under the existing workflow** — it does not block desktop implementation.
- **Definition of done (runtime):**
  1. The Earth object is reachable by the existing generic movement and interaction systems.
  2. The player triggers it through the generic interaction flow.
  3. It performs the Earth Nurture cycle: dormant → awakening → hold → relax → dormant.
  4. The growth is visibly distinct from existing farming behaviour.
  5. The object remains in the world.
  6. It does not behave like Collect.
  7. It does not use farm state.
  8. It can be used repeatedly.
  9. It cannot be re-triggered while active.
  10. It produces no points, coins, items, discoveries or Journal entries.
  11. It produces no save changes.
  12. It produces no progression changes.
  13. It does not consume element data at runtime.
  14. It does not modify the farming system.
  15. It uses one reusable `EarthNurture` component.
  16. The existing-world digest remains `89878544adee7640`.
  17. `SAVE_VERSION` remains 8.
  18. Existing pinned systems remain unchanged.
  19. The full desktop regression passes.
  20. Android verification remains a later gate: after desktop completion M11.1 is `[~]`, not `[x]`.
- **Status transition:** `[ ]` contract written → `[~]` after desktop implementation and verification (**now**) → `[x]` only after the Android gate passes; never `[x]` from desktop verification alone.
- **Result (implemented and verified on desktop; Android pending):**
  - Implemented exactly as contracted: `scripts/elements/earth_nurture.gd` (`EarthNurture`, extends `Interactable`; exports 0.7 / 0.2 / 6.0 / 1.5 s and dormant 0.4; offers `USE`) and `scenes/elements/EarthNurture.tscn` (Area3D on the interactables layer, mask 0, one shape, the shared Indicator, three `Growth` pivots each with one mesh — no body, obstacle, particles, audio, shader or element data); `USE = 11` appended to `Interactable.Verb`; one instance in `scenes/world/Meadow.tscn` under a new top-level `EarthPrototype` node at (6.6, −0.5), position only (`load_steps` 55 → 56). Checker: the M08.3 verb pin extended deliberately to include `USE = 11`, `EXPECTED_VERBS` gained the plant, and a new "earth nurture (M11.1, D-47)" section. Simulations: new `tools/sims/sim_earth_nurture.py`; `sim_slice_layout.py` gained the Earth placement block (`EarthPrototype` outside the existing-world digest); `sim_tap_movement.py` checks the plant is reachable. Docs: D-47, O-09, ARCHITECTURE, the layout plan and the tools README.
  - Static suite (`tools/run_all.sh`): 5/5, every check and simulation passing. `sim_earth_nurture`: 17 broken designs, all caught by behaviour. Mutation suite: **35/35 caught** (7 of them also crash the simulation; every one is caught by the checker).
  - Desktop runtime (Godot 4.7.2 probe): USE through the generic flow by tap and after a joystick approach; unavailable for the whole cycle (taps on it during the cycle never reach it); Growth parts 0.40 → 1.00 → 0.40; usable again at about 8.5 s of game time, repeatedly; root scale never animated; a relaunch starts dormant; leaving mid-cycle parks it (not in the tree, the cycle paused) and it resumes and finishes 5.87 s after returning; 0 points, coins, items, discoveries or Journal entries from the plant (the only points on the probe's walk were the landmarks it passed, and a control walk without using the plant changed no state or save); the save is v8 with no element key. Taps the probe recorded as having no effect were all held longer than InputManager's 450 ms tap limit at the probe's ~7.5 fps (an environment artifact, not a game fault).
  - Desktop regression (the 52-run set plus the Hidden Hollow HH1/HH2, 54 logs), compared with `c66f895` (the same probe): **52 of 54 logs identical line for line (numbers aside)**; script errors 0 / 0; non-finite 0 / 0; the engine's `ERR_CANT_OPEN` (54 / 54) and `det == 0` (493 / 493) lines identical in number; the steady outdoor node count is exactly 12 more (1351 → 1363: the plant and its parts). The two differing logs are L and NPC.
  - **L and NPC are not deterministic in this environment, on either tree.** L and NPC were re-run three times each on both the M11.1 working tree and `c66f895` (12 runs, run in parallel at about 8–22 fps): no script errors in any of the 12; the same classes of varying outcome appeared on **both** trees — door and talk taps registering as `none` (the 450 ms limit at a low frame rate) or `offscreen`, "through-line" walks arriving 7–10 / 10, the talk beside the door opening or not, and the re-tap count of L's documented pre-existing walk after the loop. One baseline NPC run lost sync after a missed door tap and then logged repeated `!is_inside_tree()` messages from the probe reading parked nodes. The variation is pre-existing and not attributed to M11.1; nothing here shows these two phases to be deterministic, and none of the varying outcomes is unique in kind to the M11.1 tree.
  - Scope: only the files above; no farming, save, reward, progression, HUD or element-data code touched; `SAVE_VERSION` 8; existing-world digest `89878544adee7640` unchanged; scene digest re-recorded deliberately (`97d36b491f83d13d` → `b03dc4ae99ac6b03`: the `EarthPrototype` node); all pins unchanged.
  - Pending: the Android/device gate (`[~]` → `[x]` only after it).
- **Commit:** `0e31e10` (§15).

### PHASE 12 — FIVE RISHIS — `[!]` blocked on R-01…R-07
- Only after the Rishi design is formally locked. Milestones will be written from the decisions.

### PHASE 13 — PROGRESSION
| Milestone | Objective | Done when | Status |
|---|---|---|---|
| M13.1 | Unify farm milestones, exploration bonuses and future rewards into one progression record | One path; paid once ever | `[~]` implemented; desktop automated validation passed; device regression pending — one shared recording-and-payment path for the once-ever rewards, each system keeping its own saved record (D-70); O-04 stays open |
| M13.2 | Discovery → Understanding → World Change → New Access → New Discovery (per O-04) | One full chain in the slice | `[!]` O-04 |

**M13.1 — One progression path** `[~]` implemented; desktop automated validation passed; device regression pending (D-70)
- **Developer-approved scope:** before O-04 (which stays open; M13.2 not started); one shared recording-and-payment path, each system keeping its own saved state (no save-format change); once-ever rewards only — D-21's per-session discovery-count bonuses unchanged.
- **Game code:** `scripts/rewards/progression_rewards.gd` (`ProgressionRewards.reach(record, id, rewards, rule)`, one static function, no state); `FarmManager._reach` records and pays through it (pin re-recorded with its reason); ExplorationManager's landmark, secret, curiosity and every-secret rewards through it, the two bonus flags now one record, `_bonuses_paid`, saved as `curiosity_bonus` / `all_secrets_bonus` exactly as before.
- **Tooling:** checker section "one progression path (M13.1, D-70)" and the old-code contracts restated (M05.2, the pay sites, M06.4, the Hidden Hollow, the state registry); `tools/sims/sim_progression.py`; the shared path in `sim_economy`, `sim_milestones`, `sim_hidden_hollow`, `sim_rewards`, `sim_points_coins`, `sim_repeat_rewards` and `sim_state_registry`; `force_stop_check.gd` reads the two flags through `get_save_data()`.
- *Reconstructed 2026-11-01 after the original commit was lost unpushed; D-70's text survived. Results of this reconstruction's runs are in D-70.*
- **Pending:** the device regression — Device Playtest Pack S3.2, S3.5, S4.1 and S4.2 on an exported Godot 4.7.x build (§7): milestone cards, exploration bonuses, relaunch and force-stop exactly as before; `[~]` → `[x]` only on the developer's report.
- **Commit:** `277f2dd` (reconstructed, on `recovery/organic-world-nov-2026`; not merged into `prototype/organic-world` or `main`); the original `d1bc986` was lost unpushed and is not restored.

### PHASE 14 — JOURNAL / COLLECTION
| Milestone | Objective | Done when | Status |
|---|---|---|---|
| M14.1 | Journal sections: discoveries, crops, wildlife, places, secrets, player memories | All sections fed by data | `[~]` Implemented and verified on desktop (real Godot: fixtures, force-stop); Android pending — the last section, player memories, derived only (D-71; commit `3d6bdc9` on `recovery/organic-world-nov-2026`); the others under their own milestones (Places M03.6, the landscape Journal M07.4a, Wildlife M14.1a) |
| M14.1a | Wildlife Journal (first slice of M14.1): rabbit, small bird and butterfly as data; a species is seen once ever when the player enters a creature's existing alert distance; shown in the Journal; saved at once (save v9); no reward | Seen species survive close/force-stop/relaunch; old saves load with none seen | `[~]` Implemented and verified on desktop; Android pending |
| M14.2 | Elements and Rishis sections | After Phases 11–12 | `[!]` |

**M14.1 — Player memories (the last Journal section)** `[~]` Implemented and verified on desktop (real Godot: fixtures, force-stop); Android pending
- **Developer-approved design (derived only, D-71):** a memory describes a moment already lived and appears only where existing saved data reliably proves it — no save v10, migration or new persistent state; nothing inferred from current state; no points, coins, items, relationship change, unlock or reward; no notification. The evidence table is D-71's; unsupported parts were narrowed, not invented (the first secret place is not named). **Final review corrections (2026-11-01):** the garden memory was removed — it repeated the Places list and the garden section — and with it the landmark record; First Seed is the first milestone in any save written by the game.
- **Game code:** `scripts/journal/memory_definition.gd` (`MemoryDefinition`: id, text, order, record, fact_id; three records as constants; no functions) and `data/memories/` — `first_seed`, `first_harvest` (farm milestones), `first_secret_place` (any secret place), `first_rabbit`, `first_small_bird`, `first_butterfly` (wildlife); `journal_manager.gd` loads them (`_load_memories`, data) and derives them on each call (`get_memories`, `is_remembered` — each record owner's own read-only query; nothing stored, no signal); `exploration_manager.gd` gains one read-only query, `get_found_secret_count()`; `journal_screen.gd` adds the Memories section last on the left, only once there is one, one note each. Save format (v9), SaveManager, GameState, FarmManager and every other system unchanged.
- **Tooling:** checker section "player memories (M14.1, D-71)" and the M15.2 note (3 items deferred); the state registry (`journal_manager._memories data`; `player_memories` off the deferred list; `sim_state_registry` +3 broken designs); `tools/sims/sim_player_memories.py`; `save_fixture_check.gd` / `run_save_fixtures.sh` (each fixture's memories against what its raw `save.json` proves — worked out from the JSON, not through the game — in both passes; none from a record the version never saved; a new game remembers nothing); `force_stop_check.gd` / `run_force_stop.sh` (every case's memories survive the kill; `secret` and `sighting` must have made theirs; the new case `sighting_bird` — a real SmallBird — gives the small bird's memory real-Godot coverage).
- **Verification (actual runs, 2026-11-01 reconstruction, desktop):** see D-71 and the recovery report — the checker, `run_all.sh`, the sim (13 broken designs), 28 checker mutations, and real Godot 4.7.2: import clean, 359 save-fixture checks (v0–v4 first seed and first harvest; v5–v8 also the first secret place; v9 also the rabbit and the butterfly), 18 force-stop runs, the collection check, two real-Godot mutants failing. Desktop screenshots (Godot's OpenGL fallback under Xvfb — layout only, not a device check): no section for a new game, a short card for two memories, one card of about ten wrapped lines for all six; points unchanged by opening the Journal.
- **Limits:** a moment lived before its record existed (a secret before save v5, wildlife before v9) is not remembered; memories carry no chronology; the section sits at the bottom of the left column, below Places, Wildlife and the garden.
- **Pending:** device acceptance — Device Playtest Pack S3.13, S4.1 and S4.2 on an exported Godot 4.7.x build (§7); `[~]` → `[x]` only on the developer's report.
- **Commit:** `3d6bdc9` (on `recovery/organic-world-nov-2026`, pushed; not merged into `prototype/organic-world` or `main`) — M14.1's first commit; the lost first implementation was never committed.

**M14.1a — Wildlife Journal** `[~]` Implemented and verified on desktop (real Godot: fixtures, force-stop, regression); Android pending
- **Developer-approved defaults (1–4):** species as data; a sighting at the existing alert distance, once per species ever; no rewards of any kind; persisted in a new save section with a migration, real historical fixtures and an immediate save. **Workflow: Option A** — Commit 1 establishes the v9 history; the genuine v9 fixture is then generated from that commit with the established historical generator, the pending-fixture exception removed and the checks rerun (Commit 2, separately approved). Decision record: D-59.
- **Game code:** `data/wildlife/{rabbit,small_bird,butterfly}.tres` + `scripts/world_simulation/wildlife_definition.gd` (`WildlifeDefinition`: id, name, note, order); `species_id` on `Rabbit.tscn`, `SmallBird.tscn`, `WildlifeButterfly.tscn` (no Meadow instance overrides it); `wildlife_actor.gd` reports its species once (`sighted`), the first frame the player is inside `alert_distance`, before the flee step — the distance it already computes each frame, so the added cost is one boolean test once reported; `wildlife_controller.gd` relays it to `JournalManager.record_sighting()`; `journal_manager.gd` loads the species and keeps the ids seen (`wildlife_sighted` once ever per species); `journal_screen.gd` shows a Wildlife list under Places ("???" until seen) and the count in its summary.
- **Protected files, re-pinned deliberately:** `save_manager.gd` — the `wildlife_sightings` section (`[TYPE_ARRAY]`, written by `JournalManager.get_sightings_save_data()`, applied by `apply_sightings_save_data()`), `SAVE_VERSION` 9, a no-op step 8 and the version note; `game_state.gd` — one connection, `JournalManager.wildlife_sighted.connect(_save.unbind(1))`, and its doc note. Nothing else in either. FarmManager, FarmPlot, InputManager, the joystick, Player, the camera, the E1 rest spot, economy/rewards and `project.godot` byte-identical to the pre-edit manifest (no new autoload — the state lives in JournalManager).
- **Tooling:** M15.2 registry (`journal_manager._sighted_species persistent:wildlife_sightings`, `journal_manager._species data`); M15.3 coverage (the runner's sections and current version read from the build, a sightings check per fixture, `v9_newer` renamed `newer` and stamped `SAVE_VERSION` + 1, the generator's guarded sighting step — regenerating v8 from `adb284c` with it gives an identical `calls.json`, 19/19); a temporary **pending-fixture exception** for Commit 1 only (v9 from the working tree, labelled `"pending": true, "historical": false, "commit": null`) — **removed after Commit 1 `bcdf2ed`**: v9 regenerated from `bcdf2ed` with the ordinary historical path (`v9:bcdf2ed:M14.1a` in `COMMITS`), the PENDING mode, the checker/model allowance, the runner's notice and the pending-only mutant deleted (the checker keeps requiring a real commit in every `meta.json`); M15.4 force-stop case `sighting` (a real Rabbit scene and WildlifeController, the player inside its alert distance, the act must actually see it); checker section "wildlife journal (M14.1a, D-59)"; `tools/sims/sim_wildlife_journal.py`; `sim_economy`'s trigger snapshot (+ the trigger, traced: recorded before its signal, pays nothing); `sim_save_versioning` (the section and step 8); `sim_hidden_hollow`'s "SAVE_VERSION stays 8" restated version-independently (the Hollow added no save version).
- **Verification (actual runs, desktop):** `tools/check_project.py` exit 0 (ALL CHECKS PASSED); `tools/run_all.sh` exit 0 (5/5, 40 simulations); `git diff --check` clean. **Real Godot:** `run_save_fixtures.sh` — ALL SAVE FIXTURES PASSED (318 checks; v0–v9 real — the Commit 1 run had v9 pending, rerun after the historical regeneration; `newer` refused byte-identical; `malformed` ignored); `run_force_stop.sh` — ALL FORCE-STOP CASES PASSED (16: 8 cases × kill + again; `sighting` keeps the rabbit through SIGKILL, re-seeing it pays 0); with GameState's trigger removed the sighting is lost (FAIL), so the harness can fail. **Mutation testing:** `sim_wildlife_journal` 16/16 (15 by behaviour, 1 by a crash — a second identical connection, an error in Godot) + 1 equivalent (the save deferred to the frame's end); file-level 16/16 on temporary copies (checker/sims), none crash-only; real-Godot 3/3 (SaveManager not loading the section, the runner's sections missing it, a sighting at flee distance). Found and fixed during it: the checker accepted an unlabelled `commit: null` meta (now requires a commit outside the pending exception); the force-stop case passed when nothing was seen (it now requires the sighting). **Proximity cost:** `WildlifeActor._process` called directly, 14 creatures × 20,000 rounds, ×3: 1.285 µs (pre-edit) vs 1.310 µs per actor-frame — +0.025 µs, within run-to-run noise (≈0.35 µs a frame for the Meadow's 14). **Regression (desktop probe, all of `e1_reg.sh` incl. notch layouts + E1 input phases E1B/E1E/E1H/E1J/E1K; current tree vs the pre-edit baseline):** 64/64 phases exit 0 on both; 57/64 logs identical (numbers aside); 0 script errors, 0 non-finite either side. Differences: EN1/WX1 save keys gain `wildlife_sightings` (expected); HH1/HH2 Journal rows gain the Wildlife list and count, and the relaunch shows all three species kept (expected — real in-play sightings); L (STUCK vs TIMEOUT, already varying before M14.1a), SVC (veil sampled at STOP — 15 vs 14 of 57 transitions either tree, sampling) and E1E (the nearest object is the wandering NPC or Wild Mint; both stand and interact; the Wild Mint collection logs a pre-existing `monitorable` error, also in the baseline — queued as a separate task) are timing/randomness. Natural play during the probe saved v9 sightings in most Meadow phases. Input: InputManager, joystick, Player, camera and rest spot byte-identical; the input phases match the baseline.
- **Android pending:** sightings in play, the Journal's Wildlife list on a phone, and `adb shell am force-stop` right after a first sighting.
- **Commit:** Commit 1 `bcdf2ed` (the implementation, with v9 pending); Commit 2 `3f2cfaf` — the historical v9 fixture and the exception's removal.

### PHASE 15 — SAVE SYSTEM
| Milestone | Objective | Done when | Status |
|---|---|---|---|
| M15.1 | Full versioned persistence: inventory, crops, discoveries, coins, NPC relationships, world changes, elemental and Rishi progression | Everything important survives close/reopen/update | `[!]` O-04, O-09, R-01…R-07 — today's state is versioned and persisted (M15.2–M15.4); world changes, elemental and Rishi progression wait on their decisions |
| M15.2 | Session vs persistent state documented and enforced | Doc + checks | `[x]` completed and checked (docs + checks only; no game code changed) |
| M15.3 | Old-save compatibility fixtures in `tools/` | Fixtures load | `[x]` completed and checked (tooling; no game code changed; real-Godot fixture runs pass) |
| M15.4 | Save reliability: a landmark or secret reached, the curiosity and every-secret bonuses, a repeat discovery collection and the daily bonus are saved when they happen (world time unchanged, by decision) | A force-stop right after each moment keeps it, with no double payment | `[~]` implemented and verified on desktop in real Godot (force-stop); Android pending |

**M15.4 — Save reliability** `[~]` Implemented and verified on desktop (real Godot, force-stop); Android pending
- **Objective:** progress that already persists is written when it happens, not at the next unrelated save, so a force-stop can't lose it. Proposed by the M15.2 audit; developer-approved with world-time **option A** (no save of its own, no periodic save).
- **Audit before editing (order of mutation, reward and signal):** `mark_landmark_reached` and `mark_secret_location_found` record the place and pay before emitting; a secret then awards the curiosity bonus and the every-secret bonus, each recorded and paid before its own signal; `notify_place_reached` (found seeds) runs after the landmark/secret signal and already saves through `seed_found`. `DiscoveryManager.discover` pays before `discovery_repeated`, but the collectible (Inventory), found seeds (FarmManager) and the daily bonus (DailyDiscoveryManager) are added by **other listeners of that signal**. The daily bonus records `completed_date` and pays before `daily_completed`.
- **Change (`scripts/autoload/game_state.gd` only, re-pinned deliberately):** six connections to `_save` — `landmark_reached`, `secret_location_found`, `curiosity_bonus_awarded`, `all_secret_locations_found`, `daily_completed` (synchronous: each saves its own completed state) and `discovery_repeated` with `CONNECT_DEFERRED` (saves after every listener has added its part). No new variable (the M15.2 registry is unchanged), no save-format change (`SAVE_VERSION` 8), no reward or amount change; D-21's per-session bonuses untouched. Saving writes state only and never pays, so no reward can be paid twice.
- **Real-Godot evidence (`tools/fixtures/run_force_stop.sh` + `force_stop_check.gd`; per case: a setup launch saves the starting state, an act launch performs the moment through the public API, records what the game holds, and is killed with SIGKILL — no pause or close notification —, a check launch reloads and compares, an again launch reloads once more and repeats the moment):**
  - **Before** (HEAD's `game_state.gd`): control (a first-time discovery, already saved at once) PASS; **landmark, secret, curiosity, all-secrets, repeat, daily all FAIL** — e.g. the landmark and its 15 points gone; the repeat collection's points and second collectible gone; the all-secrets case wrote a save (the place's found seed) before the bonus was awarded, so the bonus and its 50 points were lost for good.
  - **After:** all 7 cases PASS, and all 7 "again" launches PASS — the reload is identical, repeating a once-ever moment pays 0, collecting today's target again pays only its discovery points (60), never a second bonus; the repeat collection keeps both its points and its collectible.
  - **Each trigger checked individually (one removed at a time, all cases run):** landmark → only the landmark case fails; secret → only secret; curiosity → only curiosity; all-secrets → only all-secrets; repeat → repeat and daily fail (a daily save alone runs before the collectible is added). **The daily trigger is redundant today**: the daily bonus is only ever completed inside a discovery event whose own save captures it, so removing it changes no case — kept as a cheap safeguard and reported, not counted as a caught mutant. Making the repeat trigger synchronous also passes today (GameState connects after Inventory, FarmManager and DailyDiscoveryManager); deferral guards against that order changing.
- **Checker:** new section "save reliability (M15.4)" — the six connections exactly as above, no periodic save; removing any one of the six fails it (6/6).
- **`tools/sims/sim_economy.py` (developer-approved update):** its autosave-trigger snapshot gains the six triggers; its `AUTOSAVED` table now derives the repeat collection, daily-on-repeat, landmark and secret from GameState's code (the repeat entries require the deferred connection; the secret entry requires the secret, curiosity and every-secret triggers) instead of hard-coding them unsaved; new order assertions read from the code (each reward recorded and paid before its signal; a repeat collection pays before `discovery_repeated`). The crash model's actions now report what the code saves — a claimed once-ever discovery collected again, or a place reached again, returns before paying or any signal, so nothing is saved (both expectations had matched only by coincidence before); a new assertion: no crash loses earnings. Reward amounts, eligibility, D-21 and the source snapshot are unchanged. Result: 3,000 random players, 4,059 crashes, 0 earnings lost, no duplicate payment. The model revealed no duplication, missing reward or inconsistency.
- **Verification (actual runs):** `tools/check_project.py` exit 0 (ALL CHECKS PASSED); `tools/run_all.sh` exit 0 (5/5, 39 simulations); `git diff --check` clean; real-Godot force-stop **before** (HEAD's `game_state.gd`) control PASS and six FAIL, **after** 14/14 PASS (7 cases + 7 second relaunches); per-trigger removal in real Godot as above; file-level mutation (checker + `sim_economy`) **10/10 caught**, none by a crash — each of the six triggers removed (both), the repeat save made synchronous (both), a periodic save added (checker only — the economy model has no time), a landmark signalled before it is recorded and a repeat collection signalled before paying (both, via the order assertions); the daily trigger counts as caught here (the checker's contract) but is **equivalent in behaviour** (real Godot: removing it changes no case). M15.3 real-Godot save-fixture suite ALL PASSED (268 checks, 0 script errors); save-related regression subset (WC1/WC2, SVC/SVC2, E1S/E1R) 6/6 identical, 0 script errors.
- **Android pending:** a force-stop with `adb shell am force-stop` right after each moment keeps it.
- **Commit:** `bcdf2ed` (with M14.1a, E1 and the other save-system work).

**M15.2 — Session vs persistent state** `[x]` Completed and checked (documentation and checks only — no game code changed; no runtime component)
- **Objective:** one authoritative classification of the game's runtime state — persistent (saved and restored), derived (rebuilt from persistent state), session (gone on relaunch, by design) or data (loaded from `data/` / the project each launch) — and checks that keep it complete and true as the code changes.
- **Developer decisions (audit approval):** (1) the late saves stay unchanged and are documented with their data-loss risk; a separate follow-up is recorded (M15.4, proposed); (2) D-21's per-session discovery-count bonuses stay exactly as implemented; (3) elemental progression, Rishi progression, world changes and player memories stay deferred until designed — the checks stop new code bypassing classification without forcing those designs; (4) enforcement covers autoload member variables and FarmPlot's saved state only, not every script.
- **Implemented:** `docs/ARCHITECTURE.md` §11 — the classification (persistent sections and owners, derived, session with the decision behind each, when persistent state is actually written and the known late-save risk, the deferred items) and a machine-readable registry (```state-registry): all **74** autoload member variables (persistent 29, session 22, data 19, derived 4 — counted from the registry), FarmPlot.capture()'s 11 fields, the 4 deferred items. `tools/sims/sim_state_registry.py` holds the rules and runs them on the real sources and on 16 broken copies; the checker's new section "session vs persistent (M15.2)" applies the same rules. Rules: every autoload variable classified exactly once (and no stale entries); every save section's persistent variables live in the autoload that writes it and are read by its save function (or a same-file helper); no derived/session/data variable in a save function's own body; only GameState saves or loads; FarmPlot is the only saved world object (a plain data class may carry save functions only as the type of a classified persistent autoload variable — `ItemStore`, `Inventory._store`); FarmPlot.capture() saves exactly the registered fields; the current M15.3 fixture holds every section; a deferred item with state fails until classified.
- **Found during implementation:** `ItemStore` (`scripts/items/item_store.gd`, a RefCounted, not a world object) defines `get_save_data`/`apply_save_data` as the Inventory's store — the first draft of rule 5 flagged it; the rule was refined (above) rather than the code changed, and a broken copy that relabels `Inventory._store` shows the refinement still catches misuse.
- **Verification (actual runs):** `tools/check_project.py` exit 0 (ALL CHECKS PASSED, 94 scripts); `tools/run_all.sh` exit 0 (5/5, 39 simulations incl. `sim_state_registry`); `git diff --check` clean; `sim_state_registry.py` 16/16 broken copies caught by behaviour; file-level mutation (temporary copies, checker + model) **12/12 caught**, each by at least one M15.2-specific checker error and by the model, none by a crash — a new unclassified autoload variable, a renamed (stale) variable, a session variable saved, a section added unclassified and without a fixture, `save_game()` called from another script, a persistent variable relabelled session, a stale registry entry, FarmPlot saving an unregistered field, a world object saving itself, the current fixture missing a section, a deferred item implemented while deferred, the registry removed; the real-Godot save-fixture suite (M15.3) on a fresh copy of the finished tree: ALL SAVE FIXTURES PASSED IN GODOT (268 checks), exit 0, 0 script errors. Manifest: 62 of the 66 E1/D-56/D-58/M15.3 files byte-identical; the four shared files (`docs/ARCHITECTURE.md`, `tools/check_project.py`, `tools/README.md`, this plan) differ only by M15.2's blocks — removing them restores the recorded bytes exactly. `save_manager.gd`, `game_state.gd`, autoloads, gameplay scripts and scenes, `data/` and `project.godot` unchanged; `SAVE_VERSION` 8.
- **Commit:** `bcdf2ed` (with M14.1a, E1 and the other save-system work).

**M15.3 — Old-save compatibility fixtures** `[x]` Completed and checked (tooling only — no runtime game component; nothing to test on Android)
- **Objective:** one real save file per save format the game has had — v0 (unversioned) to v8 (`SAVE_VERSION`) — loaded by today's build through the existing path, with the values the old version held, and stamped v8 on the next save; plus a newer-than-supported and a malformed fixture. Before this, migrations were proven only by Python models over synthetic saves.
- **Inputs:** D-17 (versioned saves, migration steps), `SaveManager`/`GameState` as they are; the commits that introduced each format: `b76e49c` v0 (M03.6), `c8bca2a` v1 (M04.0), `b14b77a` v2 (M04.2), `a4939ed` v3 (M04.3), `da04f52` v4 (M05.1), `b1891cf` v5 (M05.2), `8f77507` v6 (M08.5), `5416083` v7 (M08.6), `adb284c` v8 (M09.2).
- **Developer-approved contract;** implemented with the E1/D-56/D-58 work still uncommitted, M15.3's additions kept in separate blocks of the four shared files (`tools/check_project.py`, `tools/README.md`, `docs/ARCHITECTURE.md`, this plan). A SHA-256 manifest of the 22 E1/D-56/D-58 files was recorded first; afterwards 18 are byte-identical and the four shared files differ only by M15.3's blocks.
- **Generation (real saves, each version's own code):** `tools/fixtures/saves/generate_all.sh` exports each commit read-only (`git archive`) into a temporary folder; `generate_save_fixture.gd` (run there with `godot -s`) boots that version's main scene and plays a scripted session through its public API — points; two discoveries; Tap to Move; a farm plot prepared, planted, watered and harvested, then replanted (left growing); where the version has them: `Market.sell` (v6+) or `Wallet.credit` (v4/v5 — **no v4/v5 gameplay path credited coins; the public API did**, so those wallets hold one entry a real v4/v5 player could not have), a landmark and a secret, a completed conversation (v6+), the accepted request (v7+), a clock advance (v8) — and saves with that version's `SaveManager`. Every call and result is in `calls.json`; `expected.json` is what that version held in memory (its own getters, not the file); `meta.json` names the commit and the generator. All nine ran under Godot 4.7.2 with 0 script errors; every call succeeded. Each file holds exactly its version's sections (v0 the six, no stamp; `items` v2+, `wallet` v4+, `exploration` v5+, `relationships` v6+, `requests` v7+, `world_time` v8). Negatives, constructed from the v8 save by `make_negative_fixtures.py`: `v9_newer` (stamped 9, an unknown section) and `malformed` (cut in half).
- **Checks:**
  - **Real Godot** (`tools/fixtures/run_save_fixtures.sh`, headless, each run in its own data folder): every fixture placed as `user://save.json` and loaded by the game's own `GameState` at boot; compared with `expected.json` (points, discoveries, journal, movement mode, seeds and produce per crop — v0/v1 through the 1 → 2 move —, farm milestones, plots exactly except the three clock-derived fields within 0.05 s, inventory v3+, wallet v4+, exploration v5+, friendship v6+, request v7+, world time v8; sections a version never saved equal a new game); re-saved (`save_version` 8, exactly today's 12 sections); a second launch re-checks the re-saved file. **Result: ALL SAVE FIXTURES PASSED IN GODOT (268 checks), exit 0, 0 script errors;** the only warnings are the intended three (malformed ignored; v9 refused; v9 not overwritten — file byte-identical).
  - **Model** (`tools/sims/sim_save_fixtures.py`, in `run_all.sh`): the same files through the Python port of today's `SaveManager`, tied to its source (load order, newer-save block, every section applied); 4 broken ports all caught by behaviour; 1 equivalent for real saves (the type filter — real saves never hold a wrongly typed section; `sim_save_versioning` covers it).
  - **Checker:** new section "save fixtures (M15.3)" — a fixture for every version up to `SAVE_VERSION` (a bump without one fails), each stamped and written by the commit `generate_all.sh` names, `v9_newer` newer than the build, `malformed` unparseable, the runner never loading/migrating a save itself, no game code loading from `tools/`. The D-42 `WorldClock` rule exempts exactly the two fixture tools (they read the clock to compare, or advance it inside an exported old tree), with the reason recorded.
- **Mutation testing** (temporary copies; checker + model + real Godot): 13 broken designs, **13/13 caught** — the 1 → 2 step skipped, step 4 missing, a newer save loaded, the wallet not restored, the 1 → 2 move dropping the basket, the v5 fixture deleted, v3 restamped 2, v6 truncated, v2 expected points off by one, v0 expected seeds changed, v9 made current, v8's commit dropped from `generate_all.sh`, the runner loading the save itself. No kill by a crash. Found and fixed during it: the model now asserts the source structures it ports (it missed "a newer save loaded" and "wallet not restored" before; caught after), and the Godot harness requires v0..`SAVE_VERSION` (it missed a deleted fixture before; caught after). Model-blind by nature: a change only in GDScript logic the port re-implements (the basket move) — real Godot catches it.
- **Regression (desktop, Godot 4.7.2 probe, a fresh copy of the finished tree):** the save-related subset — WC1/WC2 (world time, fresh + relaunch), SVC/SVC2 (services + relaunch), E1S/E1R (seated save + relaunch) — **6 / 6 logs identical** to the previous E1 runs (numbers aside), script errors 0 / 0, `ERR_CANT_OPEN` 1 / 1 each; every game file byte-identical to the 59-log regression copy.
- **No migration defect found.** `SAVE_VERSION` 8; `save_manager.gd`, `game_state.gd`, autoloads, gameplay scripts, scenes, `data/`, `project.godot` and every E1/D-56/D-58 file unchanged.
- **Limits:** the fixtures' `daily_discovery` dates are the generation day, so that section is not compared (a later day re-rolls it); regenerating reproduces the method, not the bytes (timings and dates differ). The real-Godot runner is not in `run_all.sh` (it needs a Godot binary).
- **Commit:** `bcdf2ed` (fixtures v0–v8 from their historical commits, with M14.1a, E1 and the other save-system work); the v9 fixture became historical in `3f2cfaf`.

### ORGANIC WORLD REDESIGN — Stage B0 (art prototype)
**Stage B0 — Organic art prototype** `[~]` Implemented and verified on desktop on `prototype/organic-world` (from `3f2cfaf`); visual review on PC and Android pending; committed as `c0d1670`. Decision record: D-60. Stage A (expansion to ~128 × 96 m, growing west and north) is separate and not started.
- **Assets (offline, `tools/art/generate_organic_assets.gd`, fixed seeds, byte-reproducible):** organic round, tall (columnar) and wide (spreading) trees; two faceted rocks; a layered bush with fronds; a grass tuft; the Great Tree (banyan-peepal on a stone katte, buttress and aerial roots, layered umbrella canopy on spreading limbs, kalava threads, diyas); ground and path samples. Shared materials: bark, rock, earth (vertex colour), foliage and grass on `shaders/organic_foliage.gdshader` (`sway.gdshader` unchanged).
- **Game change:** six prop scenes (`TreeRound`, `TreeTall`, `TreeWide`, `Rock`, `Bush`, `GrassClump`) show the new meshes; their root, `CollisionShape3D` and shape blocks are identical to `3f2cfaf`. The Great Tree, rock B and the ground/path samples live only in `scenes/dev/organic_preview/` (not loaded by the game). `Meadow.tscn`, its materials, the digests, `project.godot`, `export_presets.cfg`, `data/`, `scripts/` and the save fixtures unchanged.
- **Measured (real Godot, the actual meshes):** triangles — round 1,251 / tall 738 / wide 1,138 (budget 1,500 each), rock A 240 / rock B 240 (300), bush 400 (600), grass 30 (60), Great Tree 6,293 (8,000). Bounds — low-band (trunk) reach 0.209 / 0.166 / 0.258 m against 0.25 / 0.21 / 0.29; root band 0.508 / 0.387 / 0.627 m against 0.60 / 0.50 / 0.70; canopy bottom 1.60 / 1.44 / 1.40 m against at least 1.20 / 1.20 / 1.10; canopy reach 1.16 / 0.94 / 1.56 m against 1.50 / 1.20 / 1.80; rock 0.50 m reach, 0.50 m high (0.60 / 0.60); bush 0.45 / 0.61 m (0.50 / 0.70); grass 0.21 / 0.39 m (0.40 / 0.45).
- **Verification:** see the Stage B0 report (checker, run_all, `tools/art/run_organic_checks.sh`, save fixtures, force-stop, regression vs `3f2cfaf`, navigation-mesh hash, mutations, relative render measurements, screenshots).
- **Commit:** `c0d1670` (pushed to `prototype/organic-world`; not merged into `main`).

### ORGANIC WORLD REDESIGN — Stage B0.1 (art refinement) and A0 (village blueprint)
**Stage B0.1 — Organic art refinement** `[~]` Implemented and verified on desktop on `prototype/organic-world` (from `c0d1670`); visual review on PC and Android pending. Decision records: D-60 (B0.1 refinement), D-61 (live ground and paths). **A0 — Village blueprint** `[x]` documentation only: `docs/VILLAGE_BLUEPRINT_A0.md` (zones, coordinates, paths, camera, navigation and mobile-performance notes, open decisions). Stage A itself is not started.
- **Art (D-60, B0.1):** hybrid approach — the procedural generator refined first (canopy envelope normals, baked inter-clump occlusion, fringe clusters, two-level branching, fluted trunks, roots curving into the soil, chiselled rocks, a layered Great Tree crown); an authored low-poly Great Tree stays the fallback after review. Approved budgets: 2,000 per ordinary tree, 400 per rock, 12,000 for the Great Tree. Foliage shader: per-instance colour variation, wrapped diffuse, rim. Landmark foliage material with an opt-in canopy fade (off by default). Preview rebuilt with its own sky and lighting; ground/path sample meshes removed.
- **Live game (D-61):** only `Material_ground` and `Material_path` in `Meadow.tscn` become shader materials (organic grass patches; worn paths with ragged edges blending into the grass). No node, transform, mesh, collider, navigation or layout change — enforced by `check_project.py` (scene hash with the two materials masked equals `3f2cfaf`); layout digests and the navigation mesh (445 vertices / 561 polygons) unchanged.
- **Measured (real Godot, the actual meshes):** triangles — round 1,827 / tall 1,051 / wide 1,730 (budget 2,000 each), rock A 400 / rock B 380 (400), bush 580 (600), grass 60 (60), Great Tree 11,064 (12,000). Bounds — low-band (trunk) reach 0.218 / 0.172 / 0.269 m against 0.25 / 0.21 / 0.29; root band 0.551 / 0.429 / 0.632 m against 0.60 / 0.50 / 0.70; canopy bottom 1.77 / 1.48 / 1.61 m against at least 1.20 / 1.20 / 1.10; canopy reach 1.10 / 0.89 / 1.55 m against 1.50 / 1.20 / 1.80; rock A 0.50 m reach, 0.52 m high, rock B 0.45 / 0.34 m (0.60 / 0.60); bush 0.43 / 0.60 m (0.50 / 0.70); grass 0.20 / 0.40 m (0.40 / 0.45). Great Tree: reach 7.86 m, height 9.43 m, canopy bottom 4.62 m.
- **Finding for Stage A:** at the follow camera's angle the Great Tree's crown hides the player completely when the player is under or north of it; the opt-in fade solves this without a script or camera change (see the blueprint, §4).
- **Verification:** see the B0.1 report (checker, run_all, `tools/art/run_organic_checks.sh`, save fixtures, force-stop, boot errors, regression vs `c0d1670`, navigation-mesh hash, mutations, relative render measurements, screenshots).
- **Commits:** `72abe46` (ground and paths), `7e4cd73` (B0.1 art), `cd43646` (A0 blueprint) — on `prototype/organic-world`, not merged into `main`.

### ORGANIC WORLD REDESIGN — A0 Village World Design Lock
**A0 — Village World Design Lock** — approved by the developer (2026-10-19, with two conditions); documentation and
an offline layout model only, no runtime component. **It authorises no construction: Stage A waits for the Phase 16
gate on an exported Godot 4.7.x Android build (§7, §8).**
- **Files:** `docs/VILLAGE_DESIGN_LOCK_A0.md` (the lock: principles, bounds, camera-frame findings, the Great Tree,
  paths, seats, render hypotheses, open decisions OD-1–OD-11, the post-gate sequence, and a machine-readable
  ```village-plan block); `tools/sims/sim_village_plan.py` (run by `tools/run_all.sh`); a correction note at the top of
  `docs/VILLAGE_BLUEPRINT_A0.md` (its text kept); D-64 (the approved principles only).
- **Findings:** the fixed −42° camera frames ~9 m ahead from a seat and ~20 m standing, so there are no vista
  viewpoints (the South Ridge stays a provisional quiet resting place) and landmarks are discovered close; the
  blueprint's road crossed the house, its Great Tree position met a west edge band, its square met a strip canopy and
  its South Village met the west strip — all corrected in the lock and checked by the model.
- **Render figures:** desktop software-rendering baselines from the W1 commit (`ca9b3b0`) only; the view-cost
  comparisons are hypotheses, not mobile acceptance thresholds. Android frame rate and navigation bake time stay
  unmeasured until an exported Godot 4.7.x build is tested on a device.
- **Decided:** OD-1 staging — option (b), Stage A (x −64 … 32, z −32 … 32) first (D-65, 2026-10-20; planning sequence
  only, no construction).
- **Decided:** OD-2 occlusion — option (a), paths and seats south of the trunk, as the layout rule (D-66, 2026-10-20;
  planning only; no camera change, the fade stays off, runtime occlusion unresolved until A3 is tested).
- **Open (not decided):** OD-3 stream/waterfall form, OD-4 lotus ghat, OD-5 viewpoints,
  OD-6/OD-7 sanctuary location, meaning and reward, OD-8 navigation regions, OD-9 cultural review, OD-10 target and
  waterfall timing, OD-11 edge backdrop — each with a recommendation, none adopted.
- **Next (after the gate only):** A1 ground/rim/bounds/bands → A2 road, threshold, square → A3 Great Tree, seats, tree
  road → A4 south village; Stage B after Stage A is accepted on the phone.

### PHASE 16 — VERTICAL SLICE GATE
The small area must feel like a coherent real game. All must pass **on Android**:

- [x] enter the area
- [x] comfortable movement (both modes)
- [x] camera feels good
- [x] tap an object; it responds correctly
- [x] collect something
- [x] receive coins and progression
- [x] discovery appears in the journal
- [x] farming: plant, grow, harvest
- [x] approach and talk to an NPC
- [x] enter the house; the interior loads
- [x] a progression milestone
- [x] one elemental prototype
- [x] save/load
- [x] returning feels meaningful

No large world expansion before this gate passes.

**Gate results (developer reports, recorded 2026-12-02).** **All 14 items are reported Pass** on an exported Godot 4.7.x Android build: 11 in the first report, 3 in the second.
- **Gate status: SATISFIED (developer, 2026-12-02).** Every item is reported Pass on an exported Godot 4.7.x Android build, by the developer's report (plan §7).
- **What this does not do:** it authorises no construction. Each Stage A step (A1–A4) still needs its own approval (lock §11), and A3 also needs the OD-9 review (D-67). It does not complete M01.6 or move any `[~]` milestone to `[x]`.
- **Build:** the same as M01.6's first report: Route B, the exported APK of `4c81035`, SHA-256 `57f4dbf6…0738`, OPPO Reno8 Pro 5G, Android 14.
- **The developer's eight grouped checks, all reported Pass on this APK:**
  1. collect an item and see it in the Journal;
  2. plant, grow, water and harvest crops;
  3. sell items and receive coins;
  4. approach an NPC and complete a conversation;
  5. enter and explore the house interior;
  6. Earth — Nurture interaction;
  7. save, close, reopen and retain progress;
  8. progression milestone and meaningful return experience.
- **How the items were ticked:**
  - *enter the area:* M01.6 S1.1 Pass.
  - *collect something* and *discovery appears in the journal:* group 1.
  - *receive coins and progression:* groups 3 and 8.
  - *farming:* group 2.
  - *NPC:* group 4.
  - *house:* group 5.
  - *a progression milestone:* group 8.
  - *one elemental prototype:* group 6 (Earth — Nurture).
  - *save/load:* group 7.
  - *returning feels meaningful:* group 8 (the developer's judgement).
- **Second report (developer; same APK and device: `4c81035`, SHA-256 `57f4dbf6…0738`, OPPO Reno8 Pro 5G, Android 14):**
  - *comfortable movement (both modes):* reported Pass (comfortable movement in both modes).
  - *camera feels good:* reported Pass (camera bounds and zoom).
  - *tap an object; it responds correctly:* reported Pass (object interaction and tap feedback).
  - These are gate results, not results for M01.6's individual tests (S2.2, S2.6–S2.8 stay as recorded under M01.6).

### STAGE A — A1 Construction Task 1: ground, rim and camera bounds (developer-approved, 2026-12-02)
- **Approved scope:**
  - extend the ground from 64 × 64 m to the Stage A footprint, 96 × 64 m: x −64 … 32, z −32 … 32, centre (−16, 0);
  - update the WorldRim and the camera bounds to match;
  - preserve the Meadow and all gameplay, navigation and saves;
  - reserve corridors C-N (x −37.5 … −33.5, z −32 … −28) and C-W (x −64 … −60, z −3 … 1) as tree-free strips.
- **Excluded:** buildings, trees or vegetation, roads, decorations, new systems and farm plots.
- **Status:** implemented and desktop-verified; Android pending.
  - A1 as a whole (lock §11) stays open: its west and north tree bands are a later task.
  - Adding C-N and C-W to the lock's checked plan (U-8) remains a separate approval. This task places no trees, so both corridors are clear.
- **`scenes/world/Meadow.tscn`:** only these lines changed; no other node moved.
  - `PlaneMesh_ground`: 96 × 64 with `center_offset` (−16, 0, 0).
  - `BoxShape3D_ground`: 96 × 0.2 × 64; the ground collider at (−16, −0.1, 0).
  - `CameraBounds`: at (−16, 0, 0), 96 × 64.
  - WorldRim:
    - North and South walls: 98 m long (`BoxShape3D_rim_x`), at x −16;
    - West wall: at x −64.5;
    - East wall: unchanged.
  - `Terrain` and `Ground` stay at the origin. Still one plane and one collider: no seam, same height, and the world-space ground shader continues the pattern.
- **Deliberate check updates:**
  - `check_project.py`: the camera bounds must equal the ground plane's size and centre, and the ground collider must match. D-61's Meadow hash maps exactly the A1 lines back to their earlier form.
  - `sim_camera_bounds.py`, `sim_slice_layout.py`: read the bounds' centre; the camera edge walk is longer.
  - `sim_village_plan.py`: "the existing ground" stays the 64 × 64 Meadow, and the scene's ground must equal Stage A.
  - `docs/VERTICAL_SLICE_LAYOUT.md`: digests re-recorded (`089f5000b45f77a2`, `268369e7b2bb4578`); only the bounds, ground-collider and rim rows changed.
- **Desktop verification (Godot 4.7.2, scratch copies of `124061d` before and after):**
  - **Checks:** `tools/run_all.sh` passes 6/6; GDScript API and syntax steps ran too.
  - **Checker mutations:** 8 of 8 caught — bounds size, bounds centre, collider offset and size, plane offset, west rim, spawn, Terrain moved.
  - **Navigation:** the runtime-baked navigation mesh now spans x −63.25 … 31.5 (was −31.25 … 31.5), the same edge margin as before. The west area is 94.6 % navigable (the rest is the edge margin).
  - **Reachability:** from the spawn, (−40, 0), (−48, −14), (−60, 0), (−60, ±30) and (−63.4, 0 / ±31.4) are reached through the west strip's natural gaps; a target at (−70, 0) ends at the edge, x −63.25.
  - **Boundaries:** rays stop at the walls on all four sides (x −64 and 32, z ±32), and ground rays hit y = 0 across the new area.
  - **Existing navigation:**
    - 20 interactable routes and 256 Meadow routes from the spawn: all still reachable.
    - 241 of 256 are identical. 15 routes ending near the old west edge (x ≤ −22) changed length by −1.5 … +1.2 m.
    - 12 of about 14,400 Meadow sample points, each 0.3–0.7 m from a west-strip tree collider, are no longer navigable; 262 near the old edge became navigable.
  - **Bake time (desktop):** 378–397 ms before, 389–411 ms after.
  - **Wildlife:** stays in the Meadow (14 creatures, west-most x ≈ −17.6 over 120 s).
  - **Runtime checks:** collection, force-stop (18 cases) and save fixtures (359 checks) pass before and after.
  - **Render (software, relative only):** draw calls at the four existing views are within ±1 %.
- **Android pending:** a new debug APK (export needs approval); S2.11 load time old vs new; walking to all four edges; leaving the Meadow west and returning; S1.1–S1.3, save and relaunch; frame-rate and heat impressions.

### WORLD EXPERIENCE — PEACEFUL PLACES (Group E)
The authored rest spots deferred by Phase 09's world-direction constraint start here, one small prototype at a time.

| Milestone | Objective | Done when | Status |
|---|---|---|---|
| E1 | Pond Edge Rest Spot Prototype — the first rest spot (D-48), at the pond's west-side compliant location, using the settle camera (D-49) and the seated player state (D-57) | Defined by its design contract | `[~]` implemented and verified on desktop; Android pending |

- **Decided:** D-48 Rest Spot · D-49 Settle Camera · D-50 Peaceful-place experience · D-51 World-driven presence · D-52 Soft time and weather · D-53 Great Tree (future; not part of E1) · D-54 Wellness separation · D-55 Audio approach · D-56 Mobile interaction while seated · D-57 Seated Player state (see `docs/DESIGN_DECISIONS.md`). D-48–D-52 and D-55–D-57 are implemented by E1; D-53 and D-54 remain directions.
- **Rest Mode (D-62) — decided (R0); R1–R4 implemented and desktop automated validation passed. Not yet accepted: the licensed nature ambience is pending (a temporary technical placeholder plays), listening validation is pending, and real Android device validation is pending.** Partly supersedes D-49, D-55 and D-56 (exact clauses in D-62): a closer seated view (8 m), bounded seated yaw (±45°, reset every sit) and pinch (7–10 m), a Stand Up button beside the existing tap exits, movement disabled until the camera is fully restored, and a fading location ambience with a session-only mute (placeholder audio first). D-48's no-reward, no-pressure principles and its rule that sitting is never saved stand. Phases R1 (seated controls, Stand Up) · R2 (closer view, bounded pinch) · R3 (bounded yaw) · R4 (ambience, mute), each separately approved; the versioned E1 probe (`tools/runtime/`, P0.2) carries today's contract and is updated deliberately by each phase. **R1:** seated joystick/keyboard movement is ignored and stays locked until the camera has fully restored (`FollowCamera.settle_ended`); the joystick is hidden for that span; a Stand Up button (HUD, shown only while seated) stands through Main → `Player.stand()`; `player.gd`, `follow_camera.gd` (`CAM_BEHAVIOUR` lines unchanged) and `HUD.tscn` re-pinned deliberately; probe E1A/E1B/E1K expectations updated and phase E1T added. **R2:** the Pond Rest Spot settles to 8 m (was 12 m) and, once settled, pinch and wheel stay within the spot's seated range 7–10 m (ignored while the settle or release eases); standing restores the exact pre-sit view whatever the pinch did and every sit starts again at 8 m; the normal 7–15 m zoom is unchanged outside Rest Mode; `follow_camera.gd` re-pinned deliberately (`CAM_BEHAVIOUR` lines unchanged); probe E1A/E1C expectations updated, E1E's another-object check made object-agnostic (at 8 m the villager is off screen, so the probe taps a WildMint) while requiring that object's own interaction to run, and phase E1Z added. **R3:** seated, a one-finger drag turns the view within ±45° of its pre-sit yaw (anywhere: InputManager's joystick is off while seated); never while standing or easing; every sit starts at the default yaw and the release restores it before movement returns; `follow_camera.gd` and `input_manager.gd` re-pinned deliberately (`CAM_BEHAVIOUR` and tap routing unchanged); probe phase E1Y added; the R3 input audit made a seated look-around that ends near its start never a tap. **R4:** the rest ambience fades in on sitting and out on standing (one playback; a re-sit mid-fade carries on), with a session-only mute beside Stand Up (never saved; settings, `SAVE_VERSION` and fixtures unchanged); no audio asset — a code-generated **temporary technical placeholder** (a 2.75 s noise loop, not the intended sound) plays until a licensed recording is assigned to `AmbientAudioManager.rest_ambience` (none could be obtained: the session's network policy refused every source; requirements in `docs/AUDIO_ASSETS.md`); validated automatically on desktop, not by listening, not on Android; `HUD.tscn` re-pinned deliberately; probe phase E1M added and E1S/E1R check the mute across a save and relaunch.
- **E1 location:** the pond's **west-side compliant location** (roughly (4.2–4.8, −11.2 … −12.4), about 6.2 m from the pond centre, inside the existing layout clearance rules; the exact point is fixed by the design contract and checked by the layout simulation at implementation). **No south-side layout exception** — the camera-facing south side has no compliant cell and is not used.
- **Not decided:** pitch changes (left for a later viewpoint decision, not part of E1).
- **E1 design contract and implementation audit: complete.** The audit fixed the seat cell (about (4.30, −12.12), 6.5 m from the pond centre, inside every layout rule with a 0.30 m margin; reachability shown by the static model, to be confirmed at runtime) and approved three implementation decisions:
  - **D1 — camera base-zoom memory:** `FollowCamera` owns the temporary settle/release transaction; it captures the base distance and original framing offset only when entering from a fully released state; settle eases to the rest spot's authored values; release restores the exact captured values; a sit that begins during a release cancels the release and continues from the current values without replacing the original base; pinch is blocked for the whole settle/release transaction; the camera stays area-agnostic.
  - **D2 — Movement button:** the Movement mode toggle is quieted with the other non-essential HUD; `MobileControls`/joystick stays fully visible and usable.
  - **D3 — second tap during the walk to the seat:** the rest spot stays available until the player actually enters SEATED; a second tap on the same seat while walking to it is a repeated request (a no-op) and does not cancel the pending sit; the seat becomes occupied when SEATED begins.
- **Authorised and implemented (developer, after the B7 checkpoint `0e31e10`).**
- **Result (implemented and verified on desktop; Android pending):**
  - Implemented exactly as contracted: new `scripts/peaceful/rest_spot.gd` (`RestSpot`, extends `Interactable`; offers `USE`; exports settle distance 12 m, framing offset (2, −2), settle and release 1.5 s; `interact()` only asks to be sat on, refused while occupied) and `scenes/peaceful/RestSpot.tscn` (Area3D on the interactables layer, one shape, the shared Indicator, a `SeatPoint` marker, one placeholder Seat mesh with no collider); one instance in `scenes/world/Meadow.tscn`, `PeacefulPlaces/PondRestSpot` at (4.3, −12.12), yaw −118.7° (position and yaw only; `load_steps` 56 → 57). `scripts/player/player.gd`: the generic SEATED state — `sit()`/`stand()`/`seat_ended`, arrival within 0.5 m through the ordinary navigation, the D-56/D3 input rules, the seated cue (re-pinned deliberately). `scripts/camera/follow_camera.gd`: the settle transaction (D-49, D1; re-pinned deliberately, `CAM_BEHAVIOUR` unchanged). `scripts/main.gd`: rest-spot routing. `scripts/ui/hud.gd`: `class_name GameHUD` and `set_quiet()` (D2). `Player.tscn`, `input_manager.gd`, `FollowCamera.tscn`, `HUD.tscn`, `Main.tscn`, `interactable.gd`, `project.godot`, the autoloads and the M11.1 files are unchanged.
  - Checker: deliberate updates — `AnimState` gains SEATED; `_facing_angle` may also be set by `_finish_navigation()`; Main may use `sit()` and the two state signals; `EXPECTED_VERBS` gains the rest spot; the two re-pins — and a new "rest spot (E1, D-48–D-57)" section (the RestSpot, its scene and placement, the Player's seated contracts, the camera transaction, the offset writer, Main's routing with no autoload, the HUD's quiet function). Simulations: new `tools/sims/sim_rest_spot.py`; `sim_slice_layout.py` gained the rest-spot block (`PeacefulPlaces` outside the existing-world digest); `sim_tap_movement.py` checks the seat is reachable.
  - Static suite (`tools/run_all.sh`): 5/5, every check and simulation passing. `sim_rest_spot`: **38 broken designs, all caught by behaviour** (none by a crash). File-level mutation suite (checker + the E1 simulations on temporary copies): **36/36 caught**, 3 of them also crash the behavioural simulation (each caught by the checker); one (a save call in Main's routing) was first caught only by the simulation, and the checker now also bans autoloads there.
  - Desktop runtime (Godot 4.7.2 probe, ~7.5 fps): the seat reached by tap from the path and after a joystick approach; SEATED begins 0.23–0.26 m from the seat point, facing the pond (118.7°), the seat occupied; the camera settles to exactly 12 m and (2, −2) in about 1.6 s; the HUD quiet (top bar and thumb buttons faded, every control ignoring touches, the Movement toggle included) with `MobileControls` untouched; seated for 30 s of game time the clock advanced exactly 30 s, the villager walked home across the evening boundary, birds moved, weather clear, nothing paused or sped up; a ground tap and three wheel notches changed nothing; tapping the player, joystick (standing and moving within two physics frames) and keyboard (a real key event) each stood the player; the camera returned exactly (11 m, (0, 0.08)), the HUD returned with its own mouse filters; exact restores from 7, 9.3, 11, 13.7 and 15 m; standing mid-settle, sitting again mid-release (a wheel notch then ignored) and five cycles all ended exactly at the base; an area swap while seated stood the player and gave the interior 7.5 m, then the outdoor zoom exactly; a repeated (routed) tap on the seat during the walk kept the sit (D3), a ground tap or joystick during the walk gave it up (`seat_ended(false)`, camera and HUD untouched, seat free); tapping another object while seated stood the player and carried on (a WildMint collected; an NPC talked to); a save made while seated is v8 with no seat key, and a relaunch starts standing; 0 points, coins, items, discoveries or Journal entries from sitting.
  - **Observed in the first pass — tapping the occupied seat stood the player** (the seat was unavailable while occupied, so a tap fell through to the player). **Resolved by the developer's decision D-56 Option A** (follow-up below).
  - **Probe limits, not game faults:** at ~7.5 fps some probe taps registered as `none` (held past InputManager's 450 ms tap limit) and were retried; a real second tap during the ~0.6 s walk to the seat landed on the ground beside it because the camera was moving (a ground tap before sitting, which correctly gives the sit up), so D3 was demonstrated through InputManager's own routed signal; the InteractionZone's behaviour when an overlapping object's availability changes was measured (the seat stays in the zone list) and the simulation models it so.
  - Desktop regression (the 52-run set plus HH1/HH2 and EN1–EN4/ENC, 59 logs), compared with `0e31e10` (the same probe): **55 of 59 logs identical line for line (numbers aside)**; script errors 0 / 0; non-finite 0 / 0; `ERR_CANT_OPEN` 59 / 59, `det == 0` 539 / 539 and the probe's `!is_inside_tree()` lines 6 / 6 identical in number; the steady outdoor node count is exactly 7 more (1363 → 1370: `PeacefulPlaces` and the rest spot). The four differing logs show the documented pre-existing variation, each kind also seen on the base: L (the re-tap count of its known walk), NPC (through-line taps landing on the villager or the ground), EN1 (a tap registering as `none` on the base) and T (one walk to the house door STUCK on the working tree — T re-run twice on each tree: the same STUCK walk also occurred on the base, and both later working-tree runs arrived).
  - Scope: only the files above; no save, reward, progression, audio or wellness code; `SAVE_VERSION` 8; existing-world digest `89878544adee7640` unchanged; scene digest re-recorded deliberately (`b03dc4ae99ac6b03` → `74b798c48a19466b`: the `PeacefulPlaces` node).
  - **Follow-up (developer-approved decisions 1–4): the D-56 occupied-seat fix and the floating joystick (D-58).**
    - **D-56, Option A** (no protected file): `RestSpot.set_occupied()` sets only a private `_occupied` flag — availability is never touched, so the occupied seat stays tappable; occupied, it offers no verb and refuses `interact()`. The Player ignores a tap on the seat it sits on (`target == _seat_source and (_seat_pending or SEATED)` — D3's guard extended). `player.gd` re-pinned (`d591327…` → `700af75…`).
    - **D-58, floating joystick** (the protected `input_manager.gd` changed and re-pinned deliberately, `23c5bb6…` → `277c638…`, for touch ownership only): a lone left-half finger in Joystick mode is a tap candidate until it drags past `TAP_MAX_MOVE` (24 px), then the joystick's — no tap, no pinch finger; `joystick_started/moved/ended`; a second finger first makes a pinch; mode switch, focus loss and a new press on its index end it; `_handle_tap` unchanged. `virtual_joystick.gd` and `VirtualJoystick.tscn` became a view (no touches; ring at the touch-down point, kept whole on screen; direction from the touch-down point within `knob_max_distance`; the only `set_move_vector` writer). `HUD.tscn`, `hud.gd`, `project.godot`, `Player.tscn` unchanged.
    - Checks: the rest-spot and Player seated contracts updated deliberately; the two-finger rule now also clears the joystick candidate; a new "floating joystick (D-58)" checker section; new `tools/sims/sim_floating_joystick.py` (**24 broken designs, all caught by behaviour**; 2 more shown to be equivalent and not counted); `sim_rest_spot` **43 broken designs, all by behaviour** (5 new: the occupied seat made unavailable again, USE offered while occupied, the D-56 guard missing, the D3 guard missing, every tap ignored while seated); `diag_stuck_states.py` section 4 rewritten for the D-58 ghost index. `tools/run_all.sh` 5/5, exit 0. File-level mutation suite (checker + six simulations on temporary copies): **61/61 caught**, 4 of them also crash `sim_rest_spot` (each also caught by the checker).
    - **Desktop runtime** (Godot 4.7.2 probe, ~7.5 fps): three taps on the occupied seat → each `interact(PondRestSpot)`, still seated, camera (12 m, (2, −2)) and quiet HUD unchanged; occupied seat available, verbs `[]`, `interact()` false; a tap on the upper body (1.1 m) stands and the camera returns exactly. **Measured split while seated:** taps on the player's axis at 0.1–0.8 m hit the seat's shape (no-op), at 0.9–1.3 m stand; ground 0.55 m toward the camera or to the left stands, 0.55 m behind or to the right and 0.7 m toward the camera select the seat (no-op), 0.7 m to the side is a ground tap (ignored). Floating joystick: canvas taps on the left half walk (including the old fixed zone's corner: 3 of 4 points walked, the 4th hit a rock 1.3 m from the mesh — the existing snap rule); a 15 px drag shows nothing; past 24 px the ring appears at the touch-down point (500, 760), thumb clamped to 50 px, `move_vector` (1, 0), the player moves exactly screen-right (0.0°); diagonal beyond the radius (0.707, −0.707), |mv| 1.000; (+30, −30) → (0.6, −0.6); release hides the ring, movement back to exactly 0 and the player stops, no tap; at the corner (6, 1074) the ring is moved to (80, 1000), fully on screen, and straight right / straight up give (0.8, 0) / (0, −0.8); while held, right-side taps register (5 of 5 points on the first try: walks and villager taps) and a two-finger pinch zooms 11 → 7.33; a second finger first → pinch, no joystick; Tap to Move mid-drag ends it (ring hidden, mv 0) and a left drag in Tap to Move starts nothing; focus loss ends it and the old finger no longer steers; a lost release is healed by the next press on index 0 (which taps); a mouse drag (emulated touch) drives it and a click taps; keyboard W gives (0, −1) and returns to 0; seated, a short left-half ground tap is ignored and a joystick drag stands. All 11 earlier E1 phases rerun (E1A–E1I, E1S/E1R): 0 script errors, exact camera restores at 7 / 9.3 / 11 / 13.7 / 15 m, interruptions and 5 cycles exact, save v8 with no seat key, relaunch standing (E1A's old "seat tap stands" step now stays seated — the D-56 change itself).
    - **Desktop regression** (the same 59 logs): vs the first-pass E1 tree **55 / 59 identical** (numbers aside), vs `0e31e10` **56 / 59**; script errors 0 / 0; non-finite 0 / 0; `ERR_CANT_OPEN` 59 / 59; `is_inside_tree` 6 / 6; `det == 0` 538 vs 539 (one fewer engine warning in T); steady node count 1370 (unchanged from the first pass). The differing logs (EN1, L, NPC, T) show only the documented probe-timing variation (taps held past the 450 ms limit at ~7.5 fps returning `none`, walk times, the villager's wander distance); in T the door tap registered this time.
    - **Probe limits, not game faults:** synthetic mouse-motion events need `global_position` for Godot's touch emulation (real OS events carry it); one E1K run's single right-side tap returned `none` and the five-point retry registered every tap.
    - **Known limitations:** the occupied-seat no-op follows the seat's 0.45 m shape, which wraps the seated player's lower body — a tap there is a no-op, not a stand; the joystick moves nothing until the drag passes 24 px; a pinch that begins with one finger on the left half before the 24 px point is a pinch (no joystick); with a lost release and a different next index the old joystick holds until a mode switch, focus loss or that index returns.
  - Pending: the Android/device gate (`[~]` → `[x]` only after it), now including D-58 (floating joystick touch feel, multitouch, the left-half split on real screens and cut-outs) and the D-56 seat tap on a phone.
- **Commit:** E1 `bcdf2ed` (with M14.1a and the save-system work); Rest Mode R1–R4 `96003fa` (on `prototype/organic-world`).

### WORLD ATMOSPHERE — LIVING MEADOW (Group W)
Polish of the existing playable area so it feels like a peaceful, living place — no expansion (Phase 16 still gates that), no new systems, timers or rewards. One small, visual milestone at a time.

| Milestone | Objective | Done when | Status |
|---|---|---|---|
| W1 | Living Pond Edge — a natural, irregular wet-earth shoreline hiding the pond's hard edge, a few existing-mesh stones, reeds and lily pads, minimal seeded ground cover; the seated Rest Mode view first, the camera-facing south kept low and open (D-63) | Desktop checks pass and the PC and Android visual reviews accept it | `[~]` implemented; desktop automated validation passed; PC and Android visual review pending |
| W2 | Wildlife settles in the rain — while it rains each creature rests a little longer between its short wanders and is a little less drawn to the garden, the way the night already makes it (`rain_activity` beside `night_activity`: butterfly 0.25, small bird 0.6, rabbit 0.7), relayed from the weather like the day's phase; the flee, the M09.4 startle, the Wildlife Journal and saves unchanged (D-69) | Desktop checks pass and an exported Android build on the phone accepts it (S3.12) | `[~]` implemented; desktop automated validation passed; Android acceptance and visual review pending |

- **W2 (D-69), developer-approved:** the activity formula `max(0.05, night factor × rain factor)` read only by the next rest and wander decision; WorldSimulation's second `weather_changed` listener relays `is_raining()` through `WildlifeController.set_raining()` (and once at configure, after the actors are wired). Files: `wildlife_actor.gd`, `wildlife_controller.gd`, `world_simulation.gd`, the three creature scenes; checker (the two-listener contract and a W2 section), `tools/sims/sim_wildlife_weather.py`, `gd_port.py`'s relay stub. *Reconstructed 2026-11-01 after the original commit was lost unpushed (D-69's text survived).* Commit: `a46b428` (reconstructed, on `recovery/organic-world-nov-2026`; the original `de0b1b1` is not restored). Device test: S3.12; `[~]` → `[x]` only on the developer's report.
- **W1 (D-63), developer-approved scope:** the shoreline, sparse dressing and minimal ground cover only. `water.gdshader`, gameplay, saves, interactions, wildlife, audio, camera, Rest Mode, navigation source geometry and world boundaries unchanged; no colliders, no navigation membership.
- **Implementation:** `scenes/world/PondEdge.tscn` (one instance in `Meadow.tscn` on the pond); `tools/art/generate_pond_edge.gd` (offline, fixed seeds) → `assets/organic/meshes/pond_shore.res`, `pond_stones.res`, `pond_ground_cover.res`; `shaders/pond_shore.gdshader` + `assets/organic/materials/pond_shore.tres`.
- **Contracts:** `check_project.py` — D-61's Meadow hash masks exactly the `PondEdge` addition; a new "living pond edge" section; `water.gdshader` and `PondWater.tscn` pinned. `sim_slice_layout.py` — `PondEdge` outside the existing-world digest (unchanged `89878544adee7640`), the scene digest re-recorded (`d2a642d51add3a9c`), the dressing's placement rules. `run_organic_checks.sh` — the pond meshes regenerated byte-identically and their shape measured (`mode=pond`).
- **Verification (desktop, Godot 4.7.2):** see the W1 report — checker, `run_all.sh`, organic art checks, navigation mesh identical (445 / 561, same hash), collection ×3, save fixtures, force-stop, the full Rest Mode probe, 20 static contract mutations, before/after screenshots and render measurements (software rendering, relative only).
- **Pending:** PC GPU and Android visual review (the shore's colour and edge on a real screen, the seated view at yaw −45°/0°/+45°, shimmer or z-fighting at the lip, frame rate); `[~]` → `[x]` only on the developer's report.
- **Commit:** `ca9b3b0` (on `prototype/organic-world`; not merged into `main`).

### TOOLING — DEVICE PLAYTEST PACK (T1)
**T1 — Device Playtest Pack** — implemented (documentation and tooling only; awaiting the developer's review; no
runtime component of its own).
- **Objective:** turn the runtime checks the plan still owes (the M01.6 checklist, every `[~]` milestone's runtime test,
  E1/Rest Mode, W1 and B0/B0.1 visual review) into short device sessions with recorded results, and correct this plan's
  status information (§11, §16).
- **Files:** `docs/PLAYTEST_PACK.md` (sessions S0–S7; a **Needs:** line per test — phone only, editor output, PC
  editor, remote debugger, save access or export environment — and a result line; the rule for `[~]` → `[x]`; the
  open decisions and unsupported procedures in the source criteria, each with who must resolve it; a machine-readable
  coverage index); `tools/playtest/check_pack.py` (run by
  `tools/run_all.sh` with `--self-test`): every milestone the plan marks `[~]`, the open M01.6 gate and the `[~]` stages
  B0/B0.1 are in the coverage index, every listed milestone exists here, every named test exists in the pack.
- **Not changed:** no scene, script, shader, asset, save, navigation, camera, wildlife or Rest Mode file; no milestone's
  status — the pack only gathers the existing criteria.
- **Done when:** the developer accepts the pack as runnable on the phone; `check_pack.py` and `run_all.sh` pass.

### TOOLING — ANDROID EXPORT READINESS (T2)
**T2 — Android export readiness** — configured and checked statically; a PCK dry run on desktop; no APK built (D-68).
*Reconstructed 2026-11-01 after the original commit was lost unpushed; D-68's text survived and is the source.*
- **Change:** the Android preset in `export_presets.cfg` excludes `scenes/dev/*` (the B0 organic art preview, which no
  game file refers to); every other preset setting unchanged, signing included.
- **Checks:** `tools/check_project.py` section "Android export preset (T2, D-68)" — one Android preset, arm64-v8a only,
  the package name, all resources except exactly `scenes/dev/*`, ETC2/ASTC import on, the main scene outside the
  exclusion, no game file referring to `scenes/dev/`, `tools/.gdignore` present (17 scratch-copy mutations, each caught).
- **Evidence (desktop, Godot 4.7.2):** `--export-pack "Android"` on an isolated copy — 512 entries, 1,458,668 bytes; no
  `scenes/dev/`, `tools/` or `docs/` entry; the main scene, `project.binary` and the game data present; against the
  unchanged preset only the two preview scenes and their two remaps are gone.
- **Not verified:** an APK export (Godot 4.7.x export templates, the Android SDK and a debug keystore on the
  developer's PC) and anything on a device; no milestone status changes.
- **Commit:** `88ae625` (reconstructed, on `recovery/organic-world-nov-2026`; not merged into `prototype/organic-world` or `main`); the original
  `766ca6f` was lost unpushed and is not restored.

### LATER PHASES (only after Phase 16)
- Full world and complete elemental regions
- Villages and full NPC populations
- Final Art / World Building: houses, NPCs, animals, vegetation, props, temples, elemental environments, Rishi characters, VFX, animation
- Audio
- Polish and optimization
- Android production and QA
- Backend
- Real-money redemption infrastructure: server-authoritative wallet, anti-fraud, accounts, KYC/compliance, legal review

---

## 14. Parked ideas (not scheduled)
- Seasons
- Fishing/observation (Water)
- Cooking/crafting depth (Fire)
- Wildlife photography journal
- More crops (frozen at 4, D-14)
- Camera rotation

## 15. Commit log for milestones
| Milestone | Commit |
|---|---|
| M00.1–M00.5 | `9da18a6` |
| M01.1 | `e678d45` |
| M01.2 | `d316ecc` |
| M01.3 (was M01.2a) | `b663d76` |
| M01.4 | `443503f` |
| M01.5 | `9ec60f1` |
| M02.1 | `1a6b2cd` |
| M02.2 | `3a26ee4` |
| M02.3 | `0f0dded` |
| M02.4 | `0dfbdbe` |
| M02.5 | `f0003dd` |
| M02.6 | `c067fe3` |
| M03.1 | `d000146` |
| M03.2 | `6991da1` |
| M03.3 | `5cd8692` |
| M03.4 | `32c98b8` |
| M03.5 | `44e3bb5` |
| M03.6 | `b76e49c` |
| M04.0 | `c8bca2a` |
| M04.1 | `3532b14` |
| M04.2 | `b14b77a` |
| M04.3 | `a4939ed` |
| M04.4 | `3e03f0f` |
| M04.5 | `cd06772` |
| M05.1 | `da04f52` |
| M05.2 | `b1891cf` |
| M05.3 | `91c6fd3` |
| M05.4 | `ff5cabd` |
| M05.5 | `c57411a` |
| M05.6 | `59194be` |
| M06.2 | `cd8a767` |
| M06.3 | `0a8ef72` |
| M06.4 | `81e26f6` |
| M06.5 | `f33c23f` |
| M06.1 (close-out) + M07.1 (proposed) | `2138eb7` |
| M07.1 (approved `[x]`) | `7ca7388` |
| M07.2 | `57183c5` |
| M07.3 | `6fd6b40` |
| M07.4 | `9e336a1` |
| M07.4a | `914c9ae` |
| M07.4b | `d888e10` |
| M08.1 | `45fc887` |
| M08.2 | `4eb9bf1` |
| M08.2a | `5e37d28` |
| M08.3 | `1d61129` |
| M08.4 | `828eac8` |
| M08.5 | `8f77507` |
| M08.6 | `5416083` |
| M08.7 | `a39e0d7` |
| M09.1 | `5730ba7` |
| M09.2 | `adb284c` |
| M09.3 | `09c2a1c` |
| M09.4 | `aad31bf` |
| M10 | `e5483d0` |
| M11.0 | `c66f895` |
| M11.1 | `0e31e10` |
| E1, M14.1a, M15.2–M15.4 | `bcdf2ed`; the v9 fixture `3f2cfaf` |
| B0 | `c0d1670` |
| B0.1 (with the live ground and paths) | `72abe46`, `7e4cd73` |
| A0 blueprint | `cd43646` |
| Rest Mode R1–R4 | `96003fa` |
| W1 | `ca9b3b0` |
| T1 | `086175a` |
| D-67 (reconstructed; on `recovery/organic-world-nov-2026`) | `5d065b1` — the original `45ba202` was lost unpushed and is not restored |
| T2 (reconstructed; on `recovery/organic-world-nov-2026`) | `88ae625` — the original `766ca6f` was lost unpushed and is not restored |
| W2 (reconstructed; on `recovery/organic-world-nov-2026`) | `a46b428` — the original `de0b1b1` was lost unpushed and is not restored |
| M13.1 (reconstructed; on `recovery/organic-world-nov-2026`) | `277f2dd` — the original `d1bc986` was lost unpushed and is not restored |
| Documentation reconciliation (reconstructed; on `recovery/organic-world-nov-2026`) | `b335be8` — the original `d59093b` was lost unpushed and is not restored |
| M14.1 (on `recovery/organic-world-nov-2026`) | `3d6bdc9` — its first commit; the first implementation was lost uncommitted |
| P0.3 — pre-playtest fix for M01.6 (on `recovery/organic-world-nov-2026`) | `2b9f92b` |

## 16. Current position
- **Where things stand (reconciled 2026-10-27; recovered 2026-11-01 on `recovery/organic-world-nov-2026` from `5e5fd81`; committed and pushed 2026-11-03):**
  - **Implemented and committed.** On `main` (up to `3f2cfaf`): Phases 00–10 in code, M11.0 and M11.1 (Earth —
    Nurture), E1, M14.1a (Wildlife Journal) and M15.2–M15.4 (state registry, old-save fixtures, save reliability). On
    `prototype/organic-world` only (not merged into `main`): Rest Mode R1–R4 (`96003fa`, D-62), the organic art B0
    (`c0d1670`) and B0.1 (`72abe46`, `7e4cd73`), W1 (`ca9b3b0`), T1 (`086175a`) and the A0 blueprint and design lock with
    D-64–D-66 (documentation only).
  - **Reconstructed, committed and pushed (2026-11-03) — on `recovery/organic-world-nov-2026` only** (not merged into
    `prototype/organic-world` or `main`). The local commits made after `5e5fd81` — `45ba202` (D-67), `766ca6f` (T2,
    D-68), `de0b1b1` (W2, D-69), `d1bc986` (M13.1, D-70) and `d59093b` (the documentation reconciliation) — were lost
    unpushed with their working container. They were reconstructed from the surviving session record (2026-11-01) and
    committed as new commits, in the same order: `5d065b1` (D-67, a reconstructed prerequisite record; its original date
    unrecoverable), `88ae625` (T2 Android export readiness), `a46b428` (W2 wildlife in the rain), `277f2dd` (M13.1 one
    progression path) and `b335be8` (the documentation reconciliation); the original commit objects are not restored.
    M14.1 player memories (derived only, D-71, with the final review corrections), whose first implementation was lost
    uncommitted, followed as `3d6bdc9`.
  - **Automated validation passed; device acceptance pending.** Every `[~]` milestone — the Device Playtest Pack lists
    65 milestones (with the M01.6 gate and B0/B0.1) that owe a device test, among them W2 (S3.12), M13.1 (S3.2,
    S3.5, S4.1, S4.2) and M14.1 (S3.13, S4.1, S4.2) — plus the PC and Android visual reviews of B0, B0.1 and W1 and Rest Mode's licensed ambience and
    listening validation. *Update 2026-12-02:* the first exported build (`4c81035`) has been tested on an Android phone. The results are recorded under M01.6 and Phase 16; no `[~]` milestone has moved.
  - **Blocked.** M01.6 on its remaining device results (§7). Stage A (A1–A4): the Phase 16 gate is satisfied (2026-12-02), and each step now waits on its own approval; A3 and the Great Tree also on the OD-9 cultural review (D-67, a reconstructed prerequisite;
    outstanding) and their own approval; M13.2 on O-04; M11.2–M11.5 on O-09; Phase 12 on R-01…R-07; M14.2 on Phases
    11–12; M15.1's remaining parts on O-04, O-09 and R-01…R-07.
  - **Not yet designed or implemented.** World changes, elemental progression
    beyond Earth and Rishi progression (deferred until designed, ARCHITECTURE §11); the open village decisions OD-3 to
    OD-11 (OD-9's review is a recorded prerequisite for A3, D-67, not a decision).
- **Next gate:** **M01.6 — Android movement playtest** and the device checks owed by every `[~]` milestone, run as the
  short sessions of `docs/PLAYTEST_PACK.md` (S0–S7; several sittings), on an **exported** Godot 4.7.x Android build for
  final acceptance (§7; editor-on-phone runs are preliminary only). The developer's results decide each `[~]` → `[x]`
  and the default movement mode (O-06). The project has never been exported: the first export needs a PC with Godot
  4.7.x, its export templates and the Android SDK.
- **Also pending:** W1 and B0/B0.1 PC and Android visual review; Rest Mode's licensed ambience, listening validation and
  Android acceptance; W2's Android acceptance (S3.12); M13.1's device regression (S3.2, S3.5, S4.1, S4.2); M14.1's device acceptance (S3.13, S4.1,
  S4.2); the P0.3 discovery fix's device check (M01.6: S0.4, S1.1, S1.4).
- **Phase 16 satisfied (2026-12-02):** Stage A may proceed one separately approved step at a time (A1 first). The Great Tree (D-53) and the
  waterfall stay future work.
- **Recorded progress before T1 (kept as written):**
  - **Current phase:** 04 — Inventory. M04.0 (save versioning, P-01 → D-17) M04.1 (item definitions + item store), M04.2 (seeds and basket held as items; save v2) M04.3 (Inventory autoload, collectibles from discoveries; save v3) M04.4 (seed picker and basket as filtered views) and M04.5 (Inventory screen) implemented (`[~]`, runtime test pending); Phase 04 is complete in code. Phase 05: M05.1 (Wallet + ledger, save v4) M05.2 (repeat-reward protection, save v5) M05.3 (reward rules as data, once-ever discoveries) M05.4 (economy configuration) M05.5 (points and coins independent, D-24) and M05.6 (economy simulation, model only) implemented (`[~]`); Phase 05 is complete in code. Phase 06: M06.2 (selling produce for coins, O-01 → D-25; `Market` autoload) implemented (`[~]`; desktop runtime verified on Godot 4.7.2, Android pending); M06.3 (UI surfaces and HUD, D-26) implemented and verified statically (`[~]`, runtime layout check pending); M06.4 (farm milestones through one reward path, D-27) implemented and verified statically (`[~]`, runtime regression pending); M06.5 (farming frozen: ARCHITECTURE §8 boundary + checker contracts, no code change) completed `[x]`. Phase 06 is complete in code: M06.1 closed out `[~]` (achieved by M04.2–M04.3; device farm loop pending). Phase 07: M07.1 (vertical slice layout plan) approved by the developer `[x]`; M07.2 (the approved layout's placeholders placed in the Meadow) and M07.3 (slice navigation and bounds: camera arm, house carve, world rim, pond edge — O-07 → D-28, D-29) implemented and verified at runtime on desktop (`[~]`, Android pending); M07.4 (landscape orientation, D-30) implemented and verified on desktop (`[~]`, Android pending); M07.4a (landscape pass: Collection, Journal, Daily on the shared theme) implemented and verified on desktop (`[~]`, Android pending); M07.4b (SeedPicker landscape pass — no screen left on the old theme) implemented and verified on desktop (`[~]`, Android pending). Phase 08: M08.1 (area transition architecture and the house door — GameArea, AreaRouter, areas as data, AreaDoor ENTER/EXIT, the Meadow parked indoors, the fade; O-11 → D-31, O-12 → D-32, D-33–D-35) implemented and verified on desktop (`[~]`, Android pending); M08.2 (the furnished home interior — non-interactive placeholder furniture, HomeSlot markers, warm light; the low wall's collider fixed so taps reach the south of the room) implemented and verified on desktop (`[~]`, Android pending); M08.2a (the route stall near (-6, 1.4) and the mound stalls fixed in the navigation settings; O-15 recorded) implemented and verified on desktop (`[~]`, Android pending); M08.3 (the NPC framework — one placeholder villager at the NPC spot, a small wander, solid, TALK = 10 and one greeting in the speech panel; D-36) implemented and verified on desktop (`[~]`, Android pending); M08.4 (minimal data dialogue — a three-line conversation from `data/dialogues/` in the extended speech panel, Next/Goodbye, `conversation_ended` as the relationships hook; D-37) implemented and verified on desktop (`[~]`, Android pending); M08.5 (relationships — friendship per NPC id in the `Relationships` autoload, +1 for a completed conversation once a day, nothing shown; save v6; D-38) implemented and verified on desktop (`[~]`, Android pending); M08.6 (requests — one data-driven request, the villager's 2 River Stones; offer, pending, hand-over with "Give", 20 points once; save v7; D-39) implemented and verified on desktop (`[~]`, Android pending); M08.7 (services — the villager buys 3 River Stones for 6 coins after the request, repeatable, "Sell", `Market.trade()`; save v7; D-40) implemented and verified on desktop (`[~]`, Android pending). Phase 03: M03.1–M03.6 implemented (`[~]`; complete in code; player-facing transitions arrived with M08.1). Phase 02: M02.1–M02.6 implemented (`[~]`; M02.6 is an architecture proof). Phase 01: M01.1–M01.5 implemented (`[~]`; all await the M01.6 playtest). Phase 00's M00.5 still awaits the Godot 4.7.2 open check.
  - **Next milestone:** **M01.6 — Android movement playtest** (PLAYTEST REQUIRED; include M02.1's, M02.3's, M02.4's, M03.1's, M03.2/M03.3's, M03.4's, M03.5's, M03.6's, M04.0–M04.5's, M05.1–M05.5's, M06.2's, M06.3's, M06.4's, M07.2's, M07.3's, M07.4's, M07.4a's, M07.4b's, M08.1's, M08.2's, M08.2a's, M08.3's, M08.4's, M08.5's, M08.6's, M08.7's, M09.1's, M09.2's, M09.3's, M09.4's, M10.3's runtime tests). Next: the Android pass for M07.2/M07.3/M07.4 (landscape); every screen is now on the shared landscape UI; the next step waits for the developer's instruction (the Android pass for M07.2–M07.4b when a device is available). M08.1–M08.7 (and M08.2a) are done in code and on desktop — Phase 08's milestone list is complete in code. Phase 09 (decisions approved): M09.1 (NPC routines — the villager between the pond path and its NpcSpot by time of day; D-41) implemented and verified on desktop (`[~]`, Android pending); M09.2 (saved world time — `WorldClock`, the one clock: day number + fraction, save v8; D-42) implemented and verified on desktop (`[~]`, Android pending); M09.3 (simple weather — Clear and Rain derived from the world time, `WeatherController`, not saved; D-43) implemented and verified on desktop (`[~]`, Android pending); M09.4 (rain beginning startles the five birds through the event layer; D-44) implemented and verified on desktop (`[~]`, Android pending) — Phase 09 complete in code. Phase 10 (Exploration, D-45): M10.1–M10.3 (the Hidden Hollow — a fifth secret found by a clue trail from the Secluded Pond Nook, added as data and scene content only; the once-ever secret reward, no coins or items, save v8) implemented and verified on desktop (`[~]`, Android pending: "Find it on device"). Phase 11 (Five Elements): M11.0 (element definitions and an optional `element_id` on places, items and discoveries — data and schema only, the conservative Earth mapping; D-46) completed and checked (`[x]`, no runtime component); M11.1 (Earth — Nurture; O-09 resolved for Earth by D-47) implemented and verified on desktop (`[~]`, Android pending); M11.2–M11.5 blocked on O-09; B7 base checkpoint committed (`0e31e10`); **next: the developer's review of E1** (with its follow-up: the D-56 occupied-seat fix, Option A, and the floating joystick D-58; desktop-verified, Android pending). **M15.3 — old-save compatibility fixtures** (tooling; v0–v8 real saves from the commits that introduced each format, loaded by today's build in real Godot and in the model) completed and checked, awaiting review; Android testing postponed by the developer, not cancelled. Group E (peaceful places): decisions D-48–D-57 documented and approved (D-53 Great Tree and D-54 wellness remain directions); **E1 — Pond Edge Rest Spot Prototype** (west-side compliant pond location, no layout exception; D-48–D-52, D-55–D-57, D1–D3) implemented and verified on desktop (`[~]`, Android pending; the occupied-seat tap recorded for review).
  - **First runtime gate:** M01.6 — Android movement playtest.
