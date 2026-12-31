# Story Bible — RUDRA, Case 07: The Last Lamp

This document is the canon reference for the story as it exists in `data/content_data.gd` and
`data/dialogue_data.gd`. It also records the design rules that keep the horror fair and the
subject matter respectful.

> **Where the story came from.** The original brief named the characters (Rudra, Amrutha,
> Parandhamaiah, Kiran, Nandu, the three friends at a remote seaside resort) and the shape of
> the case: a mentalist investigates a haunting, uncovers the betrayal behind Amrutha's death,
> and must prevent her from killing Kiran. No story text file was attached to the workspace, so
> the plot, the script, the resort (Nilaya Sands), the clues and all endings were written for
> this project and then reviewed as a whole. Nothing here is copied from *Fears to Fathom* or any
> other game. If you edit the data files, update this document to match.

---

## 1. Premise

Four years ago Amrutha Parandhamaiah, a Nilaya Law College student, was secretly recorded by
someone she trusted, the clip was shared around her class as a joke, and her written complaint
was dismissed. She died soon after. Her father, Parandhamaiah, had worked nights at the seaside
resort **Nilaya Sands** for twenty-two years so she could study law; he kept a brass lamp on the
reception desk and told her what a lamp is for.

Tonight three of her former classmates — Ashwin, Kishore and Praveen — have come back to the
resort for a reunion and are being haunted. Ashwin calls Rudra, a mentalist and investigator.
Over one night Rudra collects what the house has kept, remembers what Amrutha remembered, breaks
Kiran's version of events, and faces Amrutha in the dining room with the only thing that can
reach her: the truth spoken with kindness.

## 2. Cast

| Character | Role in the case | What they did / what they carry |
| --- | --- | --- |
| **Rudra** | Player character. Mentalist and investigator. | Notices what people tidy away. Works alone. Does not believe in ghosts — which is not the same as not believing what he sees. |
| **Ashwin** | Amrutha's former classmate; organises the reunion; calls Rudra. | Four years ago he and the other two were asked for statements about the recording; all three statements went missing and no inquiry was held. He has been trying to find them ever since. |
| **Kishore** | Amrutha's former classmate. | Forwarded the recording when he was nineteen. Has not slept in two days. Says he heard a girl crying behind the sealed staff-room door. |
| **Praveen** | Amrutha's former classmate. | Kept the recorder running and the camera on its tripod. Covered the bathroom mirror and left a note asking that it stay covered. Kept the staff-room key until Rudra asked for it. |
| **Amrutha Parandhamaiah** | The girl behind the haunting; the centre of the case. | Wanted to become a lawyer. Loved her father. Recorded without consent, mocked, dismissed by the college, dead four years. She appears first as a shape in photographs, a voice on tape, the cold at the mirror — and finally at the head of the dining table. She wanted to be a lamp, not a fire. |
| **Parandhamaiah ("Appa")** | Amrutha's father, night staff at Nilaya Sands for twenty-two years. | Taught her that a lamp does not stop being a lamp because someone calls it dark; that whatever they take from you, they cannot take what you do with it. His last letter to her was never opened. |
| **Kiran** | Amrutha's closest friend, now an advocate. The culprit. | Jealous of the way Nandu looked at Amrutha. She held the phone at the classroom door, shared the recording, called it a joke, and threatened worse if Amrutha told the dean. Now she has sent a cease-and-desist letter to seal the staff room. |
| **Nandu** | Amrutha's friend and classmate; the person Kiran loved. | He chose Amrutha. He was going to tell her the day after the fest. He never got the chance, and he never appears in person — only in Memory II and in the letter left in his coat. |
| **Nilaya Sands** | The resort; the scene of the present night. | A lobby with a reception desk and the old brass lamp, a dining room, five north rooms (Ashwin's, Praveen's, Kishore's, the bathroom and the sealed staff room), a pool with a rotten cover, and a beach with a bench facing the sea. |

## 3. Theme and emotional arc

```text
Surface mystery       Three friends are haunted at a seaside resort.
        ↓
First reinterpretation  The haunting has a human story behind it.
        ↓
Deeper mystery        Amrutha was betrayed by her closest friend.
        ↓
Investigation         Documents, transcripts and memories prove Kiran did it — and why.
        ↓
Confrontation         Amrutha turns on Kiran. Facts alone cannot stop her.
        ↓
Resolution            Remembering what her father taught her lets Amrutha let go.
```

The three layers, each changing the meaning of the layer before it:

1. **The haunted resort.** Lamps that turn on by themselves, locked doors standing open, a voice
   in the bathroom, a figure in a photograph dated four years ago.
2. **The girl behind the haunting.** A silver hairpin with a brass lamp charm; a guest register
   with "She never checked out"; three playable memories of a girl who wanted to be a lawyer.
3. **The betrayal.** Four years ago Kiran recorded Amrutha, sent the clip around the class group,
   called it a joke, and silenced her when she complained. The haunting is the consequence.

The final confrontation is not a boss fight. It asks three questions: can you name who did it
*with proof*, did you learn what a lamp is for, and can you give her something worth hearing?
Force fails; facts alone fail; kindness informed by the truth is enough.

**The Red File — the lesson inside the horror.** Amrutha will not be only a victim to be
avenged; she is also the law student who wrote a Red File for the juniors at her college's
legal-aid cell. The folder holds five red cards — five concrete things to do if someone shares,
records or threatens to share your picture or video without consent. After her death, her
father, Parandhamaiah, put one card in every room where someone had stayed silent: Ashwin's
room, Praveen's room, Kishore's room, the staff room (where the college's silence lives in
Kiran's voice message) and reception under the brass lamp he kept lit. Finding the cards is
optional and rewarded with a small human note from each silent room plus, on the fifth card, a
suspense beat in which every lamp dips and Amrutha whispers. Independently of the cards, the
notebook's **Find Help** tab always teaches the full five steps, the bystander advice and the
helplines to every player, from the first minute to the ending screen. The lesson is the point;
the cards are how the house makes you go looking for it.

---

## 4. Chapters

`ContentDB.CHAPTERS` holds the time cards. Chapters 1–6 are playable; chapter 7 is the ending
card ("WHAT THE SEA REMEMBERS · THE LAST LAMP · 3:31 AM").

| # | Time | Title | Kicker | Where | Exits when |
| --- | --- | --- | --- | --- | --- |
| 1 | 11:42 PM | THE ARRIVAL | CASE 07 — NILAYA SANDS | Forecourt → lobby | `talked_ashwin` and `guest_register` |
| 2 | 12:09 AM | THE HAUNTED RESORT | ONE HOUR LATER | Lobby, rooms, bathroom, pool (Ashwin calls) | Six required clues (below) |
| 3 | 12:47 AM | AMRUTHA'S MEMORIES | THE LAMP | Resort anchors | `memory_betrayal` |
| 4 | 1:26 AM | THE BETRAYAL | THE RECORDING | Staff room, shore bench (Ashwin calls) | `kiran_voice_note` and `kiran_legal_notice` |
| 5 | 2:14 AM | THE INVESTIGATION | KIRAN | Dining room with Kiran, whole resort (Ashwin calls) | `kiran_confessed` and `ready_for_finale` |
| 6 | 2:58 AM | THE CONFRONTATION | THE NAME | Dining room, the confrontation | A scripted ending (or a retry) |

Every transition fades out, writes a checkpoint, shows the next chapter card, fades in, plays
Ashwin's incoming call (`call_ch2` … `call_ch5`) and updates the objective. Chapter 6 plays
`call_ch6` before the dining-room doors open. The first confrontation plays the full opening
(`finale_intro` + the first question); every retry after a bad ending or a death plays the short
`finale_retry` opening and jumps to the first question.

### Chapter 1 — The Arrival

Rudra arrives at the forecourt. A brief crawl sets the tone. In the lobby Ashwin explains the
disturbances (lights on by themselves, locks open in the morning, a woman humming outside the
bathroom). The reception register contains a non-guest entry — "ROOM 4 — A. PARANDHAMAIAH —
NIGHT STAFF" — and, in another hand, "She never checked out." Ashwin's first call follows.

### Chapter 2 — The Haunted Resort

Kishore (in his room) and Praveen (in his room) give their accounts: Kishore heard a
girl crying behind the staff-room door and his own phone rang from his own number; Praveen's
recorder caught a second voice under the static, saying *"You said you would stay."* Praveen's
desk holds a recorder (EVP) and a camera whose one photograph shows a long-haired figure in the
corridor, timestamped four years ago. The bathroom mirror is covered by a cloth with a note
asking that it stay covered, and a silver hairpin with a brass lamp charm lies in the cold
bathtub water. Outside, the pool has a rotten cover with a safety notice and a skimmer pole.
Ashwin's incoming call adds: *"Amrutha used to leave red cards for the juniors at the legal-aid
cell. If any are still here... read them. She wrote them for whoever came next."* Optional:
Ashwin's research notes, the pool notice, Kishore's drowned phone — and four of the five **Red
File** cards: Card 1 on Ashwin's desk, Card 2 beside Praveen's recorder, Card 3 propped against
the lamp on Kishore's dresser, and Card 5 tucked under the brass lamp on the reception counter.
Each card is a single real-world step (keep the proof; report it; tell someone you trust; don't
pay, meet or reply alone; stop it spreading and get help), with a line on the back from the
person who stayed silent in that room.

### Chapter 3 — Amrutha's Memories

Three memory anchors in the resort open three playable flashbacks:

- **The old brass lamp on the reception counter → Memory I, "The Lamp."** Fifteen years ago, in
  the staff quarters: Appa teaches Amrutha what a lamp is for. *"A lamp does not stop being a
  lamp because someone calls it dark. It only stops when it stops burning for itself."*
- **The framed college photograph in the corridor → Memory II, "The Moot Court."** Four years
  ago at Nilaya Law College: Nandu, Kiran, the moot-court podium — and Kiran's case notes with a
  margin torn by the pen: *"Why is it always her?"*
- **Praveen's camera, looked at again → Memory III, "The Recording."** The night of the fest:
  Kiran in the corridor looking through the doorway at the classroom, her red-thread bracelet on
  the wrist holding the phone. The next morning the group has her message — *"It's not my fault
  she can't take a joke."* — and the college has replied to Amrutha's written complaint: *"No
  explicit content. No policy violation. Advised to avoid drawing further attention."*

There is never any footage, screenshot, sound or description of what was recorded. The story
only shows the people, the message and the aftermath.

Returning from Memory III opens the staff room (chapter 4).

### Chapter 4 — The Betrayal

The staff room at the east end of the corridor holds what Kiran wanted sealed: an old office
phone with a voice message she sent Amrutha four years ago — delete it, or Kiran will tell
everyone Amrutha threw herself at Nandu: *"You of all people should know what a ruined
reputation looks like."* — and a cease-and-desist letter dated three days ago, signed K. R.,
ordering the resort to seal the staff room and remove the dead employee's family's belongings.
The pockets of an old coat hold Nandu's unsent letter (**hidden, optional**): *"I chose you. I
was going to tell you the day after the fest."* On the old staff table lies **The Red File**
itself — Amrutha's red folder with five empty slits and her father's note: *"I put one card in
every room where someone stayed silent. Let them read what she wrote. — P."* Beside the office
phone is Card 4 (*Don't pay. Don't meet. Don't reply alone*), the step that answers Kiran's voice
message. On the beach, the shore bench offers an optional fourth memory, **"The Last Letter"**,
in which Appa's unopened letter is finally read.

The moment the fifth card is read (whichever card is last), `red_cards_complete` is set, an
apparition sting plays, every lamp dips and Amrutha whispers (`red_cards_all`): *"He put one in
every room where someone stayed silent. Read them where people can hear."* It is a scare, not a
trap — no chapter changes and nothing is lost.

With both staff-room clues, Ashwin calls and Kiran is announced.

### Chapter 5 — The Investigation

Kiran sits on the floor by her chair in the dining room, scarf loose. She is calm, polished and
lying. Rudra can question her (*where*, *why*), present the voice note and the letter (once
each), and confront her with the one thing she cannot explain away: the proven deduction *Who
Recorded and Shared It*. Confronted, she breaks: she recorded Amrutha, sent it to six people,
threatened her, and has spent four years becoming a lawyer "because of her." She is given a
moment of genuine regret without being absolved ("I didn't think she would actually do it. I was
nineteen. She was supposed to get angry, not — not that.").

After the confession, a private page tucked in Kiran's notebook on the dining table can be read
(**hidden, optional**): Kiran's jealousy laid bare — *"They see a lamp. I am standing right in
the dark."*

Kiran stays available: asking her to face what is waiting begins Chapter 6; telling her "Not
yet" lets Rudra keep exploring (the shore bench, missed optional clues) and come back.

### Chapter 6 — The Confrontation

Ashwin's last call: the lobby lights go out. In the dining room every lamp goes out at once,
Kiran's chair scrapes back, and a figure in a pale dress stands at the end of the table. Kiran
sees her. Amrutha speaks to Rudra: *"You said you would stay."* The three questions and their
outcomes are in sections 8 and 9.

---

## 5. Clue inventory (28 clues)

Required clues come from the main path; optional clues are not needed to finish the game except
for the Secret Ending. "Hidden" optional clues are the three that the game never points to with
an objective. Clues 23–28 are the **Red File** thread: one main clue (`red_file`) and five
optional cards (`red_card_*`, never hidden — the cards sit in plain sight in the rooms, and the
chapter objectives nudge you to read them).

| # | Id | Title | Category | Found by | Optional? | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `ashwin_testimony` | Ashwin's Account | Testimony | Talk to Ashwin (lobby) | required | ch1 |
| 2 | `guest_register` | Reception Register | Document | Read the register (reception desk) | required | ch1 |
| 3 | `kishore_testimony` | Kishore's Account | Testimony | Talk to Kishore (dining room) | required | ch2 |
| 4 | `praveen_testimony` | Praveen's Account | Testimony | Talk to Praveen (corridor) | required | ch2 |
| 5 | `evp_recording` | Praveen's Voice Recorder | Recording | Play the recorder (Praveen's room) | required | ch2 |
| 6 | `camera_photo` | Camera Still — 01:07 AM | Photograph | Check Praveen's camera (Praveen's room) | required | ch2; looked at again in ch3 |
| 7 | `bathroom_note` | Note Taped to the Mirror | Document | Read the note by the covered mirror | required | ch2; warns about the mirror |
| 8 | `silver_hairpin` | Silver Hairpin | Object | Inspect the bathtub | required | ch2 |
| 9 | `lamp_lesson` | Memory: A Lamp in the Dark | Memory | Finish Memory I | required | ch3; the lesson for the finale |
| 10 | `kiran_jealousy` | Kiran's Jealousy | Testimony | Finish Memory II | required | ch3; evidence for `ded_motive` |
| 11 | `kiran_recording` | The Phone at the Door | Testimony | Finish Memory III | required | ch3; evidence for `ded_recording` |
| 12 | `kiran_message` | Class Group Message | Document | Finish Memory III | required | ch3; evidence for both deductions |
| 13 | `grievance_dismissed` | Dismissed Grievance | Document | Finish Memory III | required | ch3 |
| 14 | `kiran_voice_note` | Kiran's Voice Note | Recording | Play the office phone (staff room) | required | ch4; evidence for `ded_recording` |
| 15 | `kiran_legal_notice` | Cease-and-Desist Letter | Document | Read the letter on the staff-room desk | required | ch4 |
| 16 | `kiran_confession` | Kiran's Confession | Testimony | Confront Kiran with `ded_recording` | required | ch5 |
| 17 | `ashwin_notes` | Ashwin's Research Notes | Document | Read Ashwin's notes (Ashwin's room) | optional | ch2+ |
| 18 | `pool_notice` | Pool Safety Notice | Document | Read the notice at the pool gate | optional | warns about the pool cover |
| 19 | `kishore_phone` | Kishore's Drowned Phone | Recording | Take the skimmer pole (far pool deck) | optional | fixed reward for using the pole |
| 20 | `kiran_note` | Kiran's Margin Note | Document | Read Kiran's notebook (dining table) | optional, hidden | only after `kiran_confessed`, ch5 |
| 21 | `nandu_unsent_letter` | Nandu's Unsent Letter | Document | Search the old coat (staff room) | optional, hidden | ch4–5 |
| 22 | `father_last_letter` | Parandhamaiah's Last Letter | Document | Finish optional Memory IV | optional, hidden | ch4–5 |
| 23 | `red_file` | The Red File | Document | Read the red folder (old staff table, staff room) | required | ch4–5; grants `found_red_file`; listed in the Timeline (order 42); required for the Secret Ending |
| 24 | `red_card_keep` | Red Card 1 — Keep the Proof | Document | Read the red card on Ashwin's desk (Ashwin's room) | optional | ch2+; step 1 — keep the proof |
| 25 | `red_card_report` | Red Card 2 — Report It | Document | Read the red card beside Praveen's recorder (Praveen's room) | optional | ch2+; step 2 — report in the app and to the police |
| 26 | `red_card_trust` | Red Card 3 — Tell Someone You Trust | Document | Read the red card on Kishore's dresser (Kishore's room) | optional | ch2+; step 3 — tell someone you trust |
| 27 | `red_card_never_pay` | Red Card 4 — Don't Pay. Don't Meet. Don't Reply Alone. | Document | Read the red card beside the office phone (staff room desk) | optional | ch4–5; step 4 — don't pay, don't meet, don't reply alone |
| 28 | `red_card_stop_spread` | Red Card 5 — Stop It Spreading | Document | Read the red card under the brass lamp (reception counter) | optional | ch1+; step 5 — stop it spreading and get help |

Seventeen clues are required, eleven are optional, and three of the optional ones are hidden.
Clues with a `timeline` string also appear in the notebook's Timeline tab, sorted by `order`.

### 5.1 The Red File cards and the Find Help page

The five cards' `details` and the always-available **Find Help** notebook page carry the
educational content. In order:

| Card | Step | What it teaches |
| --- | --- | --- |
| 1 | Keep the proof | Don't delete the post, chat or video. Screenshot the post, profile, URL, date/time and every message. Don't edit the pictures. Keep copies in two places. Give the originals to the police — not to the person who shared them. |
| 2 | Report it | Report the post in the app and block the account. Then report it to the police: in India, `cybercrime.gov.in` or **1930**; report anonymously if you prefer. You don't need money, a lawyer or your college's permission. In danger now: **112**. Women's helpline **181**; Childline **1098** (under 18). |
| 3 | Tell someone you trust | Tell a friend, parent, teacher, counsellor or warden; ask them to stay with you while you report and keep a copy of the evidence. The shame belongs to whoever shared it. |
| 4 | Don't pay. Don't meet. Don't reply alone. | On threats to share more: screenshot the threats, stop replying, report the account, call the police. Paying or sending more rarely ends it; never meet a blackmailer alone. |
| 5 | Stop it spreading — and get help | You still have rights. In India, recording or sharing someone's private picture or video without consent can be a crime (Information Technology Act; Bharatiya Nyaya Sanhita), and colleges have a duty to act on complaints. For intimate images: **StopNCII.org** (18+) and **Take It Down** (`takeitdown.ncmec.org`, under 18) make a digital fingerprint on your own device so participating apps and websites can block reposts; the picture never leaves your phone. Free legal aid **15100** (NALSA); mental-health support **14416** (Tele-MANAS). |

`ContentData.RED_CARD_IDS` lists the five card clue ids in order. `HELP_INTRO`, `HELP_STEPS`,
`HELP_NUMBERS`, `HELP_BYSTANDERS` and `HELP_NOTE` (re-exported through `ContentDB`) hold the Find
Help page text. The page is rendered by `UIManager._fill_help()` and can be opened from the
notebook's *Find Help* tab (Tab while playing), the title screen (**FIND HELP — real-world
support**), the pause menu (**Find Help (real-world support)**) and the ending screen
(**Find Help**); the notebook layer has `z_index = 20` so it draws above those screens. Find
Help is available to every player from the first second, whether or not a single card is found;
it shows a "Red File cards you have read: n / 5" line once cards are collected. The page
explicitly says it is **general information, not legal advice** and tells readers outside India
to call their local emergency number and use platform reporting tools.

The bystander note (`HELP_BYSTANDERS`): don't forward the picture or video; don't laugh, react or
ask for the link; tell the person you believe them, help them save evidence and report; students
can approach their college's Internal Complaints Committee (ICC) for sexual-harassment
complaints or the student grievance cell for others. *"Staying silent makes you part of the
audience."*

All of this is optional learning inside the story: the five cards plus the folder are required
only for the Secret Ending's "Every red card read" line, while the True Ending needs none of
the cards (the lesson still reaches every player through Find Help).

---

## 6. Playable memories (4)

| Id | Kicker / Title | Anchor | Steps (in order) | Rewards |
| --- | --- | --- | --- | --- |
| `memory_childhood` | MEMORY I — The Lamp · staff quarters, fifteen years ago | Old brass lamp, reception counter (ch3) | Sit with Appa → look at the lamp → look at little Amrutha's notebook | clue `lamp_lesson`; flags `memory_childhood`, `reveal_amrutha`; lesson "lamp" |
| `memory_college` | MEMORY II — The Moot Court · Nilaya Law College, four years ago | Framed photograph, corridor (ch3, after Memory I) | Talk to Nandu → read Kiran's case notes → practise the closing line at the podium | clue `kiran_jealousy`; flags `memory_college`, `reveal_nandu`; lesson "law" |
| `memory_betrayal` | MEMORY III — The Recording · Nilaya Law College, the night of the fest | Praveen's camera, looked at again (ch3, after Memory II) | Walk through the classroom to the door at the back → look at the phone in the doorway → read the group message on the corridor wall → read the complaint on the classroom desk | clues `kiran_recording`, `kiran_message`, `grievance_dismissed`; flag `memory_betrayal` |
| `memory_last_letter` (optional) | OPTIONAL MEMORY — The Last Letter · the shore behind Nilaya Sands, a memory that never happened | Shore bench, far west on the beach (ch4 or ch5) | Read Appa's letter | clue `father_last_letter`; flag `memory_last_letter`; lesson "letter" |

Memories are played, not watched: each is a small first-person vignette built for that scene,
with an objective line at the top-left that changes as you progress. Finishing a memory fades
back to the resort, puts you where you stood before, writes a checkpoint and shows
"Memory remembered — …". Memory IV opens with its first dialogue lines on entry.

---

## 7. Deductions (2)

Both live in the notebook's **Deductions** tab. A deduction stays *UNSOLVED* and lists what
evidence is missing until you own every clue in its `requires_clues` list. Then the evidence
and the possible conclusions appear. A wrong conclusion shows a hint and nothing else — no
penalty, no lost progress. The correct conclusion marks the deduction *PROVEN*.

| Id | Title | Evidence needed | Conclusions offered (id: text) | Correct |
| --- | --- | --- | --- | --- |
| `ded_motive` | Why Kiran Hated Her | `kiran_jealousy` (Memory II), `kiran_message` (Memory III) | `motive_kiran`: Kiran resented Amrutha because Nandu cared for her, and turned that jealousy into a public humiliation · `motive_nandu`: Nandu recorded the video to embarrass Amrutha, and Kiran helped him hide it · `motive_college`: the college authorities recorded Amrutha to punish her for complaining · `motive_amrutha`: Amrutha invented the story to gain sympathy and attention | `motive_kiran` |
| `ded_recording` | Who Recorded and Shared It | `kiran_recording`, `kiran_message` (Memory III), `kiran_voice_note` (staff room) | `rec_nandu`: Nandu recorded the video, and Kiran helped him hide it · `rec_kiran`: Kiran recorded Amrutha without consent, shared the recording, and threatened her to keep quiet · `rec_both`: Amrutha agreed to the recording, and Kiran only forwarded it later · `rec_unknown`: a stranger at the college recorded Amrutha; Kiran only repeated a rumour | `rec_kiran` |

`ded_recording` is the key that unlocks the *Confront* option in Kiran's hub and makes the first
finale answer ("Kiran") count as proven. `ded_motive` is not needed to finish the game but is
required for the Secret Ending. "Why Kiran Hated Her" can be solved from chapter 3 onward;
"Who Recorded and Shared It" from chapter 4 onward (the voice note is in the staff room).

---

## 8. Final confrontation

```text
call_ch6 → chapter card → dining room, lights out → Amrutha appears
        │
        ▼
[retry only: finale_retry]        [first time: finale_intro, then finale_beat1]
        │
        ▼
BEAT 1  "Name who did this to you, Amrutha."
        ├─ kiran ── proven (ded_recording ∧ kiran_confessed)?
        │             ├─ yes → named_kiran, finale_b1_kiran → BEAT 2
        │             └─ no  → finale_b1_kiran_unproven → ask again
        ├─ nandu / college / amrutha → bad_wrong_person, finale_b1_wrong
        │                              → ENDING ending_bad_wrong_person
        ▼
BEAT 2  "They said it was a joke. They said you were too much. What do you say?"
        ├─ lamp   [enabled with lamp_lesson/flag]
        │           → calmed_amrutha, remembered_dream, finale_b2_lamp → BEAT 3
        ├─ truth  → finale_b2_truth → ask again
        ├─ force  ── lesson known?  yes → finale_b2_force → ask again
        │                            no  → DEATH death_final_force
        ├─ take   → bad_cannot_stop, finale_b3_take_her
        │           → ENDING ending_bad_cannot_stop
        └─ surrender → bad_victim, finale_b3_surrender
                       → ENDING ending_bad_victim
        ▼
BEAT 3  "Tell her what she wanted to hear."
        ├─ letter [enabled with nandu_unsent_letter]
        │           → chose_letter, finale_b3_letter
        ├─ father [enabled with father_last_letter] → finale_b3_father
        └─ name   [always]                          → finale_b3_plain
        then: if not calmed_amrutha → bad_cannot_stop
              → ENDING compute_ending()   (highest-priority ending whose requirements are met)
```

A locked choice is visible but greyed out, with a note saying where to look ("You never learned
what Appa taught her", "Search the old coat in the staff room", "Optional memory: the shore
bench"). The three "kind" answers at Beat 3 are equally valid ways to reach the True Ending if
Amrutha is calm; only reading Nandu's letter marks `chose_letter`, which the Secret Ending needs.

The complete script of the finale is in `data/dialogue_data.gd` under `finale_intro`,
`finale_beat1`, `finale_b1_kiran`, `finale_b1_kiran_unproven`, `finale_b1_wrong`, `finale_beat2`,
`finale_b2_lamp`, `finale_b2_truth`, `finale_b2_force`, `finale_beat3`, `finale_b3_letter`,
`finale_b3_father`, `finale_b3_plain`, `finale_b3_take_her`, `finale_b3_surrender` and
`finale_retry`.

---

## 9. Endings (5)

Endings are chosen by priority: the highest-priority ending whose `requires` tokens are all true
wins. Tokens are `flag:<name>`, `clue:<id>`, `deduction:<id>`, `memory:<id>` (a flag) and
`lesson:<name>` (`<name>_lesson` clue or `lesson_<name>` flag). If nothing qualifies, the game
falls back to `ending_bad_cannot_stop`. Endings reached by an explicit bad choice at Beat 1 or 2
skip the priority check.

| Priority | Id | Type | Title | Required | How a player reaches it |
| --- | --- | --- | --- | --- | --- |
| 100 | `ending_secret` | SECRET ENDING | **The Last Lamp** | `flag:kiran_confessed`, `flag:named_kiran`, `flag:calmed_amrutha`, `flag:remembered_dream`, `flag:chose_letter`, `deduction:ded_recording`, `deduction:ded_motive`, `memory:memory_childhood`, `memory:memory_college`, `memory:memory_betrayal`, `memory:memory_last_letter`, `clue:lamp_lesson`, `clue:father_last_letter`, `clue:kiran_note`, `clue:nandu_unsent_letter`, `clue:ashwin_notes`, `clue:kishore_phone`, `clue:pool_notice`, `clue:red_file`, `clue:red_card_keep`, `clue:red_card_report`, `clue:red_card_trust`, `clue:red_card_never_pay`, `clue:red_card_stop_spread` | Everything optional found; Kiran named with proof; lamp lesson; read Nandu's letter at Beat 3; the Red File folder read and all five red cards found. Subtitle: *"Every memory remembered. Every red card read. Every hidden thing returned."* |
| 80 | `ending_true` | TRUE ENDING | **What the Sea Remembers** | `flag:kiran_confessed`, `flag:named_kiran`, `flag:calmed_amrutha`, `flag:remembered_dream`, `deduction:ded_recording`, `memory:memory_childhood`, `memory:memory_college`, `memory:memory_betrayal`, `clue:lamp_lesson` | The main path: all three required memories (lamp lesson included), both required deductions by the story's own gate, name Kiran, answer with the lamp lesson, then give any kind answer. |
| 40 | `ending_bad_cannot_stop` | BAD ENDING | **The Fire Takes the House** | `flag:bad_cannot_stop` | Choose "She's yours, Amrutha. Take her." at Beat 2, or reach Beat 3 without calming her. Also the fallback. |
| 35 | `ending_bad_wrong_person` | BAD ENDING | **The Wrong Name** | `flag:bad_wrong_person` | Name Nandu, the college or Amrutha at Beat 1. |
| 30 | `ending_bad_victim` | BAD ENDING | **The Quiet Below** | `flag:bad_victim` | Lower the flashlight and let her come at Beat 2. |

The bodies (prose shown on the ending screen) live in `ContentData.ENDINGS[...].body`. In
summary: the Secret Ending adds that Appa's letter was opened at last, Amrutha rests as "a tired
girl with ink on her fingers", Kiran's confession is recorded, the hairpin is left with the
police, and a scholarship is announced in Amrutha's name; its extra paragraph also carries the
Red File out of the house — Rudra takes the folder from the staff table, leaves it with the
police with the hairpin and the letter, and sends a copy to every college legal-aid cell he can
find: five cards, five steps, *"Amrutha never got to use them. Someone else will."* The True
Ending closes with the single notebook line *"She was here. She wanted to be a lawyer. She was
loved."* The three bad endings
are written to make the cost clear without punishing curiosity: the wrong name lets Kiran walk
away; surrender turns Rudra into another name in the file; reaching the truth without reaching
the girl leaves the house to burn.

**Ending flow:** when an ending opens, the game records it in the profile, clears the checkpoint
and shows the ending screen with stats. From there:

- Bad endings → **Return to the Dining Room (try again)** (restore the pre-finale snapshot,
  replay the short opening, back to Beat 1) or **Return to Title**.
- Good endings → **Play Again** (fresh case from chapter 1, endings kept) or **Return to Title**.
- Every ending → **Find Help** (opens the notebook's Find Help page on top of the ending
  screen, so the real-world lesson is one click away even after a bad ending).

The discovered-endings counter ("Endings discovered: N / 5") appears on the ending screen and on
the title screen, and the profile file keeps it across runs.

---

## 10. Deaths and fairness

| Id | Title | Where | Trigger | Cause text (summary) | Hint | Hint clue |
| --- | --- | --- | --- | --- | --- | --- |
| `death_mirror` | **Behind the Cloth** | Bathroom mirror, chapter 2+ | Pull the cloth from the mirror | You uncovered the mirror before understanding what it held; Amrutha made sure you did not look away again. | The note beside the cloth was a warning, not decoration. | `bathroom_note` |
| `death_pool` | **The Cover Gives Way** | Pool cover, outside, any chapter | Step onto the rotten pool cover | The black water closed over you; the notice said the cover would not hold a child. | The pool notice was not decoration; the skimmer pole reaches what the water keeps. | `pool_notice` |
| `death_final_force` | **A Lamp Does Not Fight the Dark** | Dining room, Beat 2 of the confrontation | Choose "Leave this place. Now." without the lamp lesson | You raised the flashlight like a weapon and commanded her to leave; she had been commanded enough. The light went out, and then so did you. | You cannot fight a memory; her father taught her what a lamp does in the dark. | `lamp_lesson` |

The death screen shows the title, the cause, the hint, "Related clue: <clue title> — <summary>"
and two buttons: **Try Again from Checkpoint** (in normal play: reload the checkpoint; in the
confrontation: restore the pre-finale snapshot and restart with the short opening) and **Return
to Title**.
Every fatal act has a clue available before it that explains the danger:

- The bathroom note is taped right beside the cloth and says to leave the mirror covered.
- The pool notice is fixed at the pool gate and says the cover will not hold a child's weight;
  the skimmer pole is the safe way to get what is in the water.
- The lamp lesson is taught in Memory I, which every player must finish to leave chapter 3;
  "force" without it is only reachable in test setups that seed a save directly.

No randomness, no hidden timers, no death while reading. The third death can only happen when
the player deliberately ignores the lesson twice (the lesson is always in hand on the normal
path).

---

## 11. Optional and hidden content

| Thing | Where | Window | Why it matters |
| --- | --- | --- | --- |
| Memory IV — The Last Letter → `father_last_letter` | Shore bench, far west end of the beach | Chapter 4 or 5 | Optional memory; unlocks the "Tell her about Appa's last letter" answer at Beat 3; required for the Secret Ending. |
| `nandu_unsent_letter` | Old coat, staff room | Chapter 5, before telling Kiran "It's time" (the staff room opens in chapter 4) | Unlocks the "Read Nandu's unsent letter" answer at Beat 3 and sets `chose_letter`; required for the Secret Ending. |
| `kiran_note` | Kiran's notebook on the dining table | Chapter 5, after confessing to Kiran and before telling her "It's time" | Hidden. Required for the Secret Ending. |
| `ashwin_notes` | Ashwin's room desk | Chapter 2+ | Required for the Secret Ending. |
| `pool_notice` | Pool gate | Any chapter (the pool deck is outside, east of the forecourt) | Also the warning clue for `death_pool`. Required for the Secret Ending. |
| `kishore_phone` | Skimmer pole on the far side of the pool deck | Any chapter | Fixed reward for using the pole; required for the Secret Ending. |
| `red_file` (main clue) | Red folder on the old staff table, staff room | Chapter 4 or 5 | Teaches the lesson's origin and points to the Find Help page; required for the Secret Ending. |
| `red_card_keep` | Ashwin's desk, Ashwin's room | Chapter 2+ | Step 1 — keep the proof. Optional; required for the Secret Ending. |
| `red_card_report` | Right edge of Praveen's desk, beside the recorder | Chapter 2+ | Step 2 — report it. Optional; required for the Secret Ending. |
| `red_card_trust` | Kishore's dresser, Kishore's room | Chapter 2+ | Step 3 — tell someone you trust. Optional; required for the Secret Ending. |
| `red_card_never_pay` | Staff room desk, beside the office phone | Chapter 4 or 5 | Step 4 — don't pay, don't meet, don't reply alone. Optional; required for the Secret Ending. |
| `red_card_stop_spread` | Reception counter, under the brass lamp | Any chapter (ch1+) | Step 5 — stop it spreading and get help. Optional; required for the Secret Ending. |

No optional clue can be permanently missed before chapter 5 ends, because Kiran's "Not yet"
option keeps the whole resort open until you choose "It's time." The only time-limited items are
those that require chapter 5 itself: `kiran_note` (only after the confession) and Memory IV
(chapters 4–5). The game warns you at the chapter-5 screen that the confrontation is the point
of no return. All five red cards are on the roaming map from the start (except Card 4 and the
folder, which wait for the staff room to open in chapter 4), so a player who collects four cards
early can still complete the set in chapter 5 before the finale. Collecting the fifth card sets
flag `red_cards_complete` (used only by the whisper beat and tests; the Secret Ending checks the
six clue ids directly).

---

## 12. Respectful handling of the recording

These rules are binding for any edit to the story or dialogue:

- The recording is never shown, played, described, quoted or screenshotted, and no audio from it
  exists. Content is implied through its human aftermath: a message, a complaint, a dismissed
  grievance, a voice note, a confession.
- Nothing sexual or intimate is depicted, audio-described or visualised. The incident is a
  breach of trust, a public humiliation and institutional neglect.
- Amrutha is written as a person with a father, a dream, a sense of humour and a future — not as
  a spectacle. The camera never lingers on humiliation for entertainment.
- Kiran is not a monster: she is a jealous nineteen-year-old grown into an adult who built a
  career on silence. Her confession allows regret without excusing her.
- The resolution is justice by evidence and remembrance, not revenge. Rudra's job is to make
  sure the truth is heard in a room where nobody can call it a joke, and to let Amrutha rest.
- The content warning on the title screen ("grief, bullying, online harassment and psychological
  horror; the recording is never shown or described; deaths are scripted and never random") must
  stay.
- The Red File cards and the Find Help page give **general information, not legal advice**.
  Keep the disclaimer (`HELP_NOTE`) visible on the Find Help page, keep the "in India" framing on
  the Indian helplines and the pointer to local emergency numbers elsewhere, and keep the tone
  non-judgemental: the target is never blamed, and the bystander note asks readers not to
  forward, laugh or ask for the link. Never describe or depict an intimate image; the cards talk
  about "your picture or video" and "intimate images" in the abstract only.

---

## 13. Editing the story

All story text and rules are data:

| To change | Edit | Then |
| --- | --- | --- |
| A clue's text, category, timeline or optional flag | `data/content_data.gd` → `CLUES` | Run `test_logic`; check chapter gates in `scripts/story/game.gd` and `STORY_EVENTS` in `content_db.gd`. |
| A dialogue | `data/dialogue_data.gd` → `DIALOGUES[id].lines` (list of `[speaker, text]`; empty speaker = narration) | Run the tests. |
| A chapter card | `scripts/story/content_db.gd` → `CHAPTERS` | Run the tests. |
| What an interaction grants | `scripts/story/content_db.gd` → `STORY_EVENTS` | Run `test_logic`; it checks every id exists. |
| Deduction evidence, options or answers | `data/content_data.gd` → `DEDUCTIONS` | Run `test_logic`; answers must be a key of `options`. |
| A death, its hint or hint clue | `data/content_data.gd` → `DEATHS` | Run `test_logic`. |
| Endings and their requirements | `data/content_data.gd` → `ENDINGS` | Run `test_logic`; it checks every `requires` token is valid. |
| The Find Help page text or the helpline list | `data/content_data.gd` → `HELP_INTRO`, `HELP_STEPS`, `HELP_NUMBERS`, `HELP_BYSTANDERS`, `HELP_NOTE` (re-exported by `content_db.gd`) | Run `test_logic` (it checks the five steps, the disclaimer and the seven numbers) and `test_playthrough` (it reads the Find Help page through the real notebook). |
| A red card's text or its hiding place | `CLUES["red_card_*"]` / the `red_card_*` dialogue in `dialogue_data.gd`; position and mesh in `resort.gd` → `_build_red_file()` and `_build_interactables()` | Run `test_logic` and `test_playthrough` (which reads all five cards and the folder). Keep the location sentence in the card's `details` matching where the mesh actually sits. |
| Where an object is and when it's available | `scripts/world/resort.gd` → `_build_interactables` and the condition functions near `_lamp_active` | Run `test_playthrough`. |

`tests/test_logic.gd` is the fastest guard: it checks that every clue, flag, dialogue id, story
event, deduction option, memory reward, death hint clue and ending requirement referenced
anywhere exists.

See [`ARCHITECTURE.md`](ARCHITECTURE.md) for how the pieces execute and
[`BEGINNER_GUIDE.md`](BEGINNER_GUIDE.md) for a guided tour of the code.
