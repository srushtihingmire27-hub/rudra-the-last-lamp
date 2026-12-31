extends Node
## Read-only content lookup. All story text lives under res://data/.

const Data = preload("res://data/content_data.gd")
const Dialogue = preload("res://data/dialogue_data.gd")

const CASE_TITLE := Data.CASE_TITLE
const EPISODE_TITLE := Data.EPISODE_TITLE
const MEMORY_NOTE := Data.MEMORY_NOTE

## The Red File cards, in order, plus the always-available "Find Help" page.
const RED_CARD_IDS := Data.RED_CARD_IDS
const HELP_INTRO := Data.HELP_INTRO
const HELP_STEPS := Data.HELP_STEPS
const HELP_NUMBERS := Data.HELP_NUMBERS
const HELP_BYSTANDERS := Data.HELP_BYSTANDERS
const HELP_NOTE := Data.HELP_NOTE

const CHAPTERS := [
	{"chapter": 1, "time": "11:42 PM", "title": "THE ARRIVAL", "kicker": "CASE 07 — NILAYA SANDS"},
	{"chapter": 2, "time": "12:09 AM", "title": "THE HAUNTED RESORT", "kicker": "ONE HOUR LATER"},
	{"chapter": 3, "time": "12:47 AM", "title": "AMRUTHA'S MEMORIES", "kicker": "THE LAMP"},
	{"chapter": 4, "time": "1:26 AM", "title": "THE BETRAYAL", "kicker": "THE RECORDING"},
	{"chapter": 5, "time": "2:14 AM", "title": "THE INVESTIGATION", "kicker": "KIRAN"},
	{"chapter": 6, "time": "2:58 AM", "title": "THE CONFRONTATION", "kicker": "THE NAME"},
	{"chapter": 7, "time": "3:31 AM", "title": "WHAT THE SEA REMEMBERS", "kicker": "THE LAST LAMP"},
]

## Interaction rules. An interactable emits or executes an event id; story
## effects (clues, flags, threat, doors) are described here, not in scripts.
const STORY_EVENTS := {
	"talk_ashwin": {"clues": ["ashwin_testimony"], "flags": {"talked_ashwin": true}},
	"talk_kishore": {"clues": ["kishore_testimony"], "flags": {"talked_kishore": true}},
	"talk_praveen": {"clues": ["praveen_testimony"], "flags": {"talked_praveen": true}},
	"inspect_register": {"clues": ["guest_register"], "flags": {"saw_register": true}},
	"inspect_ashwin_notes": {"clues": ["ashwin_notes"], "flags": {"found_ashwin_notes": true}},
	"inspect_evp": {"clues": ["evp_recording"], "flags": {"found_evp": true}},
	"inspect_camera": {"clues": ["camera_photo"], "flags": {"found_camera": true}},
	"inspect_bathroom_note": {"clues": ["bathroom_note"], "flags": {"read_bathroom_note": true}},
	"inspect_hairpin": {"clues": ["silver_hairpin"], "flags": {"found_hairpin": true}},
	"inspect_pool_notice": {"clues": ["pool_notice"], "flags": {"read_pool_notice": true}},
	"inspect_kishore_phone": {"clues": ["kishore_phone"], "flags": {"found_kishore_phone": true}},
	"inspect_voice_note": {"clues": ["kiran_voice_note"], "flags": {"found_voice_note": true}},
	"inspect_legal_notice": {"clues": ["kiran_legal_notice"], "flags": {"found_legal_notice": true}},
	"inspect_kiran_note": {"clues": ["kiran_note"], "flags": {"found_kiran_note": true}},
	"inspect_nandu_letter": {"clues": ["nandu_unsent_letter"], "flags": {"found_nandu_letter": true}},
	"grant_kiran_confession": {"clues": ["kiran_confession"], "flags": {"kiran_confessed": true}},
	"memory_childhood_done": {"flags": {"memory_childhood": true, "reveal_amrutha": true}, "clues": ["lamp_lesson"]},
	"memory_college_done": {"flags": {"memory_college": true, "reveal_nandu": true}, "clues": ["kiran_jealousy"]},
	"memory_betrayal_done": {"flags": {"memory_betrayal": true}, "clues": ["kiran_recording", "kiran_message", "grievance_dismissed"]},
	"memory_letter_done": {"flags": {"memory_last_letter": true}, "clues": ["father_last_letter"]},
	# The Red File — one folder in the staff room, five cards hidden across the resort.
	"inspect_red_file": {"clues": ["red_file"], "flags": {"found_red_file": true}},
	"inspect_red_card_keep": {"clues": ["red_card_keep"], "flags": {"found_red_card_keep": true}},
	"inspect_red_card_report": {"clues": ["red_card_report"], "flags": {"found_red_card_report": true}},
	"inspect_red_card_trust": {"clues": ["red_card_trust"], "flags": {"found_red_card_trust": true}},
	"inspect_red_card_never_pay": {"clues": ["red_card_never_pay"], "flags": {"found_red_card_never_pay": true}},
	"inspect_red_card_stop_spread": {"clues": ["red_card_stop_spread"], "flags": {"found_red_card_stop_spread": true}},
}


func clue(id: String) -> Dictionary:
	return Data.CLUES.get(id, {})


func all_clues() -> Dictionary:
	return Data.CLUES


func character(id: String) -> Dictionary:
	return Data.CHARACTERS.get(id, {})


func all_characters() -> Dictionary:
	return Data.CHARACTERS


func memory(id: String) -> Dictionary:
	return Data.MEMORIES.get(id, {})


func all_memories() -> Dictionary:
	return Data.MEMORIES


func deduction(id: String) -> Dictionary:
	return Data.DEDUCTIONS.get(id, {})


func all_deductions() -> Dictionary:
	return Data.DEDUCTIONS


func death(id: String) -> Dictionary:
	return Data.DEATHS.get(id, {})


func ending(id: String) -> Dictionary:
	return Data.ENDINGS.get(id, {})


func all_endings() -> Dictionary:
	return Data.ENDINGS


func chapter(n: int) -> Dictionary:
	if n >= 1 and n <= CHAPTERS.size():
		return CHAPTERS[n - 1]
	return {}


func story_event(id: String) -> Dictionary:
	return STORY_EVENTS.get(id, {})


func dialogue(id: String) -> Dictionary:
	return Dialogue.DIALOGUES.get(id, {})


func dialogue_exists(id: String) -> bool:
	return Dialogue.DIALOGUES.has(id)


## Ordered list of clues that have timeline text, filtered by ownership.
func timeline_for(owned: Array) -> Array:
	var rows: Array = []
	for clue_id in owned:
		var c: Dictionary = clue(clue_id)
		if not c.is_empty() and not str(c.get("timeline", "")).is_empty():
			rows.append({"order": int(c.get("order", 0)), "text": c["timeline"], "clue_id": clue_id})
	rows.sort_custom(func(a, b): return a["order"] < b["order"])
	return rows
