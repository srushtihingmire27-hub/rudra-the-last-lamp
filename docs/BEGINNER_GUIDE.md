# Beginner's Guide — Opening, Playing and Editing RUDRA

This guide is for someone who has never used Godot before. It explains how to open the
project, what you are looking at in the editor, how the game wakes up when you press Play, and
how to change a line of dialogue or a clue without breaking anything. No prior Godot knowledge
is assumed.

If you just want to play, read sections 1 and 2. If you want to understand the code, read
sections 3 onwards.

---

## 1. Open the project

1. Start **Godot 4.8** (`/Users/srushtihingmire/Desktop/Godot.app`).
2. The first window is the **Project Manager**. Click **Import**.
3. Click **Browse**, go to `birthday/rudra/` and pick **`project.godot`**, then click
   **Import & Edit**.
4. The first time, Godot spends a few seconds importing files and creates a hidden `.godot/`
   folder. You do not need to touch that folder.
5. You are now in the **editor**. Press **F5** (or click the ▶ triangle at the top-right).
   The game starts in its own window. The project's main scene is already set to
   `scenes/main/main.tscn`, so Godot will not ask you to choose one.

### What you see in the editor

| Part of the window | What it is |
| --- | --- |
| **Scene** dock (top-left) | The tree of nodes in the scene you have open. For `main.tscn` it shows a single node, `Main`. |
| **FileSystem** dock (bottom-left) | Every file and folder in the project. This is where you double-click a script or data file to open it. |
| **Script editor** (centre) | Shows the code of whatever script you double-clicked. |
| **Inspector** (right) | Properties of the selected node. You will rarely need it here, because nearly everything is built in code. |
| **Output** panel (bottom) | Print messages and errors from the running game. This is the first place to look if something goes wrong. |

> **Why is the scene tree only one node?** In a typical Godot tutorial you drag rooms, lights
> and labels into the editor. RUDRA does the opposite: the only scene file is a nearly empty
> shell, and every wall, light, button, enemy-free scare and menu is created by GDScript while
> the game runs. That is why `main.tscn` looks so empty, and it is intentional.

---

## 2. Play

- Move the mouse to look, **W A S D** to walk, **Shift** to run, **Ctrl** to crouch, **F** for
  the flashlight, **E** to interact or advance text, **Tab** for the notebook, **Esc** for
  pause. Dialogue advances with **E**, **Space**, **Enter** or a left click.
- The objective is always written at the top-left of the screen. Look for the small floating
  gold markers: walk close, point the crosshair at the object until the prompt appears at the
  bottom, and press **E**.
- The notebook's last tab, **Find Help**, is always available (also from the title screen's
  **FIND HELP** button, the pause menu and the ending screen). It holds the game's real-world
  lesson: five steps to take if someone shares your picture or video without consent, plus
  helplines and advice for bystanders. In the resort, five red cards and a red folder carry the
  same lesson as story clues.
- The full controls, walkthrough, endings and tips are in the [README](../README.md).

---

## 3. How the game boots (the 30-second version)

When you press F5, Godot does this:

1. **Autoloads start first.** These are global scripts Godot creates once at launch because
   they are listed under *Project → Project Settings → Globals → Autoload* (visible in
   `project.godot` under `[autoload]`). RUDRA has six, in this order:
   `EventBus`, `ContentDB`, `GameState`, `SaveSystem`, `AudioDirector`, `Game`.
   Each autoload is reachable by name from any other script (`GameState.add_clue(...)`,
   `AudioDirector.sfx(...)`), which is why you never see them passed around as arguments.
2. **The main scene loads.** `scenes/main/main.tscn` is one node called `Main` with one script,
   `scripts/main/game_root.gd`:

   ```gdscript
   extends Node

   func _ready() -> void:
       Game.boot(self)
   ```

   `_ready()` is a Godot built-in that runs once when a node enters the game.
3. **`Game.boot(self)`** creates the `UIManager` layer (all 2D screens), connects the `Game`
   director to `EventBus`, and shows the title screen.

From that point `Game` (in `scripts/story/game.gd`) is the director. When you press
**NEW CASE** it builds a `ResortWorld`, places the player, shows the chapter card and waits
for you to play. You can picture it like this:

```text
main.tscn  →  game_root.gd  →  Game.boot()
                                    │
                                    ├── creates UI  (CanvasLayer, all menus and HUD)
                                    └── shows title
                                             │ NEW CASE
                                             ▼
                                       ResortWorld  +  Player  +  HUD
                                       (the 3D night at Nilaya Sands)
```

While the game is running, you can look at the **remote** scene tree: in the Scene dock, click
**Remote** (next to *Local*) to see the nodes that code created. It lists `Main`, `UI`,
`NilayaSands`, `Player` and so on.

---

## 4. The folders and what each script does

```text
rudra/
├── project.godot              Project settings: name, window size, autoloads, main scene
├── scenes/main/main.tscn      Boot scene (only node: Main)
├── data/
│   ├── content_data.gd        Clues, characters, memories, deductions, deaths, endings
│   └── dialogue_data.gd       Every spoken and narrated line
├── scripts/
│   ├── main/game_root.gd      Calls Game.boot(self) — that is the whole file
│   ├── story/
│   │   ├── event_bus.gd       Signals that let parts announce "a clue was added", etc.
│   │   ├── content_db.gd      Read-only lookups into data/ plus chapters and story events
│   │   ├── game_state.gd      The current run: clues, flags, deductions, chapter, threat
│   │   ├── save_system.gd     Saves/loads the checkpoint and ending profile as JSON
│   │   └── game.gd            The director: title, chapters, talks, memories, finale
│   ├── world/
│   │   ├── resort.gd          Builds the whole resort and places every interactable
│   │   ├── door.gd            A hinged door with its own interactable
│   │   ├── interactable.gd    The gold marker and "press E" logic for one object
│   │   └── flicker_light.gd   A lamp that flickers and can be dimmed
│   ├── memories/memory_world.gd   Builds the four playable memory scenes
│   ├── player/player.gd       First-person movement, mouse look, flashlight, raycast
│   ├── audio/audio_director.gd    Music, ambience, sound effects, heartbeat
│   └── ui/ui_manager.gd       Every 2D screen, built in code
├── assets/
│   ├── audio/*.wav            Generated placeholder sounds
│   └── shaders/vignette.gdshader   The dark/red edge vignette
├── tests/                     Automated checks (see section 8)
└── docs/                      This guide, STORY_ANALYSIS.md, ARCHITECTURE.md
```

A good order to read the scripts for the first time:

1. `scripts/main/game_root.gd` (7 lines)
2. `scripts/story/event_bus.gd` (16 lines)
3. `scripts/story/game_state.gd` (about 130 lines)
4. `scripts/story/content_db.gd` (about 120 lines)
5. `scripts/story/save_system.gd` (about 70 lines)
6. `scripts/world/interactable.gd` (about 100 lines)
7. `scripts/player/player.gd` (about 200 lines)
8. `scripts/story/game.gd` — the big one; read it a piece at a time, starting with `boot`,
   `show_title_loop`, `start_new_game`, `_advance_to` and `_check_progress`.

You do not need to read `resort.gd`, `memory_world.gd` or `ui_manager.gd` line by line to
make story changes. Treat them as builders: look up the one function you need and leave the
rest alone.

---

## 5. Follow one clue from beginning to end

This is the clearest way to see how the pieces fit. Suppose you are in Ashwin's room, looking
at the notes on his desk, and you press **E**.

1. **The player notices the object you are looking at.** Every frame `Player` fires a ray from
   the camera (`RayCast3D`, length 2.7 m) and checks only collision layer 2 — the layer all
   `Interactable`s live on. When the ray hits one, the player asks it for its prompt and emits
   `EventBus.prompt_changed`; the HUD shows that prompt at the bottom of the screen.
2. **You press E.** `player.gd` calls `_focus.trigger()` on that `Interactable`.
3. **The interactable announces itself.** `Interactable.trigger()` emits its `used` signal.
   It does not know what happens next.
4. **`ResortWorld` listens.** In `scripts/world/resort.gd`, the handler `_on_inter_used(inter)`
   has a `match` over the interactable's id. For Ashwin's notes the id is `inspect_ashwin_notes`,
   so the world calls `Game.inspect_event("inspect_ashwin_notes", "inspect_ashwin_notes")`.
5. **`Game` runs the inspection.** `inspect_event` plays the dialogue with that id from
   `data/dialogue_data.gd`, looks up the event `inspect_ashwin_notes` in
   `ContentDB.STORY_EVENTS` (in `scripts/story/content_db.gd`) and applies what it lists:

   ```gdscript
   "inspect_ashwin_notes": {"clues": ["ashwin_notes"], "flags": {"found_ashwin_notes": true}},
   ```

6. **`GameState` records it.** `add_clue("ashwin_notes")` stores the id, emits
   `EventBus.clue_added` and `EventBus.state_changed`.
7. **Two listeners react.** `Game._on_clue_added` shows the "NEW CLUE" card and plays the
   chime. `Game._on_state_changed` calls `resort.refresh_state()`, which hides markers for
   things already found and updates anything that depends on state.
8. **`check_progress()`** runs at the end of `inspect_event`. If the chapter's gate is now
   satisfied, `_advance_to(next_chapter)` starts: fade out, new spawn point and objective, save
   checkpoint, chapter card, fade in, Ashwin's phone call, and play resumes.

So the rule is: **worlds and UI report, `Game` decides, `GameState` remembers.** If you want
to know what picking something up gives you, look in `STORY_EVENTS`. If you want to know who
says what, look in `DIALOGUES`. If you want to know when the chapter ends, look in
`Game._check_progress()`.

### The Red File: the same chain, plus a page that is always open

The five **Red File cards** and the **Red File** folder follow exactly the chain above: a red
card mesh from `ResortWorld._build_red_file()`, an `_add_inter("inspect_red_card_…")` entry, a
case in `_on_inter_used`, an `inspect_red_card_…` event in `STORY_EVENTS`, a `red_card_…`
dialogue, and a clue in `CLUES`. Two extras make the lesson special:

1. **The whisper beat.** At the end of `Game.inspect_event`, `_red_cards_complete_now(ev)` checks
   whether this event just completed the set of five cards. If so, the game sets the flag
   `red_cards_complete`, plays the `apparition` sound and awaits the short `red_cards_all`
   dialogue (the lamps dip and Amrutha whispers). Nothing else changes — it is a scare, not a
   trap.
2. **Find Help never depends on clues.** The notebook tab is built by
   `UIManager._build_notebook()` and filled by `_fill_help()`. It reads its text straight from
   `ContentDB.HELP_INTRO`, `HELP_STEPS`, `HELP_NUMBERS`, `HELP_BYSTANDERS` and `HELP_NOTE`, so it
   shows the full lesson even if the player has found zero cards. The title, pause and ending
   screens have buttons that simply call `open_notebook("Find Help")`; the notebook has
   `z_index = 20`, so it draws on top of those screens, and `close_notebook()` puts keyboard
   focus back on the button it came from.

If you change a card's hiding place, update both its `_build_red_file()` position, its
`_add_inter` position in `_build_interactables()` and the "Found on…" sentence in its clue
`details`. The playthrough test finds all five cards and the folder through the real
interactables, so it will catch a card that cannot be reached.

---

## 6. GDScript in five minutes (the parts this project uses)

You do not need to know GDScript to edit the story data, but these five ideas cover most of
the code you will read.

- **Variables and types.** `var chapter: int = 1` creates a variable. `const C_GOLD := ...` is
  a constant that never changes. Types are optional but used everywhere here to catch mistakes.
- **Functions.** `func add_clue(id: String) -> void:` defines a function. `-> void` means it
  returns nothing. Indentation (tabs in this project) defines which lines belong to a function.
- **Signals.** `signal clue_added(id: String)` is an announcement that something happened.
  Other code connects a function to it with `EventBus.clue_added.connect(_on_clue_added)`, and
  the announcing code calls `EventBus.clue_added.emit(id)`. Nobody has to know who is
  listening. `EventBus` is basically a list of announcements shared by the whole game.
- **`await`.** A function can pause in the middle and let the rest of the game keep running.
  `await ui.fade_out(0.5)` waits half a second while the screen fades, then the next line
  runs. `await ui.present_choices(...)` waits — possibly for minutes — until you click a
  choice button, and the function resumes with the chosen id. This is how `Game` can read like
  a script:

  ```gdscript
  var action: String = await ui.show_death(death_data)
  if action == "retry_death":
      ...
  ```

  When reading `game.gd`, `await` lines are the places where the game waits for the player.
- **Dictionaries and arrays.** `{"title": "Kishore's Account", "optional": false}` is a
  dictionary (keys → values) and `[1, 2, 3]` is an array. All the story data is dictionaries
  and arrays, accessed with `data["title"]` or `data.get("title", "")`.

A few Godot-specific words used in the comments:

| Word | Meaning here |
| --- | --- |
| **Node** | A building block in the scene tree: a `Node3D` has a position in 3D, a `Control` is a UI rectangle, a `CharacterBody3D` is something that moves and collides, a `Camera3D` is a pair of eyes. |
| **Autoload** | A script Godot creates at startup with a global name (see section 3). |
| **`_ready()`** | Built-in called once when a node is added to the tree. Both worlds (`ResortWorld`, `MemoryWorld`) build themselves here. |
| **`_process(delta)`** | Built-in called every frame; `delta` is the seconds since the last frame. Used for flicker, fades, the typewriter, the crosshair vignette. |
| **`_physics_process(delta)`** | Built-in called at a fixed 60 Hz; the player moves and raycasts here. |
| **`_unhandled_input` / `_input`** | Built-ins called when a key or mouse button is pressed. The player reads movement keys; the UI reads E, Tab and Esc. |
| **`class_name`** | Gives a script a global type name, so `ResortWorld.new()` works from another file. |
| **`preload` / `load`** | Reads another script or file. `ContentDB` preloads the two data files once at startup. |
| **`user://`** | Godot's per-game writable folder on your computer, used for saves. |
| **Scene (`.tscn`)** | A saved tree of nodes. This project has only one gameplay scene plus a scene per test. |

---

## 7. Common edits

> **Golden rule:** edit one thing, then run the tests (section 8). `tests/test_logic.gd`
> checks data integrity, so a misspelt id or a missing clue is caught in seconds.

### Change a line of dialogue

1. Open `data/dialogue_data.gd` in the FileSystem dock.
2. Find the dialogue id, e.g. `"ashwin_intro"`.
3. Each line is `[speaker, text]`. To change what Ashwin says, edit the second string:

   ```gdscript
   ["Ashwin", "Start with the register. And Rudra — the staff room at the end of the corridor is sealed. Leave it sealed."],
   ```

4. To add a line, copy one line and change it; keep the comma at the end of every line and do
   not leave a trailing comma after the last line of the list.
5. Empty speaker (`""`) means narration, shown in italics. Text in square brackets such as
   `[i]...[/i]` is BBCode styling supported by the dialogue label.

### Change a clue's wording

Open `data/content_data.gd` and find the clue's id in `CLUES`. `summary` is the one-line
text used on the "NEW CLUE" card and the notebook list; `details` is the longer notebook text.
Leave the id itself alone — other files refer to it.

### Add a new clue

1. Add an entry to `CLUES` in `data/content_data.gd`, copying a similar one (optional clues
   need `"optional": true`).
2. Grant it from a `STORY_EVENTS` entry in `scripts/story/content_db.gd`, usually by adding
   the clue id to an existing event's `"clues"` list — for example to make the register also
   give a new clue:

   ```gdscript
   "inspect_register": {"clues": ["guest_register", "my_new_clue"], "flags": {"saw_register": true}},
   ```

3. If it is a brand new object, copy an `_add_inter(...)` line in `resort.gd` and add a case
   to `_on_inter_used`; a new dialogue id goes in `dialogue_data.gd`.
4. To make an ending require it, add `"clue:my_new_clue"` to that ending's `"requires"` list in
   `ENDINGS`.
5. Run `test_logic`. It checks every clue id exists on both sides.

### Change the real-world lesson (Find Help / Red File cards)

Everything a player reads on the **Find Help** page lives in `data/content_data.gd`:
`HELP_INTRO`, the five `HELP_STEPS` dictionaries (`title` + `text`), `HELP_NUMBERS`
(`label` + `value`), `HELP_BYSTANDERS` and `HELP_NOTE` (the "general information, not legal
advice" line). Edit the strings and run `test_logic` — it checks there are five steps, a label
for every number and that numbers 112, 1930, cybercrime.gov.in, 181, 1098, 15100 and 14416 are
listed (update that list in `tests/test_logic.gd` if you change which numbers are shown).

The text on the five cards themselves lives in two places that should stay in step: each card's
`summary` / `details` in `CLUES` (`red_card_keep`, `red_card_report`, `red_card_trust`,
`red_card_never_pay`, `red_card_stop_spread`) and the matching `red_card_*` dialogue in
`data/dialogue_data.gd`. Remember the house rules in `STORY_ANALYSIS.md` §12: general
information only, never show or describe an intimate image, and never blame the person who was
targeted.

### Change where an object is or when it works

`scripts/world/resort.gd`, function `_build_interactables()`. Every object is one `_add_inter`
call with its id, label, position, radius and condition functions. The comments above the
functions explain each argument. The coordinate map is in `ARCHITECTURE.md` §5.1. This is
more advanced: change one coordinate at a time and use the playthrough test to confirm.

### Change a chapter's time card

`scripts/story/content_db.gd`, the `CHAPTERS` list. `time`, `title`, `kicker` are the three
lines on the card.

### Change what advances a chapter

`scripts/story/game.gd`, `_check_progress()`. Each branch is a simple list of `has_clue` /
`has_flag` checks. Keep the ids valid and the tests will tell you if a gate can no longer be
satisfied.

### Change an ending or its requirements

`data/content_data.gd`, `ENDINGS`. Higher `priority` wins when several endings' requirements
are all met. Requirements are tokens: `flag:name`, `clue:id`, `deduction:id`, `memory:id`,
`lesson:name`. Run `test_logic`; it validates every token.

### Change the visuals or sound

Every 3D object is made by small helper functions in `resort.gd` and `memory_world.gd`
(`_box`, `_cyl`, `_sph`, `_mat`, `_flat_light`, …). Replacing a call with an instanced model
scene is the way to swap in real art later. Sounds are files in `assets/audio/`; replacing a
WAV with another of the same name needs no code change. See `ARCHITECTURE.md` §9 for recipes.

---

## 8. Run the tests

The tests are ordinary Godot scenes that drive the real game and then quit. Run them from the
Terminal (inside `birthday/`), not the editor. First set a short variable for the Godot
program:

```bash
cd /Users/srushtihingmire/Desktop/birthday
GODOT="$HOME/Desktop/Godot.app/Contents/MacOS/Godot"
```

Then, one at a time:

```bash
# Fast data/logic checks — does not touch your save. About a second.
"$GODOT" --headless --path rudra res://tests/test_logic.tscn

# A full automated playthrough of the real game, title to Secret Ending, in a hidden window.
"$GODOT" --headless --path rudra res://tests/test_playthrough.tscn

# Finale and ending scenarios, one per run.
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=wrong_then_true
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=force_death_retry
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=wait_take_surrender
```

What to look for:

- Each suite prints a summary such as `== 1010 checks, 0 failures ==` and `PASSED` (or
  `FAILED`). Expected totals are **1010**, **186**, **70**, **45** and **61** checks.
- To read the exit code right after running a command: `echo $?` should print `0`.
- The UI-driven suites (`test_playthrough`, `test_endings`) play real fades, calls and
  typewriter text, so they take a couple of minutes each even at triple speed. That is normal.
- At shutdown Godot sometimes prints lines like `ERROR: Pages in use exist at exit` or
  `WARNING: … ObjectDB instances were leaked at exit`. They come from the engine cleaning up
  after `get_tree().quit()` and are harmless when the suite reported `PASSED` and exited 0.
- The UI-driven suites back up your save and ending profile at the start and restore them at
  the end. If you stop one mid-run (Ctrl+C), a test checkpoint can be left behind; delete
  `~/Library/Application Support/Godot/app_userdata/RUDRA — The Last Lamp/rudra_save.json`
  if the title screen unexpectedly offers CONTINUE.
- `tests/test_logic.gd` does not use the UI, so it is the right test to run after every data
  edit. The other suites are the ones to run after changing `game.gd`, `resort.gd` or the UI.

### Debugging a failing UI test

At the top of `tests/test_playthrough.gd` and `tests/test_endings.gd` there is
`const TRACE := false`. Set it to `true` to print every dialogue line, choice and state
snapshot the driver sees. The first line containing `FAIL` tells you which check failed, and
the trace just above it shows the state of the game at that moment.

---

## 9. Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| The editor shows a single `Main` node and nothing else | That is correct. The game is built in code; press F5 and look at the game window. |
| Pressing F5 opens the Project Manager or asks for a main scene | You opened the Godot app instead of the project. In the Project Manager, Import `rudra/project.godot` and open it. |
| The Output panel shows `Parse Error` after an edit | A typo in a `.gd` file. The message names the file and line. Common causes: a missing comma between dictionary entries, a missing quote, or wrong indentation (this project uses tabs). |
| A clue does not appear after pressing E | Check the object's id is present in `STORY_EVENTS`, that the dialogue id exists, and that the `_add_inter` condition is true at that point in the story. Run `test_logic`. |
| The title screen offers CONTINUE when you expected a fresh start | A save exists in `user://`. Use *Return to Title* → delete the checkpoint files, or press NEW CASE to overwrite. |
| Tests print lots of `ERROR: … at exit` lines | Cosmetic shutdown messages, as long as the suite printed `PASSED` and `echo $?` is 0. |
| The game window is tiny or stretched | The internal resolution is 1280×720 and stretches to the window; resize or maximise the window as you like. |

---

## 10. Where to go next

- [`README.md`](../README.md) — how to play, full walkthrough, endings, test commands.
- [`STORY_ANALYSIS.md`](STORY_ANALYSIS.md) — the story bible: cast, chapters, every clue,
  every ending and the fairness rules.
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — the complete technical reference for each system and
  step-by-step recipes for adding clues, dialogue, memories, deaths and endings.
- Inside Godot, the official documentation is available offline in the editor (**Help →
  Search Help**) and online at <https://docs.godotengine.org>. The *GDScript reference* and
  *Your first 2D game* tutorials are the usual starting points; everything in this project is
  standard Godot 4 GDScript.
