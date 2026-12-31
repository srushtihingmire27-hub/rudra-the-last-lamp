extends Node
## Headless logic checks for RUDRA — Case 07: The Last Lamp.
## Run:  Godot --headless --path rudra res://tests/test_logic.tscn
## (does not touch the save checkpoint or profile)

var _fail := 0
var _checks := 0


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fail += 1
		printerr("  FAIL: %s" % msg)


func _ready() -> void:
	print("== RUDRA logic tests ==")
	_test_data_integrity()
	_test_dialogue_and_events()
	_test_state_and_saves()
	_test_endings()
	_test_ending_scenarios()
	_test_deaths()
	await get_tree().process_frame
	print("== %d checks, %d failures ==" % [_checks, _fail])
	if _fail == 0:
		print("ALL LOGIC TESTS PASSED")
	else:
		printerr("LOGIC TESTS FAILED")
	get_tree().quit(1 if _fail > 0 else 0)


func _test_data_integrity() -> void:
	print("- data integrity")
	var clues: Dictionary = ContentDB.all_clues()
	_check(clues.size() >= 28, "at least 28 clues")
	for cid in clues.keys():
		var c: Dictionary = clues[cid]
		for field in ["title", "category", "summary", "details"]:
			_check(str(c.get(field, "")) != "", "clue %s has %s" % [cid, field])
		_check(UIManager.CAT_COLORS.has(str(c.get("category", ""))), "clue %s category known by UI" % cid)
		_check(c.has("optional") and c.has("hidden") and c.has("timeline") and c.has("order"), "clue %s metadata" % cid)
	_check(ContentDB.all_clues().has("lamp_lesson"), "lamp_lesson clue")
	_check(ContentDB.MEMORY_NOTE != "", "MEMORY_NOTE exposed")

	# The Red File: one required folder clue plus five optional cards that teach
	# the five real-world steps.
	_check(ContentDB.RED_CARD_IDS.size() == 5, "5 Red File cards listed")
	_check(clues.has("red_file") and not bool(clues["red_file"].get("optional", true)), "red_file is a main clue")
	for cid in ContentDB.RED_CARD_IDS:
		_check(clues.has(str(cid)), "red card clue %s exists" % cid)
		if clues.has(str(cid)):
			_check(bool(clues[str(cid)].get("optional", false)), "red card clue %s is optional" % cid)
			_check(not bool(clues[str(cid)].get("hidden", true)), "red card clue %s is not hidden" % cid)
		_check(ContentDB.STORY_EVENTS.has("inspect_" + str(cid)), "red card event inspect_%s exists" % cid)
	_check(ContentDB.STORY_EVENTS.has("inspect_red_file"), "red file event exists")
	# The always-available Find Help page content.
	_check(ContentDB.HELP_INTRO != "", "Find Help intro text")
	_check(ContentDB.HELP_STEPS.size() == 5, "Find Help lists five steps")
	for step in ContentDB.HELP_STEPS:
		_check(str(step.get("title", "")) != "" and str(step.get("text", "")) != "", "Find Help step has title and text")
	_check(ContentDB.HELP_BYSTANDERS != "" and ContentDB.HELP_NOTE != "", "Find Help bystander + disclaimer text")
	var help_numbers: Array = []
	for row in ContentDB.HELP_NUMBERS:
		help_numbers.append(str(row.get("value", "")))
		_check(str(row.get("label", "")) != "", "Find Help number %s has a label" % str(row.get("value", "")))
	for needed in ["112", "1930", "cybercrime.gov.in", "181", "1098", "15100", "14416"]:
		_check(help_numbers.has(needed), "Find Help lists %s" % needed)

	var memories: Dictionary = ContentDB.all_memories()
	_check(memories.size() == 4, "4 memories")
	for mid in memories.keys():
		var m: Dictionary = memories[mid]
		for field in ["title", "kicker", "time", "objective"]:
			_check(str(m.get(field, "")) != "", "memory %s has %s" % [mid, field])
		var rewards: Dictionary = m.get("rewards", {})
		for cid in rewards.get("clues", []):
			_check(clues.has(str(cid)), "memory %s reward clue %s exists" % [mid, cid])
		for f in rewards.get("flags", {}).keys():
			_check(bool(rewards["flags"][f]), "memory %s reward flag %s true" % [mid, f])
		var ev := ContentDB.story_event(_memory_event(mid))
		_check(not ev.is_empty(), "memory %s has completion event" % mid)
		for cid in rewards.get("clues", []):
			_check(ev.get("clues", []).has(str(cid)), "completion event for %s grants reward clue %s" % [mid, cid])
		for f in rewards.get("flags", {}).keys():
			_check(bool(ev.get("flags", {}).get(f, false)), "completion event for %s grants flag %s" % [mid, f])

	var ded: Dictionary = ContentDB.all_deductions()
	_check(ded.size() == 2, "2 deductions")
	for did in ded.keys():
		var d: Dictionary = ded[did]
		for cid in d.get("requires_clues", []):
			_check(clues.has(str(cid)), "deduction %s requires known clue %s" % [did, cid])
		for cid in d.get("candidate_clues", []):
			_check(clues.has(str(cid)), "deduction %s candidate clue known %s" % [did, cid])
		_check(d.get("options", {}).has(str(d.get("correct", ""))), "deduction %s correct option exists" % did)
		for cid in d.get("requires_clues", []):
			_check(d.get("candidate_clues", []).has(str(cid)), "deduction %s requires are candidates" % did)
	_check(ContentDB.deduction("ded_recording").get("requires_clues", []).has("kiran_voice_note"), "ded_recording needs the voice note")

	var chars: Dictionary = ContentDB.all_characters()
	_check(chars.size() >= 7, "characters present")
	for cid in ["rudra", "ashwin", "kishore", "praveen", "amrutha", "parandhamaiah", "kiran", "nandu"]:
		_check(chars.has(cid), "character %s" % cid)
	for cid in chars.keys():
		var ch: Dictionary = chars[cid]
		for f in ["name", "role", "bio"]:
			_check(str(ch.get(f, "")) != "", "character %s has %s" % [cid, f])

	for n in range(1, 8):
		var chp := ContentDB.chapter(n)
		for f in ["time", "title", "kicker"]:
			_check(str(chp.get(f, "")) != "", "chapter %d has %s" % [n, f])
	_check(ContentDB.chapter(0).is_empty() and ContentDB.chapter(8).is_empty(), "chapter bounds")


func _memory_event(mid: String) -> String:
	if mid == "memory_last_letter":
		return "memory_letter_done"
	return mid + "_done"


func _test_dialogue_and_events() -> void:
	print("- dialogue & events")
	var events: Dictionary = ContentDB.STORY_EVENTS
	_check(events.size() >= 25, "story events present")
	for eid in events.keys():
		var ev: Dictionary = events[eid]
		_check(ev.has("clues") or ev.has("flags"), "event %s has effects" % eid)
		for cid in ev.get("clues", []):
			_check(ContentDB.clue(str(cid)).size() > 0, "event %s clue %s exists" % [eid, cid])
	# Every event that is a first-time inspect/talk must have dialogue somewhere.
	var dialogue_ids_needed := [
		"intro_crawl", "ashwin_intro", "ashwin_hub", "ashwin_hub_after", "inspect_register",
		"call_ch2", "kishore_talk", "inspect_kishore_cold", "praveen_talk", "inspect_kishore_phone",
		"inspect_pool_notice", "inspect_ashwin_notes", "inspect_evp", "inspect_camera_first",
		"inspect_camera_cold", "inspect_bathroom_note", "inspect_bathroom_note_again",
		"inspect_hairpin", "inspect_hairpin_again", "call_ch3", "inspect_lamp_locked",
		"mem_child_1", "mem_child_2", "mem_child_3", "mem_college_1", "mem_college_2", "mem_college_3",
		"mem_betrayal_1", "mem_betrayal_2", "mem_betrayal_3", "mem_betrayal_4",
		"call_ch4", "inspect_photo_locked", "inspect_voice_note", "inspect_legal_notice",
		"inspect_nandu_letter", "inspect_staff_door_locked", "mem_letter_1", "mem_letter_2",
		"red_file", "red_file_again", "red_card_keep", "red_card_keep_again", "red_card_report",
		"red_card_report_again", "red_card_trust", "red_card_trust_again", "red_card_never_pay",
		"red_card_never_pay_again", "red_card_stop_spread", "red_card_stop_spread_again", "red_cards_all",
		"call_ch5", "kiran_intro", "kiran_q_where", "kiran_q_why", "kiran_evidence_voice",
		"kiran_evidence_legal", "kiran_evidence_deduction", "kiran_after_confession", "kiran_hub",
		"inspect_kiran_note", "call_ch6", "finale_intro", "finale_beat1", "finale_b1_kiran",
		"finale_b1_kiran_unproven", "finale_b1_wrong", "finale_beat2", "finale_b2_lamp",
		"finale_b2_truth", "finale_b2_force", "finale_beat3", "finale_b3_letter", "finale_b3_father",
		"finale_b3_plain", "finale_b3_take_her", "finale_b3_surrender", "finale_retry",
	]
	for did in dialogue_ids_needed:
		var d := ContentDB.dialogue(did)
		_check(not d.is_empty(), "dialogue %s exists" % did)
		var lines: Array = d.get("lines", [])
		_check(lines.size() > 0, "dialogue %s has lines" % did)
		for line in lines:
			_check(line is Array and line.size() == 2 and str(line[1]) != "", "dialogue %s line shape" % did)
	for did in ["call_ch2", "call_ch3", "call_ch4", "call_ch5", "call_ch6"]:
		_check(str(ContentDB.dialogue(did).get("caller", "")) == "Ashwin", "call %s is from Ashwin" % did)

	# Everything the story events/tables reference from code must exist.
	_check(ContentDB.dialogue_exists("inspect_staff_door_locked"), "staff door locked dialogue")
	_check(ContentDB.dialogue_exists("inspect_lamp_locked"), "lamp locked dialogue")


func _test_state_and_saves() -> void:
	print("- state & saves")
	GameState.reset()
	_check(GameState.chapter == 1 and GameState.clues.is_empty() and GameState.flags.is_empty(), "fresh state")
	_check(GameState.add_clue("guest_register"), "add recognised clue")
	_check(not GameState.add_clue("guest_register"), "no duplicate clue")
	_check(not GameState.add_clue("does_not_exist"), "unknown clue rejected")
	GameState.add_flag("talked_ashwin")
	_check(GameState.has_flag("talked_ashwin"), "flag set")
	GameState.add_threat(15)
	_check(GameState.threat == 15, "threat set")
	GameState.set_threat(200)
	_check(GameState.threat == 100, "threat clamped")
	GameState.solve_deduction("ded_recording")
	_check(GameState.has_deduction("ded_recording"), "deduction solved")
	_check(not GameState.solve_deduction("nope"), "unknown deduction rejected")
	GameState.chapter = 4
	GameState.add_flag("memory_childhood")
	var snap: Dictionary = GameState.to_dict()
	GameState.reset()
	_check(GameState.clues.is_empty() and GameState.chapter == 1, "reset clears")
	GameState.from_dict(snap)
	_check(GameState.chapter == 4, "restored chapter")
	_check(GameState.has_clue("guest_register"), "restored clue")
	_check(GameState.has_flag("talked_ashwin"), "restored flag")
	_check(GameState.has_deduction("ded_recording"), "restored deduction")
	_check(GameState.threat == 100, "restored threat")
	# Round-trip through JSON-safe strings too.
	var round_trip = JSON.parse_string(JSON.stringify(snap))
	_check(round_trip is Dictionary, "snapshot JSON-safe")
	GameState.reset()
	GameState.from_dict(round_trip)
	_check(GameState.clues.size() == 1 and GameState.deductions.size() == 1, "JSON round-trip state")
	GameState.reset()


func _test_endings() -> void:
	print("- endings table")
	var endings: Dictionary = ContentDB.all_endings()
	_check(endings.size() == 5, "5 endings")
	var seen_priorities := {}
	for eid in endings.keys():
		var e: Dictionary = endings[eid]
		for f in ["type", "title", "subtitle", "requires", "priority", "body"]:
			_check(e.has(f), "ending %s has %s" % [eid, f])
		_check(e.get("body", []).size() >= 3, "ending %s has body paragraphs" % eid)
		_check(int(e.get("priority", 0)) > 0, "ending %s priority" % eid)
		_check(not seen_priorities.has(e.get("priority", 0)), "ending %s priority unique" % eid)
		seen_priorities[e.get("priority", 0)] = true
		for token in e.get("requires", []):
			var parts: PackedStringArray = str(token).split(":", true, 1)
			_check(parts.size() == 2, "ending %s token %s shape" % [eid, token])
			if parts.size() != 2:
				continue
			match parts[0]:
				"clue":
					_check(not ContentDB.clue(parts[1]).is_empty(), "ending %s clue %s exists" % [eid, parts[1]])
				"deduction":
					_check(not ContentDB.deduction(parts[1]).is_empty(), "ending %s deduction %s exists" % [eid, parts[1]])
				"memory":
					_check(not ContentDB.memory(parts[1]).is_empty(), "ending %s memory %s exists" % [eid, parts[1]])
				"flag":
					_check(parts[1] != "", "ending %s flag name" % eid)
				_:
					_check(false, "ending %s token kind %s" % [eid, parts[0]])
	# Priority ordering is what compute_ending relies on.
	_check(int(ContentDB.ending("ending_secret").get("priority", 0)) > int(ContentDB.ending("ending_true").get("priority", 0)), "secret above true")
	_check(int(ContentDB.ending("ending_true").get("priority", 0)) > int(ContentDB.ending("ending_bad_cannot_stop").get("priority", 0)), "true above bad")


func _fill_full_good_state() -> void:
	GameState.reset()
	for ev_id in [
		"talk_ashwin", "talk_kishore", "talk_praveen", "inspect_register", "inspect_ashwin_notes",
		"inspect_evp", "inspect_camera", "inspect_bathroom_note", "inspect_hairpin",
		"inspect_pool_notice", "inspect_kishore_phone", "inspect_voice_note", "inspect_legal_notice",
		"inspect_nandu_letter", "inspect_kiran_note", "grant_kiran_confession", "memory_childhood_done",
		"memory_college_done", "memory_betrayal_done", "memory_letter_done",
		"inspect_red_file", "inspect_red_card_keep", "inspect_red_card_report",
		"inspect_red_card_trust", "inspect_red_card_never_pay", "inspect_red_card_stop_spread",
	]:
		Game.apply_story_event(ev_id)
	GameState.solve_deduction("ded_motive")
	GameState.solve_deduction("ded_recording")
	GameState.add_flag("kiran_confessed")
	GameState.add_flag("named_kiran")
	GameState.add_flag("calmed_amrutha")
	GameState.add_flag("remembered_dream")
	GameState.add_flag("chose_letter")


func _test_ending_scenarios() -> void:
	print("- ending computation")
	GameState.reset()
	_check(Game.compute_ending() == "ending_bad_cannot_stop", "nothing solved falls back to the bad ending")
	_check(Game.requirements_met([]), "empty requirements met")

	_fill_full_good_state()
	_check(GameState.clues.size() == ContentDB.all_clues().size(), "full state owns every clue (%d/%d)" % [GameState.clues.size(), ContentDB.all_clues().size()])
	_check(Game.compute_ending() == "ending_secret", "full good state -> secret ending")

	# True ending: everything needed for the confrontation, but no optional letter.
	GameState.reset()
	for ev_id in [
		"talk_ashwin", "talk_kishore", "talk_praveen", "inspect_register", "inspect_evp",
		"inspect_camera", "inspect_bathroom_note", "inspect_hairpin", "inspect_voice_note",
		"inspect_legal_notice", "grant_kiran_confession", "memory_childhood_done",
		"memory_college_done", "memory_betrayal_done",
	]:
		Game.apply_story_event(ev_id)
	GameState.solve_deduction("ded_recording")
	GameState.add_flag("kiran_confessed")
	GameState.add_flag("named_kiran")
	GameState.add_flag("calmed_amrutha")
	GameState.add_flag("remembered_dream")
	_check(not GameState.has_clue("nandu_unsent_letter"), "no letter in true-only state")
	_check(Game.compute_ending() == "ending_true", "good state without optional clues -> true ending")

	# Missing deduction on the true path keeps it from the good ending.
	GameState.deductions.erase("ded_recording")
	_check(Game.compute_ending() == "ending_bad_cannot_stop", "true path without ded_recording is not enough")
	GameState.solve_deduction("ded_recording")
	_check(Game.compute_ending() == "ending_true", "deduction restored -> true")

	# Missing lamp lesson can never satisfy either good ending.
	GameState.clues.erase("lamp_lesson")
	_check(Game.compute_ending() == "ending_bad_cannot_stop", "no lamp lesson -> no good ending")

	# Wrong-person path (chosen at Beat 1, before the calming flags exist).
	_fill_pre_finale_state()
	GameState.add_flag("bad_wrong_person")
	_check(Game.compute_ending() == "ending_bad_wrong_person", "wrong person flag -> wrong person ending")

	# Surrender path (chosen at Beat 2; the game passes the ending id directly).
	_fill_pre_finale_state()
	GameState.add_flag("bad_victim")
	_check(Game.compute_ending() == "ending_bad_victim", "surrender flag -> victim ending")
	GameState.add_flag("bad_cannot_stop")
	_check(Game.compute_ending() == "ending_bad_cannot_stop", "cannot-stop outranks the victim flag")

	# "Take her" from Beat 2 is the fire ending, even with every clue found.
	_fill_pre_finale_state()
	GameState.add_flag("bad_cannot_stop")
	_check(Game.compute_ending() == "ending_bad_cannot_stop", "take-her -> fire ending")

	# Secret needs the notebook note specifically.
	_fill_full_good_state()
	GameState.clues.erase("kiran_note")
	_check(Game.compute_ending() != "ending_secret", "secret ending needs kiran_note")
	_check(Game.compute_ending() == "ending_true", "without kiran_note it degrades to true")
	GameState.clues.erase("kiran_recording")
	_check(Game.compute_ending() != "ending_secret", "secret needs the recording clues")

	# The Red File thread: the Secret Ending needs the folder and all five cards.
	_fill_full_good_state()
	_check(Game.requirements_met(["clue:red_file", "clue:red_card_keep", "clue:red_card_report", "clue:red_card_trust", "clue:red_card_never_pay", "clue:red_card_stop_spread"]), "full state holds the Red File and every card")
	for cid in ["red_file"] + ContentDB.RED_CARD_IDS:
		_fill_full_good_state()
		GameState.clues.erase(str(cid))
		_check(Game.compute_ending() != "ending_secret", "secret ending needs %s" % cid)
		_check(Game.compute_ending() == "ending_true", "without %s it degrades to the true ending" % cid)
	# True ending does not require the Red File cards (they are optional learning).
	GameState.reset()
	for ev_id in [
		"talk_ashwin", "talk_kishore", "talk_praveen", "inspect_register", "inspect_evp",
		"inspect_camera", "inspect_bathroom_note", "inspect_hairpin", "inspect_voice_note",
		"inspect_legal_notice", "grant_kiran_confession", "memory_childhood_done",
		"memory_college_done", "memory_betrayal_done",
	]:
		Game.apply_story_event(ev_id)
	GameState.solve_deduction("ded_recording")
	GameState.add_flag("kiran_confessed")
	GameState.add_flag("named_kiran")
	GameState.add_flag("calmed_amrutha")
	GameState.add_flag("remembered_dream")
	_check(not GameState.has_clue("red_card_keep") and Game.compute_ending() == "ending_true", "true ending needs no Red File cards")

	# Token kinds.
	GameState.reset()
	GameState.add_clue("lamp_lesson")
	GameState.add_flag("memory_childhood")
	GameState.add_clue("guest_register")
	_check(Game.requirements_met(["clue:lamp_lesson", "lesson:lamp", "memory:memory_childhood", "flag:memory_childhood"]), "token kinds resolve")
	_check(not Game.requirements_met(["clue:not_a_clue"]), "missing clue fails")
	_check(not Game.requirements_met(["flag:not_a_flag"]), "missing flag fails")
	_check(not Game.requirements_met(["deduction:ded_motive"]), "missing deduction fails")
	_check(Game.requirements_met(["optional_all"]) == false, "optional_all incomplete")

	# Simulate what the finale's "good beats" set on top of the pre-finale state.
	_fill_full_good_state()
	_check(Game.requirements_met(ContentDB.ending("ending_secret").get("requires", [])), "secret requirements all satisfied by full state")
	_check(Game.requirements_met(ContentDB.ending("ending_true").get("requires", [])), "true requirements all satisfied by full state")
	GameState.reset()


func _fill_pre_finale_state() -> void:
	GameState.reset()
	for ev_id in [
		"talk_ashwin", "talk_kishore", "talk_praveen", "inspect_register", "inspect_ashwin_notes",
		"inspect_evp", "inspect_camera", "inspect_bathroom_note", "inspect_hairpin",
		"inspect_pool_notice", "inspect_kishore_phone", "inspect_voice_note", "inspect_legal_notice",
		"inspect_nandu_letter", "inspect_kiran_note", "grant_kiran_confession",
		"memory_childhood_done", "memory_college_done", "memory_betrayal_done", "memory_letter_done",
		"inspect_red_file", "inspect_red_card_keep", "inspect_red_card_report",
		"inspect_red_card_trust", "inspect_red_card_never_pay", "inspect_red_card_stop_spread",
	]:
		Game.apply_story_event(ev_id)
	GameState.solve_deduction("ded_motive")
	GameState.solve_deduction("ded_recording")
	GameState.chapter = 6
	GameState.add_flag("kiran_confessed")
	GameState.add_flag("ready_for_finale")


func _test_deaths() -> void:
	print("- deaths")
	# ContentDB exposes deaths individually via death(id); check the known ones.
	for did in ["death_mirror", "death_pool", "death_final_force"]:
		var d := ContentDB.death(did)
		_check(not d.is_empty(), "death %s exists" % did)
		for f in ["title", "cause", "hint", "hint_clue", "chapter", "spawn"]:
			_check(d.has(f), "death %s has %s" % [did, f])
		_check(not ContentDB.clue(str(d.get("hint_clue", ""))).is_empty(), "death %s hint clue exists" % did)
		_check(int(d.get("chapter", 0)) >= 1 and int(d.get("chapter", 0)) <= 6, "death %s chapter valid" % did)
		_check(str(d.get("hint", "")) != "" and str(d.get("cause", "")) != "", "death %s explains itself" % did)
	_check(ContentDB.death("death_mirror").get("hint_clue", "") == "bathroom_note", "mirror death ties to the covered-mirror note")
	_check(ContentDB.death("death_pool").get("hint_clue", "") == "pool_notice", "pool death ties to the pool notice")
	_check(ContentDB.death("death_final_force").get("hint_clue", "") == "lamp_lesson", "final force death ties to the lamp lesson")
