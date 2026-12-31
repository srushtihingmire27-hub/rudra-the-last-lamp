# RUDRA — Game Architecture

This document describes how the finished game is put together: which script owns what, how a
button press turns into story progress, and where to change things. It matches the code as
shipped. For the story itself see [`STORY_ANALYSIS.md`](STORY_ANALYSIS.md); for a gentle tour
start with [`BEGINNER_GUIDE.md`](BEGINNER_GUIDE.md).

## 1. Design rules

1. **Story lives in data.** All clues, dialogue, deductions, deaths, endings and event effects
   are plain dictionaries in `data/content_data.gd` and `data/dialogue_data.gd`. Scripts hold
   rules, not story text.
2. **One source of truth for progress.** The `GameState` autoload owns clues, flags, solved
   deductions, chapter, threat and the endings profile. UI and worlds read it; only `Game` (and
   the deduction puzzle in the notebook) writes to it.
3. **One director.** The `Game` autoload orchestrates everything that spans systems: title,
   chapter transitions, dialogue calls, memories, confrontations, deaths and endings.
4. **Worlds report, `Game` decides.** Interactables emit `used`; `ResortWorld` maps them to
   `Game.*` handlers (or small local handlers for anchors). NPCs, doors, lights and hazards
   never advance chapters themselves.
5. **Await-based flow.** UI screens and dialogues are coroutines that return a value:
   `await ui.present_choices(...)` gives the picked id; `await ui.show_ending(...)` gives the
   button pressed; `await ui.show_title(...)` gives `"new"`, `"continue"` or `"quit"`.
   `Game` reads like a script of the game.
6. **Guard every await.** Flow is serialised with state flags (`_transitioning`, `_dead`,
   `_ending_active`, `_confronting`, …), a flow-block counter in the UI, and a confrontation
   token (`_confront_token`) so a cancelled or restarted confrontation can never continue.
7. **Fairness by construction.** Deaths are explicit `Game.trigger_death(id)` calls with a
   naming clue in the data; endings are priority-ordered requirement lists; the only logic
   puzzle (deductions) rejects wrong answers without penalty.

---

## 2. Runtime shape

### 2.1 Scene tree at runtime

`scenes/main/main.tscn` is a single `Node` named `Main` with `scripts/main/game_root.gd`. Its
whole job is:

```gdscript
func _ready() -> void:
    Game.boot(self)
```

`Game.boot(root)` adds a `UIManager` (`CanvasLayer`, layer 10) under `Main` and enters the title
loop. From then on the tree looks like this (everything except `Main` is created in code):

```text
Main (Node, game_root.gd)
├── UI (CanvasLayer, layer 10, ui_manager.gd)
│     HUD · dialogue · choices · notebook · pause · chapter card · death · ending · title · fade
└── NilayaSands (Node3D, ResortWorld)          ← only while in the resort
    ├── WorldEnvironment, Moon, walls, floors, doors, props, lights, sound-free world geometry
    ├── Player (CharacterBody3D)               ← spawned per chapter, owns its Camera3D
    └── Interactables (Area3D, layer 2)
   …or, while remembering:
    Memory_<id> (Node3D, MemoryWorld)          ← replaces the resort entirely
    └── Player
```

Only one 3D world exists at a time. Entering a memory removes and frees the resort (after
storing the player's position and yaw); finishing the memory builds a fresh resort and puts the
player back where they stood. Title, endings and deaths tear the world down and rebuild it on
resume.

### 2.2 Autoloads (`project.godot`, in order)

| Autoload | Script | Role |
| --- | --- | --- |
| `EventBus` | `scripts/story/event_bus.gd` | Logic-free signal hub: `clue_added`, `state_changed`, `threat_changed`, `chapter_changed`, `world_rebuilt`, `story_event_requested`, `death_requested`, `ending_requested`, plus UI-oriented signals. |
| `ContentDB` | `scripts/story/content_db.gd` | Read-only lookup over the data files and `STORY_EVENTS` / `CHAPTERS`. Preloads `data/content_data.gd` and `data/dialogue_data.gd`. |
| `GameState` | `scripts/story/game_state.gd` | Current playthrough: `chapter`, `clues`, `flags`, `deductions`, `threat`, `started`, and the cross-run `endings_seen`. Serialises with `to_dict()` / `from_dict()`. |
| `SaveSystem` | `scripts/story/save_system.gd` | JSON files in `user://`: one checkpoint slot (`rudra_save.json`) and the ending profile (`rudra_profile.json`). Loads the profile at startup. |
| `AudioDirector` | `scripts/audio/audio_director.gd` | Music, ambience cross-fades, one-shot SFX pool, footsteps and a heartbeat loop driven by a 0–1 level. |
| `Game` | `scripts/story/game.gd` | The director (see §4). |

`ContentDB`, `GameState` and `SaveSystem` never reference `Game`. `Game` connects to `EventBus`
once in `_connect_bus()`.

---

## 3. State and persistence

### 3.1 `GameState`

- `start_new()` resets chapter/clues/flags/deductions/threat and sets `started = true`. It does
  **not** clear `endings_seen`; that list is the player's profile across playthroughs.
- `add_clue(id)` ignores duplicates and unknown ids (with a warning), appends and emits
  `EventBus.clue_added`, then `state_changed`. `solve_deduction(id)` and `add_flag(name)` work
  the same way. `set_threat`/`add_threat` clamp to 0–100.
- `to_dict()` snapshots everything. `from_dict(data)` rebuilds it defensively (unknown clue or
  deduction ids are dropped; **`endings_seen` is merged** into the existing profile, never
  overwritten, so restoring a snapshot can't remove an ending you already saw).
- `total_clues()` is `ContentDB.all_clues().size()`.

### 3.2 `SaveSystem`

| File | Written by | Contents |
| --- | --- | --- |
| `user://rudra_save.json` | `save_checkpoint()` — called at every chapter start, after talks/inspections/memories, on confession, on "ready", and when entering the confrontation; also the pause menu's *Save Game* button | `{ "version": 1, "state": GameState.to_dict(), "saved_at": "YYYY-MM-DDTHH:MM:SS" }` |
| `user://rudra_profile.json` | `record_ending(id)` — called by `_conclude_ending` | `{ "endings_seen": [ ... ] }` |

- `has_checkpoint()` is true when the save file parses and has a `state`.
- `clear_checkpoint()` deletes the save file. It is called when a new game starts and when an
  ending opens (so `CONTINUE` disappears after an ending; only a new playthrough re-creates it).
- Retry after a normal death does **not** read the file: `trigger_death` calls
  `_resume_from_checkpoint(SaveSystem.load_checkpoint())`, which restores the chapter start
  state saved when the chapter began (or the last autosave written inside it).
- On macOS the files live in `~/Library/Application Support/Godot/app_userdata/RUDRA — The Last Lamp/`.

---

## 4. The director: `Game` (`scripts/story/game.gd`)

### 4.1 Runtime flags

| Flag | Meaning |
| --- | --- |
| `_in_title` | Title loop is showing; no world, no HUD. |
| `_in_memory` | A `MemoryWorld` is mounted; `memory` is valid. |
| `_confronting` | The chapter-6 confrontation is active. |
| `_transitioning` | A fade/card/call/memory load is in progress; blocks interactions and progress checks. |
| `_dead` / `_ending_active` | The death or ending screen is open. |
| `_flow_held` | Mirrors the UI flow block so `_block_flow(true/false)` is idempotent. `ui._flow_block` counts blockers; Tab/Esc and the player ignore input while it is > 0. |
| `_input_lock_until_ms` | Short cooldown after closing the notebook. |
| `_confront_token` | Incremented whenever a confrontation starts or is abandoned. `_run_boss` re-checks its local `token` after every await, so stale coroutines exit. |
| `_pre_finale_state` | Snapshot of `GameState.to_dict()` taken in `run_confrontation` before the finale. Retry after a bad ending or a death restores it. |
| `_memory_id`, `_memory_return` | Which memory is running and the player's resort position/yaw to restore. |

Helpers: `in_play()` = a world exists and we are not in title/dead/ending; `is_modal()` = UI
wants the mouse (any overlay, dialogue, choice, card or flow block); `lock_input(sec)`.

### 4.2 Boot and title loop

```text
Game.boot(root)
  → create UI (once) → _connect_bus() → show_title_loop()
show_title_loop():
  reset flags, token++, release flow, _teardown_world(), hide HUD, title music
  loop:
    action = await ui.show_title(has_checkpoint, endings_seen.size(), 5)
    "quit"     → get_tree().quit()
    "continue" → load checkpoint → _resume_from_checkpoint(data)  (or start_new_game if empty)
    else       → start_new_game()
```

`show_title` never resolves until a button is pressed; the title screen shows the endings count
and (when available) `CONTINUE — from checkpoint`. `request_title()` saves a checkpoint first if
called during normal play.

### 4.3 Starting, resuming, leaving

- **`start_new_game()`** — fade out, tear down world, `GameState.start_new()`, clear checkpoint
  and finale snapshot, mount a fresh `ResortWorld`, spawn at chapter 1, refresh, set audio and
  objective, show HUD, write the chapter-1 checkpoint, show the chapter card, fade in, release
  flow, then play `intro_crawl`.
- **`_resume_from_checkpoint(data)`** — same shape, restoring `GameState.from_dict(state)`.
  Chapter is clamped to 1–6. If it is 6, the confrontation is restarted immediately with the
  short opening (`run_confrontation(true)`). Otherwise the player spawns at that chapter's spawn
  point, the objective is set, and a "Checkpoint loaded — …" toast appears followed by
  `_check_progress()` (so a save that already satisfies the next gate advances immediately).
- **`_teardown_world()`** removes and frees `memory` and `resort` (removed from the tree first so
  a coroutine that still holds the node can't touch the tree). `_mount_resort()` creates a new
  `ResortWorld` under `root`. `_spawn_at_chapter(n)` creates the player at
  `ResortWorld.SPAWN_POINTS[n]` and turns the flashlight on.

### 4.4 Dialogue and story events

- `play_dialogue_id(id, with_call := true)` — if the dialogue has a `caller`, shows the incoming
  call banner and a ring before the lines. `play_lines(lines)` plays raw `[speaker, text]` pairs
  through `ui.play_dialogue`. `ui.show_chapter_card` precedes the chapter calls.
- A **story event** is `{ "clues": [...], "flags": {name: true}, "threat": int (optional) }`
  in `ContentDB.STORY_EVENTS`. `_apply_story_event_internal(id)` adds its clues, flags and
  threat. Adding a clue emits `clue_added`, which makes `Game._on_clue_added` show the clue card
  and play the chime (and `state_changed` makes the resort refresh its marker/visibility rules).
- `inspect_event(event_id, first_dialogue, again_dialogue := "")` is the generic "look at a
  thing": if the event's clues/flags are all already owned it replays `again_dialogue` (or the
  first); otherwise it plays `first_dialogue`, applies the event, writes a checkpoint and calls
  `check_progress()`. The Red File items (the folder and the five cards) all go through it.
  After applying an event, `inspect_event` asks `_red_cards_complete_now(ev)`: true when this
  event granted a `ContentDB.RED_CARD_IDS` clue, all five card clues are now owned and
  `red_cards_complete` is not yet set. When true it sets `red_cards_complete`, saves, plays
  `AudioDirector.sfx("apparition", -8.0)` and `await play_dialogue_id("red_cards_all")` (the
  lamps dip and Amrutha whispers), then calls `check_progress()` as usual. It never changes
  chapter, state or position beyond that flag and clue.

### 4.5 People and things

| Interactable id | `ResortWorld` calls | Notes |
| --- | --- | --- |
| `talk_ashwin` | `Game.talk_ashwin()` | First time: `ashwin_intro` + event `talk_ashwin` + checkpoint. Later: `ashwin_hub` (ch ≤ 2) or `ashwin_hub_after`. |
| `talk_kishore`, `talk_praveen` | `Game.talk_kishore()` / `talk_praveen()` | First time plays the intro, applies the event and saves; later lines are short. |
| `talk_kiran` | `Game.talk_kiran()` | Only in chapter 5 (see §4.9). |
| `lamp_spot`, `photo_spot`, `inspect_camera` | handled in `ResortWorld._on_inter_used` | Anchors for Memories I–III; otherwise short "locked/cold" dialogues. |
| `skimmer_pole` | `Game.skimmer_pole()` | Splash + `inspect_kishore_phone` dialogue; first use applies the event and saves. |
| `inspect_*` (register, notes, evp, hairpin, bathroom note, voice note, legal notice, pool notice, nandu letter, kiran note) | `Game.inspect_event(...)` | Each maps to an event in `STORY_EVENTS` and a dialogue id. |
| `inspect_red_file`, `inspect_red_card_keep/report/trust/never_pay/stop_spread` | `Game.inspect_event(...)` | The Red File folder (staff table, gated by `_in_staff_chapter`) and five cards. Each is one clue + one flag (`found_red_file`, `found_red_card_*`). The fifth card read triggers the `red_cards_all` whisper beat (§4.4). The card and folder meshes are built by `ResortWorld._build_red_file()` and hidden by `refresh_state()` once their clue is owned. |
| `pull_cloth` | `Game.trigger_death("death_mirror")` | Fatal. |
| `shore_bench` | `ResortWorld._use_bench()` | Starts optional Memory IV in chapters 4–5; otherwise a short line. |
| Pool cover trigger (`Area3D`) | `ResortWorld._on_pool_entered` → `Game.trigger_death("death_pool")` | Fatal when the `Player` body enters. |

### 4.6 Chapter progression

`check_progress()` → `_check_progress()` runs after every talk/inspection/memory/ready and on
resume. It returns immediately unless we are idle in the resort. The gates:

| State | Condition | Next |
| --- | --- | --- |
| Chapter 1 | `talked_ashwin` ∧ clue `guest_register` | `_advance_to(2)` |
| Chapter 2 | clues `kishore_testimony`, `praveen_testimony`, `evp_recording`, `camera_photo`, `silver_hairpin`, `bathroom_note` | `_advance_to(3)` |
| Chapter 3 | flag `memory_betrayal` | `_advance_to(4)` |
| Chapter 4 | clues `kiran_voice_note` ∧ `kiran_legal_notice` | `_advance_to(5)` |
| Chapter 5 | `kiran_confessed` ∧ `ready_for_finale` | `_start_chapter6()` |
| Chapter 6 | — (the confrontation resolves itself) | — |

`_advance_to(n)`:

```text
guard flags → _transitioning = true; _block_flow(true)
fade out → GameState.chapter = n (+ EventBus.chapter_changed)
_spawn_at_chapter(n)   (chapter 5 also sets kiran_arrived, which reveals Kiran in the dining room)
resort.refresh_state() → _apply_resort_audio() → _set_objective(_objective_for_chapter(n))
SaveSystem.save_checkpoint() → chapter card → fade in
call = _chapter_call(n)  ("call_ch2".."call_ch5"); await play_dialogue_id(call)
_transitioning = false; _block_flow(false)
```

The transition lock and flow block are deliberately held until the incoming phone call has
finished, so nothing can start while the phone is still ringing.

`_start_chapter6()` is the same recipe with chapter 6, the objective "Face what is waiting…",
`call_ch6`, and then `run_confrontation(false)` — the full first-time opening. (Only retries use
the short opening.)

### 4.7 Memories

`start_memory(memory_id)` (requires idle resort state and a not-yet-remembered memory):

1. Remember `_memory_return = {pos, yaw}` from the player; set `_in_memory`, `_transitioning`,
   flow block; play the `memory_glitch` SFX; fade out.
2. Remove and free the resort; create `MemoryWorld` with `memory.memory_id = id`; add to root.
3. Set the objective panel to the memory's time/title/objective; memory music and ambience;
   fade in. For the optional letter memory only, play `mem_letter_1` on entry.
4. Release flow. Inside, `MemoryWorld` plays its dialogues via `Game.play_lines`, updates the
   objective with `Game.set_memory_objective(text)`, and finally calls `Game.finish_memory(id)`.

`finish_memory(id)` fades out, frees the memory world, applies `_memory_event_id(id)` (e.g.
`memory_betrayal_done`; the letter memory uses `memory_letter_done`), rebuilds the resort,
respawns the player at the stored position/yaw, makes the player camera current (the new camera
must be told explicitly after a memory, since a removed camera can leave the viewport without
one), restores audio/objective/HUD, fades in, saves a checkpoint, shows "Memory remembered — …"
and calls `_check_progress()`.

### 4.8 Deaths

```text
Game.trigger_death(id):  guard → _dead = true; _transitioning = true; death sounds
action = await ui.show_death(death_data)         # title, cause, hint, related clue, buttons
if action == "retry_death":
    if _confronting:   restore _pre_finale_state, token++, run_confrontation(true)
    else:              reload the checkpoint file → _resume_from_checkpoint(data)
                   (or start_new_game() if there is no checkpoint)
else ("title"):        flags reset, token++, show_title_loop()
```

`show_death` shows the clue named by `hint_clue` under "Related clue". The death's own data
(`title`, `cause`, `hint`, `hint_clue`, `chapter`, `spawn`) lives in `ContentData.DEATHS`.

### 4.9 Kiran (chapter 5)

`talk_kiran()` requires chapter 5 and idle resort state. If `kiran_spoken` is not set, it plays
`kiran_intro` first.

- **Before the confession** it loops `await ui.present_choices(...)` with: `where`, `why`
  (repeatable dialogue), `voice` and `legal` (enabled once you own `kiran_voice_note` /
  `kiran_legal_notice`, one presentation each), `confront` (enabled only with deduction
  `ded_recording`) and `leave`. Choosing `confront` plays `kiran_evidence_deduction` and
  `kiran_after_confession`, applies event `grant_kiran_confession` (adds clue `kiran_confession`
  and flag `kiran_confessed`), updates the objective, saves a checkpoint, shows a toast, and
  exits the loop.
- **After the confession** `_kiran_post_confession()` offers `ready` and `wait`. `wait` simply
  returns to play. `ready` sets `ready_for_finale`, saves a checkpoint and calls
  `check_progress()`, which sees `kiran_confessed` + `ready_for_finale` and starts chapter 6.

Because `kiran_spoken` is already set, the first talk after that goes straight to the
post-confession menu and never repeats the intro.

### 4.10 Final confrontation

```text
run_confrontation(retry := false)
  guards; token++; _confronting = true; _transitioning = true; flow block
  chapter = 6 if needed; _pre_finale_state = GameState.to_dict()   ← the retry snapshot
  fade out → spawn at chapter 6 → resort.set_confrontation(true) (ghost visible, blackout)
  refresh, confront audio, objective, SaveSystem.save_checkpoint()
  fade in → _transitioning = false; flow block off
  await _run_boss(token, retry)
```

`_run_boss(token, retry)` is a linear script with loops for re-asking (see the flow diagram in
[`STORY_ANALYSIS.md`](STORY_ANALYSIS.md#8-final-confrontation)):

- Opening: `finale_retry` when `retry`, otherwise `finale_intro` then `finale_beat1`.
- **Beat 1**: `kiran` is accepted only when `ded_recording` is solved *and* `kiran_confessed` is
  set (`named_kiran`); otherwise `finale_b1_kiran_unproven` and ask again. `nandu`, `college` or
  `amrutha` set `bad_wrong_person`, play `finale_b1_wrong` and conclude
  `ending_bad_wrong_person`.
- **Beat 2**: `lamp` (enabled by clue `lamp_lesson` or flag `lamp_lesson`) sets
  `calmed_amrutha` + `remembered_dream` and plays `finale_b2_lamp`; `truth` plays
  `finale_b2_truth` and re-asks; `force` either plays `finale_b2_force` and re-asks (lesson
  known) or calls `trigger_death("death_final_force")` and returns; `take` sets
  `bad_cannot_stop`, plays `finale_b3_take_her`, concludes `ending_bad_cannot_stop`; `surrender`
  sets `bad_victim`, plays `finale_b3_surrender`, concludes `ending_bad_victim`.
- **Beat 3**: options `letter` (enabled by clue `nandu_unsent_letter` → sets `chose_letter`,
  `finale_b3_letter`), `father` (enabled by clue `father_last_letter` → `finale_b3_father`) and
  `name` (always → `finale_b3_plain`). If `calmed_amrutha` is not set, `bad_cannot_stop` is
  added. Then `_conclude_ending(compute_ending(), token)`.

After *every* await in `_run_boss` the token is compared with `_confront_token`; a mismatch
returns immediately. This is what makes retries safe: the old coroutine is still suspended on
some `await` when the player presses retry, and it wakes up to find it is no longer the current
confrontation.

### 4.11 Endings

- `requirements_met(reqs)` evaluates tokens: `flag:x`, `clue:x`, `deduction:x`, `memory:x`
  (same as flag), `lesson:x` (`x_lesson` clue or `lesson_x` flag), plus the group tokens
  `optional_all` and `secret_all`. Unknown tokens warn and fail closed.
- `compute_ending()` walks every ending in `ContentData.ENDINGS`, skips those with empty
  `requires`, keeps the highest `priority` whose requirements are all met, and falls back to
  `ending_bad_cannot_stop`.
- `_conclude_ending(ending_id, token)` checks the token, sets `_ending_active` and
  `_transitioning`, records the ending in the profile, **clears the checkpoint**, switches
  audio (sad: music off + drone; good: dawn music + ocean), and awaits
  `ui.show_ending(ending, stats_text, is_bad, seen_count, total)`. The stats line comes from
  `_ending_stats_text()`: clues found / total, optional clues found / total, deductions solved /
  total, memories remembered / total. Then:

| Button | Action returned | `Game` does |
| --- | --- | --- |
| *Return to the Dining Room (try again)* — bad endings only | `retry_confrontation` | `_restart_confrontation()`: token++, restore `_pre_finale_state`, `run_confrontation(true)` |
| *Play Again* — good endings only | `again` | `start_new_game()` (fresh state, endings stay in the profile) |
| *Return to Title* | `title` (default) | `show_title_loop()` |

`trigger_ending(id)` is the public/EventBus entry point for debugging or scripted use.

---

## 5. Worlds

### 5.1 `ResortWorld` (`scripts/world/resort.gd`)

Builds all of Nilaya Sands in `_ready()` from Godot primitives and flat `StandardMaterial3D`s:
environment/fog/glow, moonlight, floors, walls, doors, lobby, corridor, rooms, dining room,
exterior (forecourt, pool deck, pool with the rotten cover, sand, sea, shore bench), lights,
people, and the interactables. Coordinate plan (`+X` east, `+Z` south, floor at `y = 0`):

| Area | Extent |
| --- | --- |
| Lobby | x −10…3, z −3…6; entrance gap at z = 6 |
| Dining room | x 3…16, z −3…6; opening at z = 6 |
| Corridor | x −10…16, z −5.5…−3 |
| North rooms (z −12…−5.5) | Ashwin x −10…−5 · Praveen x −5…0 · Kishore x 0…5 · Bathroom x 5…10 · Staff room x 10…16 |
| Outside | Forecourt z > 6 · pool deck x 3…22, z 6…18 · pool x 7…17, z 10…16 · sand z 18…33 · sea z > 33 · shore bench at (−15.5, 21.5) |

`SPAWN_POINTS` maps chapter → `[Vector3 position, yaw]` (chapter 1 forecourt, 2 lobby, 3 lobby,
4 lobby, 5 lobby, 6 dining room). `spawn_player(pos, yaw)` creates the `Player` once per world
and calls `teleport(pos, yaw)` on it (so re-using the same resort only moves the existing
player). NPCs are simple primitive figures: Ashwin stands behind the reception counter in the
lobby, Praveen in Praveen's room, Kishore in Kishore's room, Kiran (visible from chapter 5) in
the dining room, and Amrutha's translucent figure in the dining room during the confrontation.

Key members and methods:

- `player`, `refresh_state()`, `set_blackout(on)`, `set_confrontation(on)`, `_finale_ghost`
  (Amrutha's figure, visible only during the confrontation).
- `_add_inter(id, label, pos, radius, once, marker, condition, prompt_provider, marker_condition)`
  creates an `Interactable` (Area3D on layer 2) with a floating gold marker. `condition` decides
  whether it works right now; `marker_condition` whether the marker is shown (e.g. hide once its
  clue is found); `prompt_provider` supplies dynamic prompt text. `_on_inter_used(inter)` is the
  dispatch table shown in §4.5.
- `_inter` dictionary holds every interactable by id (the tests use it to trigger interactions).
- Doors are `Door` nodes (`scripts/world/door.gd`): a hinged leaf with a collider and its own
  interactable. `locked_check` / `locked_dialogue` keep the staff-room door sealed until chapter
  4 (it plays `inspect_staff_door_locked` when tried early).
- Dynamic visibility rules in `refresh_state()`: the brass lamp's light is bright only while
  its memory anchor is active (chapter 3 before Memory I); Kiran is visible from chapter 5;
  the finale ghost and blackout follow `_confront`; each Red File card mesh
  (`_red_card_visuals[clue_id]`) is hidden once its clue is owned. `_on_pool_entered(body)` fires
  `Game.trigger_death("death_pool")` when the body is the `Player`.
- `_build_red_file()` builds the Red File props from flat primitive boxes: the red folder on
  the old staff table at (12.75, 0.82, −8.55); Card 1 on Ashwin's desk at (−7.95, 0.85, −11.24);
  Card 2 at the right edge of Praveen's desk at (−1.32, 0.85, −11.22), clear of the recorder;
  Card 3 on Kishore's dresser at (0.68, 0.945, −8.8); Card 4 at the left edge of the staff-room
  desk at (11.86, 0.85, −11.24); Card 5 on the reception counter at (−8.02, 1.113, −0.92), under
  the brass lamp. Each has a matching `Interactable` whose sphere sits just above the mesh; the
  lamp's own sphere was moved up and tightened (radius 0.38 at y 1.5) so it does not swallow the
  card's crosshair target. The folder and Card 4 are gated by `_in_staff_chapter` (chapter ≥ 4);
  the other four have no condition (normally found from chapter 2, and Card 5 even in chapter 1).
- Atmosphere: `FlickerLight` (`scripts/world/flicker_light.gd`) is an `OmniLight3D` that
  breathes and occasionally dips; `set_dim(target)` dims everything in the blackout.
  `ResortWorld.peek(kind)` is a small unused hook that briefly shows a translucent figure for
  scripted scares.

### 5.2 `MemoryWorld` (`scripts/memories/memory_world.gd`)

One class, four scenes selected by `memory_id` at construction: `_build_childhood()`,
`_build_college()`, `_build_betrayal()`, `_build_letter()`. It creates its own environment and
lights, its own `Player`, and a small set of `Interactable`s that are enabled in sequence:

| Memory | Interactable chain |
| --- | --- |
| `memory_childhood` | `m1_appa` (enabled on entry) → `m1_lamp` → `m1_ink` → finish |
| `memory_college` | `m2_nandu` (enabled on entry) → enables `m2_kiran`, `m2_desk` → `m2_desk` enables `m2_podium` → finish (`m2_kiran` is optional flavour) |
| `memory_betrayal` | `_door_reached()` (trigger when the player walks into the classroom's back-door area) enables `m3_phone` → `m3_message` → `m3_complaint` → finish |
| `memory_last_letter` | `m4_letter` (enabled on entry) → finish |

`_on_used(inter)` is a `match` over those ids: each step plays a dialogue from `DIALOGUES`
(`mem_child_1..3`, `mem_college_1..3`, `mem_betrayal_1..4`, `mem_letter_1..2`), updates the
objective, and enables the next step. `_finish()` calls `Game.finish_memory(memory_id)`. A `_busy`
flag stops a second interaction from starting while one is playing.

### 5.3 `Interactable` (`scripts/world/interactable.gd`)

`Area3D` on collision layer 2 (`monitoring = false`, `monitorable = true`, so only the player's
raycast touches it). `setup(id, label, radius, once, marker)`; `_ready()` adds a sphere collider
of `radius` and, when `show_marker` is true, a marker: a small emissive sphere floating 0.32 m
above the spot that bobs and spins in `_process`. The marker is visible only while `available()`
is true and the optional `marker_condition` allows it (used to hide markers once a clue is
found or a memory is not yet unlocked).

- `available()` = `enabled` ∧ (not `used_once`, or not yet used) ∧ `condition`.
- `get_prompt()` = `prompt_provider.call(self)` when one is set, otherwise `"[E]  " + label`.
- `trigger()` does nothing unless available, sets `is_used = true` and emits `used(self)`.

The player's raycast only tests layer 2, so interactables never block movement (that is layer 1).

### 5.4 `Player` (`scripts/player/player.gd`)

`CharacterBody3D` on collision layer/mask 1. Builds a capsule collider, a `Head` pivot with a
`Camera3D` (FOV 74), a `SpotLight3D` flashlight and a `RayCast3D` (2.7 m, layer 2, areas only).

- Movement: WASD relative to view yaw; walk 3.3 m/s, sprint 5.3 (Shift, forward only), crouch
  1.7 (Ctrl, lowers the head to 1.05 m and quietens steps); acceleration 11.
- Look: mouse motion when the mouse is captured (the UI sets capture vs visible based on
  `is_modal()`); pitch clamped to ±1.32 rad; slight camera roll/sway head bob while moving.
- Interaction: `_physics_process` raycasts every frame (up to 2.7 m) and finds the focused
  `Interactable`; it emits `EventBus.prompt_changed` with `inter.get_prompt()` when the focus
  changes (the UI shows that prompt at the bottom-centre). `E` triggers the focused
  interactable; `F` toggles the flashlight. All input is ignored while `Game.is_modal()` or
  `Game.input_locked()`.
- Audio: footsteps call `AudioDirector.footstep()` on a distance timer.
- `teleport(pos, yaw)`, `get_camera()`, `set_flashlight(on)` are used by `Game` and the tests.

---

## 6. UI: `UIManager` (`scripts/ui/ui_manager.gd`)

A single `CanvasLayer` (layer 10) that builds every 2D widget in code and animates its own
fades, cards and toasts in `_process`. Key idea: **screens that need an answer are coroutines
that `emit` on a shared `_menu_action` signal, and the buttons emit that signal too.** For
example:

```gdscript
# inside show_title(...)
_menu_action.emit("new")           # when the NEW CASE button is pressed
...
var action: String = await _menu_action
return action
```

So `Game` simply awaits the function. All buttons for choices use the same mechanism through
`present_choices`, which builds toggle-style buttons bound to an option id and returns the id.

| Screen / element | Built by | API |
| --- | --- | --- |
| HUD: vignette shader, crosshair, objective panel (top-left), clue card (top-right), call banner (top-centre), toast, prompt, controls hint | `_build_hud` | `set_prompt`, `set_objective`, `show_hud`, `toast`, `show_clue_card`, `show_call_banner` / `hide_call_banner`, `reset_hint_timer` |
| Dialogue panel (speaker label, typewriter text, "E / Space / click ▸") | `_build_dialogue` | `play_dialogue(lines)` → loops `_show_line(speaker, text)` |
| Choice menu | `_build_choices` | `present_choices(title, options)` → picked id. Options: `{id, text, enabled = true, note}`; disabled options are greyed, show their note (where to find what you're missing) and cannot be pressed. New menus queue-free the old widgets; the newest label/button is the current menu. |
| Notebook (Tab, or Find Help buttons) | `_build_notebook` | `open_notebook(tab)`, `close_notebook`, `_rebuild_notebook` → Clues, Timeline, Deductions, People, Memories, Find Help. `_notebook.z_index = 20` so it draws above the title, pause and ending layers. |
| Pause (Esc) | `_build_pause` | `open_pause`, `close_pause`; Resume, Save Game (checkpoint), Find Help (real-world support), Return to Title, Quit to Desktop |
| Chapter card | `_build_card` | `show_chapter_card(info, hold)` |
| Fade overlay | `_build_*` | `fade_out(sec)`, `fade_in(sec)`, `wait(sec)` |
| Death screen | `_build_death` | `show_death(death)` → `"retry_death"` or `"title"` |
| Ending screen | `_build_ending` | `show_ending(ending, stats, is_bad, seen, total)` → `"retry_confrontation"` (bad only), `"again"` (good only) or `"title"`; also a Find Help button that opens the notebook on top |
| Title screen | `_build_title` | `show_title(has_save, seen_count, total)` → `"new"`, `"continue"` or `"quit"`; also `FIND HELP — real-world support` (opens the notebook, does not emit `_menu_action`). The column is compacted to fit 720 px with CONTINUE visible. |

### 6.1 Dialogue mechanics

- `play_dialogue(lines)`: shows the panel, for each `[speaker, text]` awaits `_show_line`, then
  hides the panel. Empty speaker = narration (rendered italic in muted colour).
- `_show_line` waits one frame before measuring the text length (so the label has its final
  size), then `_process` reveals characters at 68/s. `_advance_dialogue()` (called from `_input`
  on E / Space / Enter / left click, or from the on-screen hint) either completes the reveal or
  emits `_line_advanced`. A 140 ms guard (`_opened_ms`) stops one key press from skipping two
  lines. The tests' driver uses the same `_advance_dialogue()`.
- `show_call_banner` is used by `play_dialogue_id` when the dialogue data has a `caller`.

### 6.2 Notebook

- **Clues** — left list of owned clues (with category captions and an OPTIONAL tag); right pane
  shows category, timeline (if any), summary and full details.
- **Timeline** — `ContentDB.timeline_for(GameState.clues)` sorted by `order`.
- **Deductions** — renders each `DEDUCTIONS` entry in `order`. If solved, shows PROVEN and the
  success text. If evidence is missing, lists the missing clues with their summaries. Otherwise
  shows the evidence, the conclusion options as toggle buttons, and *Confirm Deduction*. A
  correct pick calls `GameState.solve_deduction(id)`; a wrong pick stores `wrong_text` for that
  puzzle and shows it in red. No state is lost either way.
- **People** — every character whose `reveal` flag is empty or set.
- **Memories** — all four memories with REMEMBERED / NOT YET REMEMBERED and the objective hint.
- **Find Help** — `_fill_help()`. Always available, clue or no clue: renders `HELP_INTRO`, the five
  `HELP_STEPS` (title + text), an emergency line ("If you are in danger right now, call 112."),
  the seven `HELP_NUMBERS`, `HELP_BYSTANDERS`, a "Red File cards you have read: n / 5" line
  (`ContentDB.RED_CARD_IDS`) and `HELP_NOTE` ("general information, not legal advice"). The left
  clue list and separator are hidden for this tab, like the other non-Clues tabs, and the page
  scrolls inside the normal detail `ScrollContainer`.

**Find Help from outside the resort.** The same page opens from the title screen
(`_on_title_help`), the pause menu (`_on_pause_help`) and the ending screen (`_on_ending_help`).
Those handlers only call `open_notebook("Find Help")`; the screen underneath stays open, and
`close_notebook()` returns keyboard focus to the button it came from (`_ending_again`/`_ending_retry`,
`_pause_resume`, or `_title_continue`/`_title_new`). `_notebook.z_index = 20` keeps it above
`_title_layer`, `_pause_layer` and `_ending_layer`. In `_input`, Tab/Esc close the notebook
first and only then affect the pause menu.

### 6.3 Input, modal state and flow blocking

- `_input` handles dialogue advance, Tab (toggle notebook) and Esc (close notebook / close pause
  / open pause). Opening the notebook with Tab or pause with Esc requires `Game.in_play()`, no
  open choice menu, no card/dialogue/death/ending/title/pause and `_flow_block == 0` (the Find
  Help buttons bypass this, so they work on the title and ending screens).
- `is_modal()` is true while any overlay, menu, dialogue, choice, card, flow block, notebook or
  pause is active. `_refresh_modal()` sets `Input.mouse_mode` visible when modal, captured
  otherwise.
- `set_flow_block(on)` increments/decrements `_flow_block` (never below 0) and refreshes the
  mouse mode. `Game._block_flow` wraps it so paired calls are safe.
- `_process` also drives the typewriter, the threat vignette (`intensity` and `tint` shader
  parameters from `GameState.threat`), clue-card auto-dismiss, toast fade, the call-banner pulse
  and the controls-hint fade (visible ~18 s after `reset_hint_timer` is called on each
  chapter/memory start).

---

## 7. Audio: `AudioDirector` (`scripts/audio/audio_director.gd`)

- Loads WAVs from `res://assets/audio/` on demand and caches them. One music player
  (`play_music(name, db)`, `stop_music()`), per-name ambience players (`set_ambience({"amb_rain":
  0.2, ...})` cross-fades linear volumes toward targets each frame, stops players at zero;
  `stop_all_ambience()`), a pool of 12 SFX players (`sfx(name, db, pitch)`, round-robin),
  `footstep()` (random of `footstep_1..3`), and a looped heartbeat whose level is
  `set_heartbeat(0..1)`.
- `Game` sets the mood per context: title (`music_title`, ocean + drone), chapters 1–2 & 4
  (`music_dawn`, ocean + rain/drone), chapter 3 and memories (`music_memory`, drone ± ocean),
  chapter 5 (`music_tension`), confrontation (`music_tension` loud, drone 0.5, heartbeat 0.85),
  good endings (`music_dawn` + ocean), bad endings (music off, drone). The player's flashlight,
  notebook, UI clicks, clue pickup, phone ring, door, locker, footsteps, splash, apparition,
  stinger and memory glitch all go through the same API.
- All sounds are generated placeholders. To replace one, overwrite the WAV of the same name (or
  point the code at new files); no logic refers to audio internals.

---

## 8. Content data reference

### 8.1 `data/content_data.gd` (class `ContentData`, preloaded by `ContentDB`)

| Constant | Shape |
| --- | --- |
| `CLUES[id]` | `title`, `category` (Testimony / Document / Object / Recording / Photograph / Memory), `optional`, `hidden`, `summary` (one-paragraph notebook line + clue card), `details` (BBCode-ish text shown in the notebook), `timeline`, `order` |
| `CHARACTERS[id]` | `name`, `role`, `bio`, `reveal` (flag that hides the entry until set; empty = always visible) |
| `MEMORIES[id]` | `title`, `kicker`, `time`, `optional`, `objective`, `rewards` (documentation of what finishing grants; the authoritative grant is `STORY_EVENTS[memory_*_done]`) |
| `DEDUCTIONS[id]` | `title`, `order`, `requires_clues` (all needed for the puzzle to open), `candidate_clues`, `premises`, `options {key: text}`, `correct` (a key of `options`), `success_flag`, `success_text`, `wrong_text` |
| `DEATHS[id]` | `title`, `cause`, `hint`, `hint_clue`, `chapter`, `spawn` |
| `ENDINGS[id]` | `priority`, `type` ("SECRET ENDING" / "TRUE ENDING" / "BAD ENDING"), `title`, `subtitle`, `requires` (tokens), `body` (array of paragraphs) |
| `RED_CARD_IDS` | The five Red File card clue ids in order; used by the completion beat, the Find Help counter and the tests |
| `HELP_INTRO`, `HELP_STEPS` (5 × `{title, text}`), `HELP_NUMBERS` (7 × `{label, value}`), `HELP_BYSTANDERS`, `HELP_NOTE` | The Find Help page. Re-exported on `ContentDB`; never gated by game state |

### 8.2 `data/dialogue_data.gd` (class `DialogueData`)

`DIALOGUES[id] = { "lines": [[speaker, text], ...] }`. Optional keys: `"caller": "Ashwin"`
(plays the call banner and ring), and per-line title attributes are plain strings. Narrator
lines use `""` as the speaker. A line may contain BBCode (the dialogue label is a
`RichTextLabel`). The full id list is the key set of `DIALOGUES`; the tests verify every id
referenced from code exists.

### 8.3 `ContentDB` extras

- `CHAPTERS` — chapter cards (`chapter`, `time`, `title`, `kicker`), 1–7.
- `STORY_EVENTS` — interaction id → `{clues, flags, threat?}`. `STORY_EVENTS` is the single
  place that says what an inspection grants. The Red File events are `inspect_red_file` and
  `inspect_red_card_<keep|report|trust|never_pay|stop_spread>`.
- `timeline_for(owned)` — ordered timeline rows for the notebook.
- `RED_CARD_IDS`, `HELP_INTRO`, `HELP_STEPS`, `HELP_NUMBERS`, `HELP_BYSTANDERS`, `HELP_NOTE` —
  re-exported from `ContentData` so the UI and tests read them through `ContentDB`.

---

## 9. Extension recipes

**Add a clue.** Add an entry to `ContentData.CLUES`. Grant it from a `STORY_EVENTS` entry (or a
memory completion event), add a dialogue for the inspection if it comes from an object, add an
`_add_inter(...)` line and a dispatch case in `ResortWorld._on_inter_used` / `Game.inspect_event`.
For an ending to require it, add `"clue:<id>"` to that ending's `requires`. Run `test_logic`.

**Add an interactable.** In `ResortWorld._build_interactables()`:
`_add_inter("my_id", "My label", Vector3(x, y, z), 0.45, false, true, Callable(), Callable(), my_marker_cond)`
and handle `"my_id"` in `_on_inter_used`. The player needs no changes — the raycast finds any
layer-2 `Interactable`.

**Add dialogue.** Add `DIALOGUES["my_id"] = {"lines": [["Rudra", "…"], ["", "…"]]}` and call
`await Game.play_dialogue_id("my_id")` or `await Game.play_lines([...])`. If it should feel like
a phone call add `"caller": "Ashwin"`.

**Add or change dialogue choices.** For a one-off menu in `Game`, build an options array
`[{"id": "a", "text": "…", "enabled": cond, "note": "shown when disabled"}]` and
`var pick: String = await ui.present_choices(title, options)`.

**Change chapter gating.** Only `_check_progress()` (and the objective texts in
`_objective_for_chapter`) know the gates. Change the condition there; keep the data ids valid so
`test_logic` and `test_playthrough` still make sense.

**Add a death.** Add `ContentData.DEATHS["death_x"]` (with `hint_clue` pointing at a real clue)
and call `Game.trigger_death("death_x")` from the hazard. Place a clue that explains the danger
before it. Add the id to the death coverage in `test_logic`.

**Add an ending.** Add `ContentData.ENDINGS["ending_x"]` with a unique `priority`, a `type`
starting with `"GOOD"`/`"TRUE"`/`"SECRET"` (anything not starting with `"BAD"` gets the good
ending buttons) or `"BAD"`, and `requires`. `compute_ending()` picks it up automatically. If it
can be reached only through an explicit bad choice, pass its id directly to
`_conclude_ending`.

**Add a memory.** Add `ContentData.MEMORIES["memory_x"]`, a `memory_x_done` event in
`STORY_EVENTS` (and `_memory_event_id` if the id doesn't follow the pattern), a `_build_x()`
function in `MemoryWorld` plus a branch in `_ready()` and `_on_used`, dialogue ids, and an anchor
interactable in `ResortWorld` that calls `Game.start_memory("memory_x")` when available.

**Reskin art/audio.** All geometry is created in `ResortWorld` / `MemoryWorld` through small
helper functions (`_box`, `_cyl`, `_sph`, `_flat_light`, …). Replace a helper call with an
instanced scene whenever you have real models; gameplay only depends on the `Interactable`
areas, the `Player` collider and the `Door` colliders. For audio, replace the WAVs in
`assets/audio/`.

---

## 10. Tests

| Suite | File | What it proves | Run |
| --- | --- | --- | --- |
| Logic | `tests/test_logic.gd` (1010 checks) | Data integrity (every clue/flag/dialogue/event/deduction option/memory/death/ending reference resolves), the Red File and Find Help data (five optional cards with events, five steps, seven helplines, disclaimer), state + save round-trips, requirement tokens, every ending scenario (including: the Secret Ending needs the folder and every card and degrades to the True Ending without any one of them; the True Ending needs no card), death hints. Pure logic, no UI; never touches the save files. | `Godot --headless --path rudra res://tests/test_logic.tscn` |
| Playthrough | `tests/test_playthrough.gd` (186 checks) | One complete run through the real game and UI: title → new case → chapters 1–5 (both optional deaths and retries, optional clues, all four memories, the Red File folder and all five cards — the fifth card triggers the whisper beat — deductions including a rejected wrong answer, Kiran hub and confession, hidden note, the Find Help tab opened and read through the real notebook) → "ready" → confrontation → Secret Ending with `Clues 28 / 28` and `Optional clues 11 / 11` → title → second fresh game. Backs up and restores `user://` save + profile. | `Godot --headless --path rudra res://tests/test_playthrough.tscn` |
| Endings | `tests/test_endings.gd` (70 + 45 + 61 checks in three scenarios) | Seeds a chapter-5 checkpoint on disk and enters through `CONTINUE`. Covers *The Wrong Name* → retry → *What the Sea Remembers* → Play Again; *force* without the lesson → death → death retry → *The Wrong Name* → title; "Not yet" → `truth` re-ask → *The Quiet Below* → retry → *The Fire Takes the House* → retry → safe `force` → lamp → `letter` → *What the Sea Remembers* → title. | `Godot --headless --path rudra res://tests/test_endings.tscn -- --scenario=<name>` with `wrong_then_true`, `force_death_retry`, `wait_take_surrender` |

How the UI-driven suites work: the test scene is a `Node` that boots the real game
(`Game.boot(self)`), sets `Engine.time_scale = 3.0`, and runs a coroutine `_run()` that
schedules the next expected UI action into a queue. Every frame `_process` watches the UI:
finished typewriter lines are advanced (`ui._advance_dialogue()`), and when a choice menu,
death screen, ending screen or title screen appears, the next planned action is emitted on
`ui._menu_action` (or the choice button id), and the screen's contents are logged together with
a snapshot of the game state. Interactions are triggered through `world._inter[id].trigger()`,
exactly what pressing E does. Assertions run on log entries and state, not on live UI (because
the driver moves the story on immediately). A watchdog (100–150 s) aborts a stuck run with exit
code 2 and restores the save backup.

Expected results: logic `1010 checks, 0 failures`; playthrough `186 checks, 0 failures`;
endings `70`, `45` and `61 checks, 0 failures`. All exit 0. Godot's exit-time allocator messages
("Pages in use exist at exit…", "ObjectDB instances were leaked at exit") are cosmetic.

---

## 11. Known limits and notes

- **Placeholder art and audio.** Everything is primitives and generated WAVs. Lighting, fog,
  glow and the vignette shader carry the mood.
- **Fixed spawn points and a single save slot.** There is no manual save naming and no options
  menu; the only settings are the project's.
- **Threat is wired but quiet.** `GameState.threat` feeds the vignette and heartbeat, and
  `STORY_EVENTS` entries accept a `threat` delta, but no shipped event sets one, so it stays 0
  (the confrontation forces its heartbeat separately). It's a dial ready for tuning.
- **`ResortWorld.peek()`** is an unused scripted-scare hook.
- **Kiran hub evidence**: `where` and `why` can be asked repeatedly; `voice` and `legal` once per
  sitting (the flags for those are local to the conversation, not saved). None of this blocks
  progress; only the notebook deduction `ded_recording` unlocks the confrontation.
- **Chapter 7** exists only as a data card ("WHAT THE SEA REMEMBERS"); the actual resolution is
  played by the ending screens.
- **Engine version.** Written for Godot 4.8 (GDScript 2). It uses `OS.get_cmdline_user_args()`
  only in the endings test.
