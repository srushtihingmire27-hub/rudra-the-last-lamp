# RUDRA — Case 07: The Last Lamp

A first-person, story-driven psychological horror investigation built in **Godot 4.8** (GDScript only).

Rudra, a mentalist and investigator, is called to a remote seaside resort, **Nilaya Sands**, where
three former classmates are being haunted. What looks like a ghost story becomes the story of
Amrutha — a law student destroyed by a betrayal shared as a joke — and the people who failed to
protect her. Over one night you gather evidence, play through Amrutha's memories, break Kiran's
story, and face what is waiting in the dining room.

> **Project status: complete and playable from the title screen to all five endings.**
> Everything is original: story, dialogue, clues, puzzle logic, audio and visuals. There was no
> external story file to adapt, so the story was written for this project (see
> [`docs/STORY_ANALYSIS.md`](docs/STORY_ANALYSIS.md)).
> All 3D art is built in code from Godot primitives and every sound is a generated WAV; there are
> no downloaded art, audio or font assets.

**Content note:** the story deals with grief, bullying, online harassment, a non-consensual
recording (handled respectfully — the recording is never shown, played or described), and
psychological horror with scripted character deaths. A full playthrough takes roughly 30–45
minutes.

**Something it teaches:** hidden in the resort are **Amrutha's Red File** — a red folder and five
red cards in which she wrote down what anyone can do if someone shares or threatens to share
their picture or video without consent. The same five steps, helplines and bystander advice are
always available in the game's **FIND HELP** page (from the title screen, the pause menu, the
ending screen, or the notebook's *Find Help* tab) — whether or not you find a single card. See
[The Red File and FIND HELP](#the-red-file-and-find-help-the-real-world-lesson).

---

## 1. Open and run

You need **Godot 4.8** (standard build, not .NET). On this machine it lives at
`/Users/srushtihingmire/Desktop/Godot.app`.

### From the Godot editor

1. Open Godot. On the Project Manager, click **Import**.
2. Browse to `birthday/rudra/project.godot` and click **Import & Edit**.
3. Wait for the first import to finish (a few seconds; it builds `.godot/`).
4. Press **F5** (or the ▶ Play button, top-right). The game starts on the title screen.

The main scene is `scenes/main/main.tscn`. It contains one node with one script
(`scripts/main/game_root.gd`), which calls `Game.boot(self)`. Everything else — UI, 3D worlds,
player, audio — is created in code by the autoloads, so the editor scene tree looks intentionally
almost empty.

### From the terminal

```bash
cd /Users/srushtihingmire/Desktop/birthday
"$HOME/Desktop/Godot.app/Contents/MacOS/Godot" --path rudra
```

Quick headless smoke test (boots, plays ~60 frames, exits; prints only the Godot banner):

```bash
"$HOME/Desktop/Godot.app/Contents/MacOS/Godot" --headless --path rudra --quit-after 60
```

### Where your save lives

The checkpoint and ending profile are two JSON files under Godot's user data folder:

```text
~/Library/Application Support/Godot/app_userdata/RUDRA — The Last Lamp/
    rudra_save.json      ← the single checkpoint slot (CONTINUE reads this)
    rudra_profile.json   ← endings discovered across all playthroughs (N / 5)
```

Deleting both files resets the game completely. Deleting only `rudra_save.json` removes CONTINUE
but keeps your endings list.

### Share it with a Linux user (export a build)

A ready-to-send Linux build is already in `build/linux/`:

```text
build/linux/
├── RUDRA-The-Last-Lamp-Linux-x86_64.tar.gz   ← send this one (~30 MB)
│     RUDRA-The-Last-Lamp-Linux-x86_64/
│       ├── rudra-the-last-lamp.x86_64        the single-file game (~73 MB, embedded PCK)
│       ├── run-opengl.sh                     fallback launcher (OpenGL / Compatibility renderer)
│       └── README-LINUX.txt                  how to run it, requirements, troubleshooting
├── rudra-the-last-lamp.x86_64                the same executable, unarchived
├── run-opengl.sh
└── README-LINUX.txt
```

On the Linux machine (64-bit x86_64 desktop with a Vulkan driver):

```bash
tar -xzf RUDRA-The-Last-Lamp-Linux-x86_64.tar.gz
cd RUDRA-The-Last-Lamp-Linux-x86_64
chmod +x rudra-the-last-lamp.x86_64 run-opengl.sh
./rudra-the-last-lamp.x86_64
# if that shows a black window or closes when you press NEW CASE / CONTINUE:
./run-opengl.sh
```

No install or internet is needed, and saves live in
`~/.local/share/godot/app_userdata/RUDRA — The Last Lamp/`. `run-opengl.sh` is the same game with
`--rendering-method gl_compatibility --rendering-driver opengl3` (simpler lighting, fully
playable); it is the fallback for machines without a real Vulkan GPU. `README-LINUX.txt` covers
this and the other common issues.

The preset is `export_presets.cfg` (platform Linux, x86_64, embedded PCK, excludes `tests/*`,
`docs/*`, `README.md` and `*.md`). The first export needs the Linux templates in
`~/Library/Application Support/Godot/export_templates/4.8.stable/` (`linux_release.x86_64`,
`linux_debug.x86_64` and `version.txt`; they come from the official
`Godot_v4.8-stable_export_templates.tpz` and are already installed on this machine). Re-export
after any change and rebuild the archive:

```bash
GODOT="$HOME/Desktop/Godot.app/Contents/MacOS/Godot"
cd /Users/srushtihingmire/Desktop/birthday
"$GODOT" --headless --path rudra --export-release "Linux" build/linux/rudra-the-last-lamp.x86_64

# Rebuild the archive (keep the executable bits on the game and the launcher)
STAGE="$(mktemp -d)"
mkdir -p "$STAGE/RUDRA-The-Last-Lamp-Linux-x86_64"
cp rudra/build/linux/rudra-the-last-lamp.x86_64 rudra/build/linux/run-opengl.sh \
   rudra/build/linux/README-LINUX.txt "$STAGE/RUDRA-The-Last-Lamp-Linux-x86_64/"
chmod +x "$STAGE/RUDRA-The-Last-Lamp-Linux-x86_64/rudra-the-last-lamp.x86_64" \
         "$STAGE/RUDRA-The-Last-Lamp-Linux-x86_64/run-opengl.sh"
COPYFILE_DISABLE=1 tar -czf rudra/build/linux/RUDRA-The-Last-Lamp-Linux-x86_64.tar.gz \
   -C "$STAGE" RUDRA-The-Last-Lamp-Linux-x86_64
rm -rf "$STAGE"
```

**How the build was checked.** The Mac can't run a Linux ELF directly, so the release was tested
in a real **Debian 12 x86_64 container** under Docker Desktop (x86_64 emulation on this M-series
Mac, virtual display, no sound card, **no real GPU** — Vulkan and OpenGL are Mesa's software
rasterisers):

- Headless boot on Linux: exit 0, clean log.
- Forward+ (the default, Vulkan): the title screen and the Find Help page render and respond to
  the mouse, but pressing NEW CASE segfaults inside Mesa's software Vulkan driver (`llvmpipe`).
  That is a software-Vulkan/emulation crash, not a script error; it has not been seen or ruled
  out on a real Vulkan GPU (none is available here).
- `run-opengl.sh` (Compatibility, OpenGL on Mesa): title → NEW CASE → the 3D resort, HUD and intro
  dialogue all render, no crash and no script errors. This is the verified path on a machine
  without a real GPU (slow in software, fast on real hardware).
- `--rendering-method mobile --rendering-driver vulkan`: also reached the 3D resort under
  software Vulkan; offered in `README-LINUX.txt` as a second fallback.

Also: the export finishes with exit 0, the embedded PCK is found at the end of the executable, no
test or doc files are inside it, and booting the same code natively (macOS Godot with
`--headless`) is clean. All gameplay code is the code the tests below run against.

---

## 2. Controls

| Input | Action |
| --- | --- |
| **Mouse** | Look around |
| **W A S D** | Walk |
| **Shift** | Run (forward only) |
| **Ctrl** (hold) | Crouch and move quietly |
| **F** | Toggle flashlight |
| **E** | Interact with what the crosshair is on / advance dialogue |
| **Tab** | Open or close the notebook while playing (not mid-dialogue); the **Find Help** tab is always inside it |
| **Esc** | Pause menu; also closes the notebook or pause menu. The pause menu has **Find Help (real-world support)** |
| **E / Space / Enter / Left click** | Advance dialogue (first press finishes the typewriter line, next press moves on) |

In menus and dialogue choices the mouse cursor appears automatically; during play it is captured.

---

## 3. How the game plays

- **Title screen:** `NEW CASE` (fresh run), `CONTINUE — from checkpoint` (only when a checkpoint
  exists), `FIND HELP — real-world support` (opens the Find Help page without starting the case)
  and `QUIT`. The bottom line shows `Endings discovered: N / 5`.
- **One night, seven chapters.** Chapter 1 opens with a short narration crawl; every chapter has a
  time card, an objective, and (chapters 2–6) an incoming phone call from Ashwin. The objective panel sits top-left; it always tells you
  what to do next.
- **Interaction:** walk up to anything with a floating gold marker and press **E** when the
  prompt (bottom-centre) appears. When you are looking at something usable the crosshair turns
  gold and grows slightly.
- **Clues:** picking something up pops a "NEW CLUE" card top-right, plays a chime and files it in
  your notebook. There are **28 clues**: 17 main-story clues and 11 optional ones. Six of the new
  ones are the **Red File** — the folder and its five hidden cards (see below).
- **Notebook (Tab):** six tabs —
  - **Clues** — every clue with its full text.
  - **Timeline** — the clues that carry a date, in chronological order.
  - **Deductions** — two logic puzzles. Once you have all the evidence each one needs, pick the
    conclusion the evidence proves and press *Confirm Deduction*. A wrong answer is only
    rejected with a hint; nothing bad happens and you can try again.
  - **People** — the case's cast, with names and notes unlocking as you learn who they are.
  - **Memories** — the four memories (three required, one optional) and whether you've remembered
    them.
  - **Find Help** — the real-world lesson: five steps to take if someone shares or threatens to
    share your picture or video without consent, who to tell, helplines and what bystanders
    should do. It is always there, from the very first minute, and counts how many Red File cards
    you have read in the resort.
- **Choices:** conversations with Kiran and the final confrontation use a menu of buttons.
  Locked options are greyed out and tell you what you are missing.
- **Atmosphere:** lamps flicker like tired wiring, music and ambience change with the chapter,
  a chime plays when a clue is filed, and the final confrontation blacks the resort out.
  `GameState.threat` (0–100) drives the red vignette and the heartbeat when raised; the
  confrontation forces a pounding heartbeat. There is no health bar; nothing kills you at random.
- **Checkpoints:** RUDRA autosaves at the start of every chapter and after talking, inspecting,
  finishing a memory, the confession and entering the final confrontation. The pause menu also
  has **Save Game (checkpoint)**. `CONTINUE` restores the last checkpoint. During normal play a
  death offers *Try Again from Checkpoint* and reloads the last checkpoint, with everything you had
  when it was written (usually the start of the current chapter). In the final confrontation, retrying puts you back at the first
  question of the confrontation with the state from just before it began.

### The Red File and FIND HELP (the real-world lesson)

The horror in RUDRA is about what happened to Amrutha — and what she wished someone had told her.
In the story, Amrutha wrote a **Red File** for the juniors at her college's legal-aid cell: a red
folder holding five red cards, each one a step to take when someone shares, records or threatens
to share your picture or video without consent. After she died, her father put one card in every
room where someone had stayed silent. Ashwin's chapter-2 call mentions the red cards, and the
objective panel nudges you towards them.

The game teaches the lesson in two layers:

1. **Always available — FIND HELP.** The notebook's **Find Help** tab (and the **Find Help**
   buttons on the title screen, pause menu and ending screen) opens a page that every player can
   read from the first minute, with or without a single clue. It contains the full five steps,
   the bystander advice and the helplines below.
2. **Found in the world — the folder and the five cards.** Finding them is optional (they are
   one main clue, *The Red File*, plus five optional clues), rewards exploration with a short
   human note on the back of each card, and reading all five arouses the one moment of suspense
   built around the lesson: the lamps dip and Amrutha whispers. Finding and reading them all is
   also required for the **Secret Ending**'s "Every red card read" line.

| Step | What to do | Where the card is hidden |
| --- | --- | --- |
| **1 · Keep the proof** | Don't delete the post, chat or video. Screenshot the post, profile, URL, date/time and every message. Don't edit the pictures. Keep copies in two places. Give the originals to the police, not to the person who shared them. | Ashwin's desk (Ashwin's room) |
| **2 · Report it — in the app and to the police** | Use the platform's report button and block the account. Then report it to the police: in India, **cybercrime.gov.in** or **1930**. You don't need money, a lawyer or your college's permission, and you can report anonymously. | Beside Praveen's recorder (Praveen's room) |
| **3 · Tell someone you trust** | Tell a friend, parent, teacher, counsellor or warden. Ask them to stay with you while you report and to keep a copy of your evidence. Telling is not weakness; the shame belongs to whoever shared it. | Kishore's dresser (Kishore's room) |
| **4 · Don't pay. Don't meet them alone. Don't reply alone.** | If someone threatens to share more unless you pay, meet them or keep quiet: screenshot the threats, stop replying, report the account, and call the police. Paying or sending more rarely ends it. Never meet a blackmailer alone. | Beside the office phone (staff room, chapter 4+) |
| **5 · Stop it spreading — and get help** | You still have rights. In India, recording or sharing someone's private picture or video without their consent can be a crime (Information Technology Act; Bharatiya Nyaya Sanhita), and colleges have a duty to act on complaints. For intimate images, **StopNCII.org** (18+) and **Take It Down** (under 18, `takeitdown.ncmec.org`) make a digital fingerprint on your own device so participating apps and websites can block reposts — the picture never leaves your phone. | Under the brass lamp on the reception counter |

The **folder itself** (*The Red File*, a main clue) lies on the old staff table in the staff
room, which opens in chapter 4. There are no dead ends here: every card can be collected up to
the moment you tell Kiran "It's time" in chapter 5, and the fifth card you read triggers the
whisper beat wherever you are.

**Helplines listed in Find Help (India):**

| Number / site | What it is |
| --- | --- |
| **112** | Emergency — police, fire, ambulance |
| **1930** | National cyber crime helpline |
| **cybercrime.gov.in** | National Cyber Crime Reporting Portal (anonymous reporting is available) |
| **181** | Women's helpline |
| **1098** | Childline (under 18) |
| **15100** | Free legal aid — National Legal Services Authority (NALSA) |
| **14416** | Mental-health support — Tele-MANAS (24×7) |

**If someone you know is targeted:** don't forward the picture or video; don't laugh, react or
ask for the link. Tell the person you believe them, help them save evidence and help them
report. Students can approach their college's Internal Complaints Committee (ICC) for
sexual-harassment complaints, or the student grievance cell for others. Staying silent makes you
part of the audience — that is the lesson Amrutha's father left in every room.

> **Please note:** the Find Help page and the Red File cards are **general information, not legal
> advice**. Helplines, laws and websites can change — check official websites. Outside India,
> call your local emergency number and use the platform's reporting tools.

### Camera

Your flashlight starts on. The building is dark on purpose — look at the gold markers. All rooms
are on one floor:

```text
                         north rooms (behind the corridor)
   ┌────────┬────────┬────────┬──────────┬──────────────┐
   │Ashwin  │Praveen │Kishore │ Bathroom │  Staff room  │   z = -12 … -5.5
   ├────────┴────────┴────────┴──────────┴──────────────┤
   │                corridor                             │   z = -5.5 … -3
   ├───────────────────────────┬─────────────────────────┤
   │  LOBBY (reception desk)   │   DINING ROOM           │   z = -3 … 6
   └───────────┬───────────────┴────────────┬────────────┘
        forecourt (entrance)          pool deck + pool            shore bench far west
                                                                            │
                                                                       sea (south)
```

---

## 4. Walkthrough — spoilers

The game tells you what to do in the objective panel, so use this section only if you are stuck
or want to make sure you don't miss anything for the **Secret Ending**.

### Chapter 1 — The Arrival (11:42 PM)

| Do | Where | Clue |
| --- | --- | --- |
| Talk to Ashwin | Lobby, at the reception desk | **Ashwin's Account** |
| Read the guest register | Reception desk | **Reception Register** |

Both are required. The chapter advances as soon as you have both.

### Chapter 2 — The Haunted Resort (12:09 AM)

Required (all six advance the chapter):

| Do | Where | Clue |
| --- | --- | --- |
| Talk to Kishore | Kishore's room | **Kishore's Account** |
| Talk to Praveen | Praveen's room | **Praveen's Account** |
| Play the voice recorder | Praveen's room (desk) | **Praveen's Voice Recorder** |
| Check Praveen's camera | Praveen's room (desk) | **Camera Still — 01:07 AM** |
| Read the note by the covered mirror | Bathroom (fourth door along the corridor, before the staff room) | **Note Taped to the Mirror** |
| Inspect the bathtub | Bathroom | **Silver Hairpin** |

Optional in this chapter (available until the finale, but the pool one is easiest now):

| Do | Where | Clue / reward |
| --- | --- | --- |
| Read Ashwin's notes | Ashwin's room (desk) | **Ashwin's Research Notes** (optional) |
| Read the red card on Ashwin's desk | Ashwin's room (other side of the desk from his notes) | **Red Card 1 — Keep the Proof** (optional) |
| Read the red card beside the recorder | Praveen's room (right edge of the desk) | **Red Card 2 — Report It** (optional) |
| Read the red card on the dresser | Kishore's room (on the dresser) | **Red Card 3 — Tell Someone You Trust** (optional) |
| Read the red card under the brass lamp | Lobby, reception counter (next to the lamp that starts Memory I) | **Red Card 5 — Stop It Spreading** (optional) |
| Read the pool safety notice | Pool deck corner by the gate, east of the forecourt | **Pool Safety Notice** (optional) |
| Take the skimmer pole | Far side of the pool deck | **Kishore's Drowned Phone** (optional) |

(The fourth card is in the staff room and can only be read from chapter 4; the folder is there
too. See chapter 4 below. None of the Red File items is required to advance a chapter.)

Two deadly objects are in this chapter. **Do not pull the cloth from the mirror** until you have
read the note beside it — and even then, pulling it is fatal (*Behind the Cloth*). **Never walk
on the pool cover**: it is rotten and drops you into the water (*The Cover Gives Way*). Walk
around the pool on the deck and use the skimmer pole instead.

### Chapter 3 — Amrutha's Memories (12:47 AM)

Three playable memories, in order. Each starts automatically when you interact with its anchor.

1. **Memory I — The Lamp.** Touch the old brass lamp on the reception counter.
   Inside: sit with Appa → look at the lamp → look at little Amrutha's notebook.
   Rewards **Memory: A Lamp in the Dark** (the `lamp_lesson` clue — this is what lets you calm
   Amrutha in the finale).
2. **Memory II — The Moot Court.** Touch the framed college photograph on the corridor wall
   (behind the lobby, left of the rooms). Inside: talk to Nandu → read Kiran's case notes →
   practise Appa's closing line at the podium. Reward **Kiran's Jealousy**.
3. **Memory III — The Recording.** Check Praveen's camera on his desk again. Inside: walk into
   the classroom through the door at the back (a cutscene plays as you approach the door) → look
   at who is holding the phone in the doorway → read the group message on the corridor wall →
   read the complaint on the desk inside the classroom. Rewards **The Phone at the Door**,
   **Class Group Message** and **Dismissed Grievance**.

Returning from Memory III moves you to chapter 4.

### Chapter 4 — The Betrayal (1:26 AM)

The staff room (east end of the north corridor) is now unlocked.

| Do | Where | Clue |
| --- | --- | --- |
| Play the office phone's messages | Staff room, desk | **Kiran's Voice Note** (required) |
| Read the letter on the letterhead | Staff room, desk | **Cease-and-Desist Letter** (required) |
| Search the old coat | Staff room, coat stand | **Nandu's Unsent Letter** (optional, hidden) |
| Read the red folder | Staff room, old table | **The Red File** (main clue; the fifth Red File item the Secret Ending needs) |
| Read the red card beside the office phone | Staff room, left edge of the desk | **Red Card 4 — Don't Pay. Don't Meet. Don't Reply Alone.** (optional) |
| Sit on the shore bench | Far west on the beach behind the resort | Optional memory **The Last Letter** → **Parandhamaiah's Last Letter** (optional, hidden) |

Both required clues advance you to chapter 5. The Red File folder and Card 4 are optional
reading; they can also be collected in chapter 5 before you tell Kiran "It's time".

**The whisper beat:** the moment you collect the fifth Red File card (in any order), every lamp
in the resort dips, a low apparition sting plays and Amrutha whispers: *"He put one in every room
where someone stayed silent. Read them where people can hear."* The Red File is then marked
complete. It is only a scare: you stay exactly where you are, in the same chapter, with
everything you were carrying.

**Optional memory IV — The Last Letter** can be played in chapter 4 or 5 (the bench stops
working once you remember it). It is the only way to get Appa's last letter, which unlocks one
answer at the final question and is required for the Secret Ending.

If you already have Kiran's Voice Note, you can solve *Who Recorded and Shared It* in the
notebook right now.

### Chapter 5 — The Investigation (2:14 AM)

Kiran has arrived and sits in the dining room.

1. **Talk to Kiran** (dining room, east of the lobby). Opening conversation, then her hub menu:
   *Where were you…*, *Why did you come back…* (flavour), *Play the voice message…* and *Show her
   the letter…* (each can be presented once; extra dialogue), *Confront her…* (needs the deduction
   below), *Step back for now*.
2. **Prove the deductions** in the notebook's *Deductions* tab:
   - *Why Kiran Hated Her* — needs **Kiran's Jealousy** (Memory II) and **Class Group Message**
     (Memory III). The evidence proves: **"Kiran resented Amrutha because Nandu cared for her,
     and turned that jealousy into a public humiliation."**
   - *Who Recorded and Shared It* — needs **The Phone at the Door**, **Class Group Message** (both
     Memory III) and **Kiran's Voice Note** (staff room). The evidence proves: **"Kiran recorded
     Amrutha without consent, shared the recording, and threatened her to keep quiet."**
3. **Confront Kiran** in her hub now that *Who Recorded and Shared It* is proven. She confesses
   and you receive **Kiran's Confession**.
4. **Optional while Kiran is still here:** with the confession in hand, read the notebook lying
   beside her on the dining table → **Kiran's Margin Note** (optional, hidden). You can also still
   visit the shore bench for Memory IV and pick up any optional clues you missed, or use *Not yet*
   when you talk to Kiran.
5. **Talk to Kiran again** → *"It's time. Whatever is waiting in this dining room, we face it
   now."* This starts chapter 6. (**Not yet** returns to exploring.)

### Chapter 6 — The Confrontation (2:58 AM)

Ashwin calls. The lights go out, Amrutha appears at the end of the dining table, and you answer
three questions. This is a test of what you understood, not a fight.

**Question 1 — "Name who did this to you, Amrutha."**

| Answer | Result |
| --- | --- |
| **Kiran. She recorded Amrutha without consent, shared it, and threatened her to stay quiet.** | Works if you have proven *Who Recorded and Shared It* and Kiran confessed. Continue to question 2. (Without proof she rejects it and asks again.) |
| Nandu / The college / Amrutha herself | **BAD ENDING — The Wrong Name.** |

**Question 2 — "They said it was a joke. They said you were too much. What do you say?"**

| Answer | Result |
| --- | --- |
| **"A lamp does not stop being a lamp because someone calls it dark. It only stops when it stops burning for itself."** | Unlocked by the lamp lesson from Memory I. Calms Amrutha. Continue to question 3. |
| "It was wrong. It was a crime. What they did to you was never a joke." | She listens, but it is not enough; she asks again. No penalty. |
| "Leave this place. Now." | With the lamp lesson: she rebukes you and asks again. Without the lamp lesson: **death — A Lamp Does Not Fight the Dark** (not reachable in normal play because Memory I is mandatory). |
| "She's yours, Amrutha. Take her." | **BAD ENDING — The Fire Takes the House.** |
| Lower the flashlight… and let her come. | **BAD ENDING — The Quiet Below.** |

**Question 3 — "Tell her what she wanted to hear."**

| Answer | Available when | Result |
| --- | --- | --- |
| **Read Nandu's unsent letter aloud** | You found Nandu's coat in the staff room | With Amrutha calmed: **True Ending** (and the only route to the Secret Ending). Without calming her: *The Fire Takes the House*. |
| **Tell her about Appa's last letter** | You played the optional Memory IV | With Amrutha calmed: **True Ending**. Without calming her: *The Fire Takes the House*. |
| **Say her name, kindly** | Always | With Amrutha calmed: **True Ending**. Without calming her: *The Fire Takes the House*. |

---

## 5. Endings

There are five endings. The game picks the highest-priority ending whose conditions you meet.
The ending screen shows your discovered count, your stats (clues, optional clues, deductions,
memories) and buttons:

- **Every ending:** **Find Help** (opens the real-world support page on top of the ending screen).
- **Bad endings:** *Return to the Dining Room (try again)* — restores the state from just before
  the confrontation and replays the short opening, so you can try other answers — and
  *Return to Title*.
- **Good endings:** *Play Again* (a fresh case from chapter 1, keeping your endings list) and
  *Return to Title*.

| Type | Title | How to earn it |
| --- | --- | --- |
| **SECRET ENDING** | **The Last Lamp** | Everything below plus every optional item: both deductions proven, all four memories, all eleven optional clues (including the five **Red File cards**), **The Red File** folder read, and you read Nandu's unsent letter at question 3 after calming Amrutha with the lamp lesson. The ending's subtitle sums it up: *"Every memory remembered. Every red card read. Every hidden thing returned."* |
| **TRUE ENDING** | **What the Sea Remembers** | Name Kiran with proof, calm Amrutha with the lamp lesson, then give any kind answer at question 3 (her name, Nandu's letter or Appa's last letter). Needs both required deductions (for proof and the notebook), the three required memories and `lamp_lesson` by design of the story; with only the main path you will get this ending. |
| **BAD ENDING** | **The Fire Takes the House** | Reach question 3 without ever calming Amrutha, or tell her to take Kiran at question 2. |
| **BAD ENDING** | **The Wrong Name** | Name Nandu, the college or Amrutha at question 1. |
| **BAD ENDING** | **The Quiet Below** | Lower the flashlight and let her come at question 2. |

All five can be seen in a single evening thanks to *Return to the Dining Room* and the profile
that remembers endings across runs. The stats line on the ending screen tells you exactly how
close you were to the Secret Ending (e.g. `Optional clues 4 / 11`).

### Secret Ending checklist

- [ ] Three required memories — Memory I (lamp), II (photograph), III (camera again)
- [ ] Optional Memory IV — the shore bench (chapter 4 or 5)
- [ ] Both deductions proven — *Why Kiran Hated Her* and *Who Recorded and Shared It*
- [ ] Kiran confessed (chapter 5)
- [ ] Main clue: **The Red File** — old staff table in the staff room (chapters 4–5)
- [ ] Optional clue: **Red Card 1 — Keep the Proof** — Ashwin's desk
- [ ] Optional clue: **Red Card 2 — Report It** — beside Praveen's recorder
- [ ] Optional clue: **Red Card 3 — Tell Someone You Trust** — Kishore's dresser
- [ ] Optional clue: **Red Card 4 — Don't Pay. Don't Meet. Don't Reply Alone.** — staff room desk, beside the office phone (chapters 4–5)
- [ ] Optional clue: **Red Card 5 — Stop It Spreading** — under the brass lamp on reception
- [ ] Optional clue: **Ashwin's Research Notes** — Ashwin's room desk
- [ ] Optional clue: **Pool Safety Notice** — pool gate
- [ ] Optional clue: **Kishore's Drowned Phone** — skimmer pole on the far pool deck
- [ ] Optional clue: **Kiran's Margin Note** — dining table, only after Kiran confesses
- [ ] Optional clue: **Nandu's Unsent Letter** — old coat in the staff room (chapters 4–6)
- [ ] Optional clue: **Parandhamaiah's Last Letter** — from Memory IV
- [ ] Finale: name Kiran → answer with the lamp lesson → read Nandu's unsent letter aloud

(The optional cards are not needed for the True Ending — only the Secret Ending asks for them,
so every player still meets the lesson through **Find Help**.)

---

## 6. Deaths and fairness

Every death is scripted, intentional and explained. A clue found before the dangerous act tells
you why it is dangerous, and the death screen names that clue and gives a hint.

| Death | Trigger | The warning you could have found | On retry |
| --- | --- | --- | --- |
| **Behind the Cloth** | Pulling the cloth off the bathroom mirror (chapter 2+) | *Note Taped to the Mirror*: "I covered the mirror so she wouldn't have to look at herself. If you care at all, leave it covered. — P." | Load the chapter checkpoint and return to the lobby |
| **The Cover Gives Way** | Stepping onto the pool cover | *Pool Safety Notice*: "DANGER — ROTTEN COVER. Do not step onto the pool cover. Use the skimmer pole." | Load the chapter checkpoint and return to the lobby |
| **A Lamp Does Not Fight the Dark** | Final confrontation: choose "Leave this place. Now." without having learned the lamp lesson | *Memory: A Lamp in the Dark* from Memory I | Restore the pre-confrontation state, replay the short opening and return to question 1 |

There are no invisible timers, no random numbers and no death while reading. Walking into the
pool water is blocked by the deck; only the cover itself is fatal.

---

## 7. Tests

Three automated suites live in `tests/`. They are ordinary Godot scenes; run them from the
`birthday` folder with the headless Godot binary.

```bash
cd /Users/srushtihingmire/Desktop/birthday
GODOT="$HOME/Desktop/Godot.app/Contents/MacOS/Godot"

# 1. Logic tests: data integrity, the Red File + Find Help data, state, saves, requirement
#    tokens, every ending scenario, death hints. Does not touch your save.
#    Expected: "== 1010 checks, 0 failures ==".
"$GODOT" --headless --path rudra res://tests/test_logic.tscn

# 2. End-to-end playthrough through the real game (title → new case → all clues including the
#    Red File and its five cards → the Find Help tab → chapter 5 → secret ending → Play Again).
#    Expected: "== 186 checks, 0 failures ==" and exit code 0.
"$GODOT" --headless --path rudra res://tests/test_playthrough.tscn

# 3. Finale / endings scenarios (one per run). Expected: 70, 45 and 61 checks, 0 failures.
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=wrong_then_true
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=force_death_retry
"$GODOT" --headless --path rudra res://tests/test_endings.tscn -- --scenario=wait_take_surrender
```

Notes:

- The playthrough and ending suites drive the real UI: they press the same buttons a player
  would, and they back up your `rudra_save.json` / `rudra_profile.json` before starting and
  restore them when finished. They take from under a minute to a few minutes because dialogue,
  fades and chapter cards play in real time (the tests set `Engine.time_scale = 3`).
- Each script sets its exit code: `0` on success, `1` on a failed check, `2` if its watchdog
  fires. Grep the output for `PASSED` / `FAILED` / `FAIL`.
- Godot prints `ERROR: Pages in use exist at exit…` and `WARNING: … instances were leaked at
  exit` after `get_tree().quit()`. Those are allocator-cleanup messages on shutdown, not test
  failures; all suites still exit 0.
- `tests/test_playthrough.gd` and `tests/test_endings.gd` have a `TRACE` constant at the top;
  set it to `true` to print every dialogue line and choice the driver makes when debugging.
- A crashed test run can leave a fresh checkpoint in the user data folder. Delete
  `rudra_save.json` there if the title screen unexpectedly offers CONTINUE afterwards.

---

## 8. Project layout

```text
rudra/
├── project.godot                  Godot 4.8 project; main scene, autoloads, 1280×720, Forward+
├── export_presets.cfg             Linux x86_64 export preset (single-file release build)
├── build/linux/                   Exported Linux build + archive + README-LINUX.txt (git-ignored)
├── scenes/main/main.tscn          Boot scene: one Node with game_root.gd
├── scripts/
│   ├── main/game_root.gd          _ready() → Game.boot(self)
│   ├── story/
│   │   ├── event_bus.gd           Autoload: signal hub
│   │   ├── content_db.gd          Autoload: read-only access to all story data
│   │   ├── game_state.gd          Autoload: clues, flags, deductions, chapter, threat
│   │   ├── save_system.gd         Autoload: checkpoint + endings profile (JSON in user://)
│   │   └── game.gd                Autoload: the director (chapters, dialogue, memories, finale)
│   ├── audio/audio_director.gd    Autoload: music, ambience, SFX, heartbeat
│   ├── player/player.gd           First-person CharacterBody3D controller
│   ├── world/                     Procedural Nilaya Sands resort (+ interactables, doors, lights)
│   ├── memories/memory_world.gd   Procedural memory vignettes (Memories I–IV)
│   └── ui/ui_manager.gd           Procedural UI: HUD, dialogue, choices, notebook, menus
├── data/
│   ├── content_data.gd            Clues, characters, memories, deductions, deaths, endings
│   └── dialogue_data.gd           Every spoken and narrated line, by dialogue id
├── assets/
│   ├── audio/*.wav                Generated placeholder music, ambience and effects
│   └── shaders/vignette.gdshader  Threat vignette
├── tests/                         test_logic, test_playthrough, test_endings (+ .tscn scenes)
└── docs/
    ├── ARCHITECTURE.md            How each system works and how the pieces fit
    ├── STORY_ANALYSIS.md          Story bible: cast, chapters, clues, endings, fairness rules
    └── BEGINNER_GUIDE.md          A guided tour for someone new to Godot and to this code
```

The scripts, data files and tests add up to roughly 8,200 lines of GDScript (about 6,500 of
which are the game itself). The data files hold all of the story text and rules, so story edits
rarely need a code change; the Find Help page's text lives in `data/content_data.gd` too
(`HELP_INTRO`, `HELP_STEPS`, `HELP_NUMBERS`, `HELP_BYSTANDERS`, `HELP_NOTE`).

---

## 9. Good to know

- **Visuals and audio are placeholders with a purpose.** Everything 3D is built from primitives
  and flat colours, and the WAVs are synthesized tones. That keeps the project self-contained
  and makes it easy to replace later with models, textures and recorded sound — the game logic
  never references a specific asset.
- **One save slot.** The profile file keeps the endings list, so `Play Again` starts a clean case
  while the title screen still shows how many endings you have found.
- **Resetting:** quit the game, delete the two JSON files listed in section 1, and relaunch.
- **A note on the real-world help:** the Find Help page and the Red File cards are written as
  general information for readers in India (with a pointer to local emergency numbers and
  platform tools elsewhere), not legal advice. If you edit them, check the helpline numbers,
  websites and law references against official sources and update `tests/test_logic.gd` if the
  list of numbers changes.
- **Window size:** 1280×720 internal resolution, stretched to fit the window. The game is
  mouse-and-keyboard only.
- **Engine:** Godot 4.8.stable, Forward+ renderer. The tests run with `--headless`.
