extends Node
## Automated test of the final confrontation: every ending, the "Return to the
## Dining Room" retry loop, the death in the finale, and the title's CONTINUE.
##
## Each run covers one scenario through the real game (title screen, checkpoint
## load, world, dialogue, choice menus, ending/death screens). Run all three:
##
##   Godot --headless --path rudra res://tests/test_endings.tscn -- --scenario=wrong_then_true
##   Godot --headless --path rudra res://tests/test_endings.tscn -- --scenario=force_death_retry
##   Godot --headless --path rudra res://tests/test_endings.tscn -- --scenario=wait_take_surrender
##
## The player's save slot and ending profile are backed up before the run and
## restored when it ends.

const TRACE := false
const HUB_FLAGS := [
	"kiran_arrived", "kiran_spoken", "kiran_confessed",
	"memory_childhood", "memory_college", "memory_betrayal",
	"reveal_amrutha", "reveal_nandu",
]
const BASE_CLUES := ["kiran_voice_note", "kiran_legal_notice"]

var scenario: String = "wrong_then_true"
var ui: UIManager = null
var plan: Array = []
var _prev: Dictionary = {"title": false, "death": false, "ending": false}
var _last_choice_node: int = 0
var _checks := 0
var _fail := 0
var _done := false
var _started_ms := 0
var _armed := false
var _boot_ok := false
var _backup_save := ""
var _backup_profile := ""

# Logs written by the driver at the moment a screen appears. Each entry also
# snapshots the game state at that instant, because the driver selects the next
# planned action immediately and the story moves on without waiting for _run().
var seen_titles := 0
var seen_deaths := 0
var seen_endings := 0
var title_log: Array = []
var death_log: Array = []
var ending_log: Array = []
var choice_log: Array = []
var line_log: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 3.0
	_started_ms = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--scenario="):
			scenario = str(a).substr("--scenario=".length())
	# Real playthrough: back up the player's save/profile and start clean.
	_backup_save = _read_text(SaveSystem.SAVE_PATH)
	_backup_profile = _read_text(SaveSystem.PROFILE_PATH)
	SaveSystem.clear_checkpoint()
	if FileAccess.file_exists(SaveSystem.PROFILE_PATH):
		DirAccess.remove_absolute(SaveSystem.PROFILE_PATH)
	GameState.endings_seen.clear()
	_seed_scenario()
	ui = null
	plan.append("continue")
	Game.boot(self)
	ui = Game.ui
	_boot_ok = Game._in_title and ui._title_open and ui._title_continue.visible
	_armed = true
	_run()


# =====================================================================
#  Checkpoint seeding (writes a save file, then forgets it in memory so the
#  only way into chapter 5 is the title screen's CONTINUE button)
# =====================================================================
func _seed_scenario() -> void:
	match scenario:
		"force_death_retry":
			# No memories, no lamp lesson, only the deduction proving the recording.
			_seed_checkpoint(5, ["kiran_arrived", "kiran_spoken", "kiran_confessed"], BASE_CLUES, ["ded_recording"])
		"wait_take_surrender":
			_seed_checkpoint(5, HUB_FLAGS, BASE_CLUES + ["lamp_lesson", "nandu_unsent_letter", "father_last_letter"], ["ded_recording", "ded_motive"])
		_:
			scenario = "wrong_then_true"
			_seed_checkpoint(5, HUB_FLAGS, BASE_CLUES + ["lamp_lesson"], ["ded_recording", "ded_motive"])


func _seed_checkpoint(chapter: int, flags: Array, clues: Array, deductions: Array) -> void:
	GameState.start_new()
	GameState.chapter = chapter
	for f in flags:
		GameState.add_flag(str(f))
	for c in clues:
		GameState.add_clue(str(c))
	for d in deductions:
		GameState.solve_deduction(str(d))
	SaveSystem.save_checkpoint()
	GameState.start_new()


# =====================================================================
#  Driver
# =====================================================================
func _process(_delta: float) -> void:
	if ui == null or not _armed:
		return
	if not _done and Time.get_ticks_msec() - _started_ms > 150000:
		printerr("  FAIL: watchdog fired (stuck for 150s)")
		_fail += 1
		_done = true
		_restore_backup()
		get_tree().quit(2)
		return
	# Auto-advance dialogue like a player pressing E: the first press finishes
	# the typewriter reveal, the next press moves on to the following line.
	if ui._dialogue_active and not ui._choices_active:
		if ui._line_active and ui._line_chars > 0 and ui._reveal_chars >= float(ui._line_chars):
			var t := str(ui._dlg_text.text)
			if line_log.is_empty() or str(line_log[line_log.size() - 1]) != t:
				line_log.append(t)
			if TRACE:
				print("      [dlg] %s | %s" % [str(ui._dlg_speaker.text), t.left(60).replace("\n", " ")])
		ui._advance_dialogue()
	_tick("title", ui._title_open)
	_check_choices()
	_tick("death", ui._death_open)
	_tick("ending", ui._ending_open)


## A choice menu can close and the next one open between two frames (e.g. the
## player picks "Not yet" and immediately talks to Kiran again), so menus are
## detected by identity of their newest button instead of a rising edge.
func _check_choices() -> void:
	if not ui._choices_active:
		_last_choice_node = 0
		return
	var n := ui._choices_box.get_child_count()
	if n == 0:
		return
	var newest := ui._choices_box.get_child(n - 1).get_instance_id()
	if TRACE and newest != _last_choice_node:
		print("      [menu] newest=%s last=%s n=%d" % [str(newest), str(_last_choice_node), n])
	if newest == _last_choice_node:
		return
	_last_choice_node = newest
	_handle_choices()


## State at the moment a screen appeared; the driver moves the story on right
## after a screen opens, so assertions use these snapshots, not live state.
func _state_snapshot() -> Dictionary:
	return {
		"chapter": GameState.chapter,
		"flags": GameState.flags.keys(),
		"deductions": GameState.deductions.duplicate(),
		"endings_seen": GameState.endings_seen.duplicate(),
		"confronting": Game._confronting,
		"ending_active": Game._ending_active,
		"transitioning": Game._transitioning,
		"dead": Game._dead,
		"in_title": Game._in_title,
		"flow": ui._flow_block,
		"checkpoint": SaveSystem.has_checkpoint(),
		"resort_mounted": Game.resort != null and is_instance_valid(Game.resort),
		"snapshot_flags": (Game._pre_finale_state.get("flags", {}) as Dictionary).keys(),
	}


func _tick(key: String, now: bool) -> void:
	var was: bool = bool(_prev.get(key, false))
	_prev[key] = now
	if not now or was or _done:
		return
	# Snapshot the state at the moment this screen appeared.
	var snap := _state_snapshot()
	match key:
		"title":
			seen_titles += 1
			snap["seen"] = str(ui._title_seen.text)
			snap["continue"] = ui._title_continue.visible
			title_log.append(snap)
		"death":
			seen_deaths += 1
			snap["title"] = str(ui._death_title.text)
			snap["hint"] = str(ui._death_hint.text)
			snap["clue"] = str(ui._death_clue.text)
			death_log.append(snap)
		"ending":
			seen_endings += 1
			snap["type"] = str(ui._ending_type.text)
			snap["title"] = str(ui._ending_title.text)
			snap["seen"] = str(ui._ending_seen.text)
			snap["stats"] = str(ui._ending_stats.text)
			snap["retry_visible"] = ui._ending_retry.visible
			snap["again_visible"] = ui._ending_again.visible
			ending_log.append(snap)
	var action := ""
	if plan.is_empty():
		_fail += 1
		printerr("  FAIL: unexpected %s screen with no planned action" % key)
		# Best-effort fallback so the run still ends with a report.
		if key == "choices":
			for b in _choice_buttons():
				if not bool(b["disabled"]):
					action = str(b["id"])
					break
		elif key == "title":
			action = "new"
		elif key == "death":
			action = "retry_death"
		elif key == "ending":
			action = "title"
		if action != "":
			plan.append(action)
	else:
		action = str(plan.pop_front())
	if key == "title" and action == "quit":
		# End of scenario: the driver quits by itself so failures set exit code.
		return
	if key == "choices":
		_handle_choices()
		return
	if action != "":
		ui._menu_action.emit(action)


func _handle_choices() -> void:
	if _done:
		return
	var snap := _state_snapshot()
	var action := ""
	if plan.is_empty():
		_fail += 1
		printerr("  FAIL: unexpected choices screen with no planned action (%s)" % _choice_title())
		for b in _choice_buttons():
			if not bool(b["disabled"]):
				action = str(b["id"])
				break
		if action != "":
			plan.append(action)
	else:
		action = str(plan.pop_front())
	var found := false
	var avail: Array = []
	var dis: Array = []
	for b in _choice_buttons():
		if not bool(b["disabled"]):
			avail.append(str(b["id"]))
		else:
			dis.append(str(b["id"]))
		if str(b["id"]) == action:
			found = not bool(b["disabled"])
	# Note: buttons of the previous menu are queue_freed when the new menu is
	# built, so they can still show up in this same frame. "avail" may
	# therefore contain ids of the previous prompt as well; assertions below
	# only test for membership of ids unique to the current prompt.
	snap["title"] = _choice_title()
	snap["picked"] = action
	snap["enabled"] = avail
	snap["disabled"] = dis
	choice_log.append(snap)
	if TRACE:
		print("      [choice] %s -> '%s'   enabled=%s" % [_choice_title(), action, str(avail)])
	if not found:
		_fail += 1
		printerr("  FAIL: planned choice '%s' is not an enabled option (enabled: %s)" % [action, str(avail)])
		if not avail.is_empty():
			action = str(avail[0])
	if action != "":
		ui._menu_action.emit(action)


## The newest title label. Older (queue_freed) labels may linger from the
## previous menu until the end of the frame, so the last one is the current.
func _choice_title() -> String:
	var t := ""
	for c in ui._choices_box.get_children():
		if c is Label:
			t = str(c.text)
	return t.replace("\n", " ")


func _choice_buttons() -> Array:
	var out: Array = []
	for c in ui._choices_box.get_children():
		if c is Button:
			var id := ""
			for conn in c.pressed.get_connections():
				var cb: Callable = conn["callable"]
				var bound: Array = cb.get_bound_arguments()
				if bound.size() > 0:
					id = str(bound[0])
			out.append({"id": id, "text": c.text, "disabled": c.disabled})
	return out


# =====================================================================
#  Wait / inspect helpers
# =====================================================================
func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if not cond:
		_fail += 1
		printerr("  FAIL: %s" % msg)
	return cond


func _step(label: String) -> void:
	print("  · %s" % label)


func _next_frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _wait_for(cond: Callable, timeout: float = 40.0, label: String = "") -> bool:
	var start := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - start > int(timeout * 1000.0):
			_fail += 1
			printerr("  FAIL: timeout waiting for %s (chapter=%d in_title=%s in_memory=%s confronting=%s dead=%s ending=%s transitioning=%s flow=%d dialogue=%s choices=%s card=%s endings=%d choices_logged=%d)" % [
				label, GameState.chapter, str(Game._in_title), str(Game._in_memory), str(Game._confronting),
				str(Game._dead), str(Game._ending_active), str(Game._transitioning), ui._flow_block,
				str(ui._dialogue_active), str(ui._choices_active), str(ui._card_active), seen_endings, choice_log.size()])
			return false
		await get_tree().process_frame
	return true


func _resort_idle() -> bool:
	return (not Game._in_title) and Game.in_play() and not Game._in_memory and not Game._confronting \
		and not Game._transitioning and not Game._dead and not Game._ending_active \
		and ui._flow_block == 0 and not ui._dialogue_active and not ui._choices_active \
		and not ui._card_active and not ui._death_open and not ui._ending_open and not ui._title_open


func _wait_resort(chapter: int, timeout: float = 45.0) -> bool:
	return await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == chapter, timeout, "resort chapter %d" % chapter)


func _wait_choices(n: int, timeout: float = 30.0) -> bool:
	return await _wait_for(func() -> bool: return choice_log.size() >= n, timeout, "choice #%d" % n)


func _use(id: String) -> bool:
	var world: Node = Game.world
	if world == null or not is_instance_valid(world):
		_fail += 1
		printerr("  FAIL: no world when triggering '%s'" % id)
		return false
	var it: Interactable = world._inter.get(id)
	if it == null:
		_fail += 1
		printerr("  FAIL: interactable '%s' not found" % id)
		return false
	if not it.available():
		_fail += 1
		printerr("  FAIL: interactable '%s' is not available (chapter=%d)" % [id, GameState.chapter])
		return false
	it.trigger()
	if TRACE:
		print("      [use] %s -> choices_active=%s children=%d flow=%d" % [id, str(ui._choices_active), ui._choices_box.get_child_count(), ui._flow_block])
	return true


func _choice_at(i: int) -> Dictionary:
	return choice_log[i] if i >= 0 and i < choice_log.size() else {}


func _enabled_of(i: int) -> Array:
	return _choice_at(i).get("enabled", [])


func _flag_at(entry: Dictionary, flag: String) -> bool:
	return (entry.get("flags", []) as Array).has(flag)


func _ending_at(i: int) -> Dictionary:
	return ending_log[i] if i >= 0 and i < ending_log.size() else {}


func _death_at(i: int) -> Dictionary:
	return death_log[i] if i >= 0 and i < death_log.size() else {}


func _title_at(i: int) -> Dictionary:
	return title_log[i] if i >= 0 and i < title_log.size() else {}


## True if a dialogue line containing `needle` was shown (logs keep BBCode).
func _line_logged(needle: String) -> bool:
	for l in line_log:
		if str(l).contains(needle):
			return true
	return false


func _continue_to_ch5() -> bool:
	_check(_boot_ok, "title offers CONTINUE when a checkpoint is on disk")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == 5 and GameState.has_flag("kiran_confessed"), 25.0, "continue -> chapter 5"), "CONTINUE restores the chapter 5 checkpoint")
	_check(seen_titles == 1 and line_log.is_empty(), "title was shown once before play, with no dialogue in between")
	_check(Game.resort != null and Game.resort.player != null and Game.resort.player.get_camera().current, "resort + camera active after CONTINUE")
	_check(Game.resort._inter["talk_kiran"].available(), "Kiran is available to talk to")
	_check(str(ui._obj_title.text) == "THE INVESTIGATION", "chapter 5 card title ('%s')" % str(ui._obj_title.text))
	_check(str(ui._obj_text.text).contains("Kiran has confessed"), "objective reflects the confession ('%s')" % str(ui._obj_text.text))
	return true


func _run() -> void:
	print("== RUDRA finale/ending test: %s ==" % scenario)
	await _next_frames(2)
	match scenario:
		"force_death_retry":
			await _scenario_force_death_retry()
		"wait_take_surrender":
			await _scenario_wait_take_surrender()
		_:
			await _scenario_wrong_then_true()
	await _finish()


# =====================================================================
#  Scenario 1: wrong name -> retry -> true ending -> Play Again
# =====================================================================
func _scenario_wrong_then_true() -> void:
	if not await _continue_to_ch5():
		return
	_check(str(_title_at(0).get("seen", "")).contains("0 / 5"), "fresh profile title shows 0 / 5 endings ('%s')" % str(_title_at(0).get("seen", "")))
	_check(GameState.has_deduction("ded_recording") and GameState.has_deduction("ded_motive"), "deductions restored from the checkpoint")
	_check(GameState.has_clue("lamp_lesson") and not GameState.has_clue("nandu_unsent_letter") and not GameState.has_clue("father_last_letter"), "seeded clues restored from the checkpoint")
	_check(GameState.has_flag("memory_childhood") and GameState.has_flag("memory_college") and GameState.has_flag("memory_betrayal") and not GameState.has_flag("memory_last_letter"), "seeded memory flags restored")
	_check(not GameState.has_flag("ready_for_finale") and not Game._confronting, "finale has not started yet")

	# Hub -> ready -> first confrontation (full opening) -> name the wrong person.
	_step("ready -> first confrontation -> wrong name")
	plan.append_array(["ready", "nandu", "retry_confrontation", "kiran", "lamp", "name", "again"])
	_check(_use("talk_kiran"), "trigger talk_kiran (post-confession hub)")
	_check(await _wait_choices(1), "post-confession hub appears")
	_check(str(_choice_at(0).get("title", "")).contains("Are you ready to face"), "hub prompt ('%s')" % str(_choice_at(0).get("title", "")))
	_check(_enabled_of(0) == ["ready", "wait"], "hub offers exactly ready / wait (got %s)" % str(_enabled_of(0)))
	_check(await _wait_choices(2), "beat 1 choice appears")
	_check(str(_choice_at(1).get("title", "")) == "Name who did this to you, Amrutha.", "beat 1 prompt ('%s')" % str(_choice_at(1).get("title", "")))
	for id in ["kiran", "nandu", "college", "amrutha"]:
		_check(_enabled_of(1).has(id), "beat 1 option '%s' enabled" % id)
	_check(_line_logged("Every lamp in Nilaya Sands goes out at once."), "first confrontation plays finale_intro")
	_check(_line_logged("You said you would stay."), "first confrontation plays Amrutha's intro line")
	_check(not _line_logged("The dining room settles around you again"), "first confrontation does not use the retry opening")
	_check(int(_choice_at(1).get("chapter", 0)) == 6 and bool(_choice_at(1).get("confronting", false)) and int(_choice_at(1).get("flow", -1)) == 0, "confrontation is live with a free flow block")
	_check(await _wait_for(func() -> bool: return seen_endings >= 1, 30.0, "wrong-name ending"), "naming the wrong person reaches an ending")
	var e0 := _ending_at(0)
	_check(str(e0.get("type", "")) == "BAD ENDING", "wrong name: BAD ENDING (got '%s')" % str(e0.get("type", "")))
	_check(str(e0.get("title", "")) == "The Wrong Name", "wrong name: The Wrong Name (got '%s')" % str(e0.get("title", "")))
	_check(str(e0.get("seen", "")).contains("1 / 5"), "wrong name: 1 / 5 discovered ('%s')" % str(e0.get("seen", "")))
	_check(bool(e0.get("retry_visible", false)) and not bool(e0.get("again_visible", true)), "bad ending offers retry, hides Play Again")
	_check(str(e0.get("stats", "")).contains("Clues 3 / %d" % GameState.total_clues()), "wrong-name stats: 3 clues ('%s')" % str(e0.get("stats", "")))
	_check((e0.get("endings_seen", []) as Array) == ["ending_bad_wrong_person"], "profile recorded ending_bad_wrong_person ('%s')" % str(e0.get("endings_seen", [])))
	_check(_flag_at(e0, "bad_wrong_person") and not _flag_at(e0, "named_kiran"), "wrong name sets bad_wrong_person only")

	# Return to the Dining Room: snapshot restored, shorter retry opening.
	_step("retry after wrong name -> true ending")
	_check(await _wait_choices(3), "retry returns to beat 1")
	_check(_line_logged("The dining room settles around you again"), "retry plays the shorter finale_retry opening")
	var c2 := _choice_at(2)
	_check(str(c2.get("picked", "")) == "kiran", "planned retry pick was 'kiran'")
	_check(not _flag_at(c2, "bad_wrong_person"), "bad_wrong_person rolled back on retry")
	_check(not _flag_at(c2, "named_kiran") and not _flag_at(c2, "calmed_amrutha"), "confrontation flags rolled back on retry (snapshot taken before beat 1)")
	_check(not (c2.get("snapshot_flags", []) as Array).has("named_kiran"), "pre-finale snapshot predates the confrontation")
	_check(_flag_at(c2, "ready_for_finale") and _flag_at(c2, "kiran_confessed"), "progress from before the confrontation is kept")
	_check((c2.get("deductions", []) as Array).has("ded_recording"), "deduction kept on retry")
	_check(int(c2.get("chapter", 0)) == 6 and bool(c2.get("confronting", false)) and not bool(c2.get("ending_active", true)) and not bool(c2.get("transitioning", true)), "confrontation restarted cleanly")
	_check(int(c2.get("flow", -1)) == 0, "flow block released during the retried choices (flow=%d)" % int(c2.get("flow", -1)))
	_check(await _wait_choices(4), "beat 2 choice appears")
	_check(str(_choice_at(3).get("title", "")).contains("They said it was a joke"), "beat 2 prompt ('%s')" % str(_choice_at(3).get("title", "")))
	_check(_enabled_of(3).has("lamp"), "lamp lesson option enabled with lamp_lesson")
	_check(_enabled_of(3).has("truth") and _enabled_of(3).has("force") and _enabled_of(3).has("take") and _enabled_of(3).has("surrender"), "other beat 2 options enabled")
	_check(await _wait_choices(5), "beat 3 choice appears")
	_check(str(_choice_at(4).get("title", "")) == "Tell her what she wanted to hear.", "beat 3 prompt ('%s')" % str(_choice_at(4).get("title", "")))
	_check(not _enabled_of(4).has("letter"), "letter option disabled without Nandu's unsent letter")
	_check(not _enabled_of(4).has("father"), "father option disabled without Appa's last letter")
	_check(_enabled_of(4).has("name"), "plain name option enabled")
	_check(await _wait_for(func() -> bool: return seen_endings >= 2, 30.0, "true ending"), "kind answer after the lamp lesson reaches the second ending")
	var e1 := _ending_at(1)
	_check(str(e1.get("type", "")) == "TRUE ENDING", "true ending: type TRUE ENDING (got '%s')" % str(e1.get("type", "")))
	_check(str(e1.get("title", "")) == "What the Sea Remembers", "true ending: title What the Sea Remembers (got '%s')" % str(e1.get("title", "")))
	_check(str(e1.get("seen", "")).contains("2 / 5"), "true ending: 2 / 5 discovered ('%s')" % str(e1.get("seen", "")))
	_check(bool(e1.get("again_visible", false)) and not bool(e1.get("retry_visible", true)), "good ending offers Play Again, hides retry")
	_check(str(e1.get("stats", "")).contains("Deductions 2 / 2"), "true ending stats: Deductions 2 / 2 ('%s')" % str(e1.get("stats", "")))
	_check(str(e1.get("stats", "")).contains("Memories 3 / 4"), "true ending stats: Memories 3 / 4 ('%s')" % str(e1.get("stats", "")))
	_check(str(e1.get("stats", "")).contains("Clues 3 / %d" % GameState.total_clues()), "true ending stats: Clues 3 / %d ('%s')" % [GameState.total_clues(), str(e1.get("stats", ""))])
	_check(_flag_at(e1, "named_kiran") and _flag_at(e1, "calmed_amrutha") and _flag_at(e1, "remembered_dream") and not _flag_at(e1, "bad_wrong_person"), "true ending state flags")
	_check((e1.get("endings_seen", []) as Array).size() == 2 and (e1.get("endings_seen", []) as Array).has("ending_true"), "profile records both endings ('%s')" % str(e1.get("endings_seen", [])))

	# Play Again starts a genuinely fresh run; endings persist across runs.
	_step("Play Again")
	_check(await _wait_resort(1), "Play Again starts a fresh playthrough at chapter 1")
	_check(GameState.clues.is_empty() and GameState.flags.is_empty() and GameState.deductions.is_empty(), "fresh state after Play Again")
	_check(GameState.chapter == 1 and GameState.started, "chapter 1, started")
	_check(Game._pre_finale_state.is_empty() and not Game._confronting, "pre-finale snapshot cleared on a new game")
	_check(GameState.endings_seen.size() == 2 and GameState.endings_seen.has("ending_bad_wrong_person") and GameState.endings_seen.has("ending_true"), "endings survive Play Again ('%s')" % str(GameState.endings_seen))
	var prof: Dictionary = SaveSystem._read_json(SaveSystem.PROFILE_PATH)
	_check(prof.get("endings_seen", []).size() == 2, "profile file holds both endings")
	_check(SaveSystem.has_checkpoint(), "new playthrough autosaved a fresh checkpoint")


# =====================================================================
#  Scenario 2: force without the lesson kills; death retry resumes the
#  confrontation; then a wrong name -> title (checkpoint cleared)
# =====================================================================
func _scenario_force_death_retry() -> void:
	if not await _continue_to_ch5():
		return
	_check(not GameState.has_clue("lamp_lesson") and not GameState.has_flag("memory_childhood"), "seeded without the lamp lesson / memories")
	_check(GameState.has_deduction("ded_recording") and not GameState.has_deduction("ded_motive"), "seeded with only ded_recording")
	_step("ready -> beat 1 -> beat 2 'force' without lesson -> death")
	plan.append_array(["ready", "kiran", "force", "retry_death", "nandu", "title", "quit"])
	_check(_use("talk_kiran"), "trigger talk_kiran (post-confession hub)")
	_check(await _wait_choices(1), "hub appears")
	_check(await _wait_choices(2), "beat 1 appears")
	_check(_line_logged("Every lamp in Nilaya Sands goes out at once."), "first confrontation opens with finale_intro")
	_check(not _line_logged("The dining room settles around you again"), "first confrontation does not use the retry opening")
	_check(await _wait_choices(3), "beat 2 appears")
	_check(str(_choice_at(2).get("title", "")).contains("They said it was a joke"), "beat 2 prompt shows ('%s')" % str(_choice_at(2).get("title", "")))
	_check(_flag_at(_choice_at(2), "named_kiran"), "proven 'Kiran' sets named_kiran before beat 2")
	_check(not _enabled_of(2).has("lamp"), "lamp option is disabled without the lamp lesson (enabled: %s)" % str(_enabled_of(2)))
	_check(_choice_at(2).get("disabled", []).has("lamp"), "lamp option is shown as locked")
	_check(_enabled_of(2).has("force"), "force option is enabled (the deadly choice)")
	_check(await _wait_for(func() -> bool: return seen_deaths >= 1, 20.0, "force death screen"), "'Leave this place. Now.' without the lesson is fatal")
	var d0 := _death_at(0)
	_check(str(d0.get("title", "")) == "A Lamp Does Not Fight the Dark", "death title (got '%s')" % str(d0.get("title", "")))
	_check(str(d0.get("hint", "")).contains("father taught her"), "death hint explains the lesson ('%s')" % str(d0.get("hint", "")))
	_check(str(d0.get("clue", "")).contains("A Lamp in the Dark"), "death screen points at the lamp-lesson memory clue ('%s')" % str(d0.get("clue", "")))
	_check(bool(d0.get("dead", false)) and bool(d0.get("confronting", false)), "death happened inside the confrontation")

	_step("retry death -> confrontation restarts with finale_retry")
	_check(await _wait_choices(4), "death retry returns to beat 1")
	var c3 := _choice_at(3)
	_check(not bool(c3.get("dead", true)) and bool(c3.get("confronting", false)) and int(c3.get("chapter", 0)) == 6 and not bool(c3.get("ending_active", true)), "alive again in the retried confrontation")
	_check(int(c3.get("flow", -1)) == 0, "flow block released after the death retry (flow=%d)" % int(c3.get("flow", -1)))
	_check(not _flag_at(c3, "named_kiran"), "named_kiran rolled back by the death retry")
	_check(not (c3.get("snapshot_flags", []) as Array).has("named_kiran"), "snapshot predates the confrontation flags")
	_check((c3.get("deductions", []) as Array).has("ded_recording") and _flag_at(c3, "ready_for_finale") and _flag_at(c3, "kiran_confessed"), "pre-finale progress kept after the death retry")
	_check(_line_logged("The dining room settles around you again"), "death retry plays the shorter finale_retry opening")
	_check(not _line_logged("Try again. Kindly, this time."), "without the lesson 'force' goes straight to the death screen (no second chance lines)")
	_check(seen_deaths == 1, "exactly one death")

	_step("wrong name -> ending -> title")
	_check(await _wait_for(func() -> bool: return seen_endings >= 1, 30.0, "wrong-name ending"), "naming the wrong person reaches an ending")
	var e0 := _ending_at(0)
	_check(str(e0.get("type", "")) == "BAD ENDING" and str(e0.get("title", "")) == "The Wrong Name", "ending is The Wrong Name (got %s / %s)" % [str(e0.get("type", "")), str(e0.get("title", ""))])
	_check(str(e0.get("seen", "")).contains("1 / 5"), "ending shows 1 / 5 discovered ('%s')" % str(e0.get("seen", "")))
	_check(str(e0.get("stats", "")).contains("Deductions 1 / 2") and str(e0.get("stats", "")).contains("Memories 0 / 4"), "ending stats reflect the seeded state ('%s')" % str(e0.get("stats", "")))
	_check(not bool(e0.get("checkpoint", true)), "checkpoint cleared as the ending opens")
	_check((e0.get("endings_seen", []) as Array) == ["ending_bad_wrong_person"], "profile recorded ending_bad_wrong_person ('%s')" % str(e0.get("endings_seen", [])))
	_check(await _wait_for(func() -> bool: return title_log.size() == 2, 15.0, "back at title"), "Return to Title returns to the title screen")
	var t1 := _title_at(1)
	_check(not bool(t1.get("continue", true)), "CONTINUE hidden after the ending cleared the checkpoint")
	_check(not bool(t1.get("checkpoint", true)), "no checkpoint remains after ending -> title")
	_check(str(t1.get("seen", "")).contains("1 / 5"), "title shows 1 / 5 endings discovered ('%s')" % str(t1.get("seen", "")))
	_check(not bool(t1.get("confronting", true)) and not bool(t1.get("resort_mounted", true)), "world torn down and confrontation over at the title")


# =====================================================================
#  Scenario 3: wait -> ready -> truth -> surrender (bad) -> retry -> take
#  (bad) -> retry -> force (safe with lesson) -> lamp -> letter (true)
# =====================================================================
func _scenario_wait_take_surrender() -> void:
	if not await _continue_to_ch5():
		return
	_check(GameState.has_clue("lamp_lesson") and GameState.has_clue("nandu_unsent_letter") and GameState.has_clue("father_last_letter"), "seeded with lesson + letters")
	_check(GameState.has_deduction("ded_recording") and GameState.has_deduction("ded_motive"), "seeded with both deductions")
	_step("hub: 'Not yet' returns to play, then 'ready' starts the finale")
	plan.append_array(["wait", "ready", "kiran", "truth", "surrender", "retry_confrontation", "kiran", "take", "retry_confrontation", "kiran", "force", "lamp", "letter", "title", "quit"])
	_check(_use("talk_kiran"), "trigger talk_kiran (post-confession hub)")
	_check(await _wait_choices(1), "hub appears")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == 5, 10.0, "idle after 'wait'"), "'Not yet' returns to chapter 5 play")
	_check(not GameState.has_flag("ready_for_finale") and not Game._confronting, "'wait' does not commit to the finale")
	_check(str(ui._obj_text.text).contains("Kiran has confessed"), "objective still points at Kiran after 'wait'")
	_check(_use("talk_kiran"), "trigger talk_kiran again")
	_check(await _wait_choices(2), "hub appears again")
	_check(await _wait_choices(3), "beat 1 appears after 'ready'")
	_check(_line_logged("Every lamp in Nilaya Sands goes out at once."), "confrontation opens with finale_intro")
	_check(await _wait_choices(4), "beat 2 appears after proven 'Kiran'")
	_check(str(_choice_at(3).get("title", "")).contains("They said it was a joke"), "beat 2 prompt ('%s')" % str(_choice_at(3).get("title", "")))

	_step("beat 2: truth -> re-ask -> surrender -> bad ending")
	_check(await _wait_choices(5), "'truth' without the lesson is gently re-asked (beat 2 again)")
	_check(seen_deaths == 0 and seen_endings == 0, "no death and no ending from 'truth'")
	_check(await _wait_for(func() -> bool: return seen_endings >= 1, 30.0, "surrender ending"), "surrendering reaches an ending")
	var e0 := _ending_at(0)
	_check(str(e0.get("type", "")) == "BAD ENDING" and str(e0.get("title", "")) == "The Quiet Below", "surrender -> The Quiet Below, BAD ENDING (got %s / %s)" % [str(e0.get("type", "")), str(e0.get("title", ""))])
	_check(str(e0.get("seen", "")).contains("1 / 5"), "surrender ending: 1 / 5 discovered ('%s')" % str(e0.get("seen", "")))
	_check(bool(e0.get("retry_visible", false)) and not bool(e0.get("again_visible", true)), "bad ending offers retry, hides Play Again")
	_check(seen_deaths == 0, "surrendering is an ending, not a death")
	_check(_flag_at(e0, "bad_victim") and not _flag_at(e0, "calmed_amrutha"), "surrender sets bad_victim (not calmed)")

	_step("retry after surrender -> take her -> bad ending")
	_check(await _wait_choices(6), "retry after surrender returns to beat 1")
	var c5 := _choice_at(5)
	_check(not _flag_at(c5, "bad_victim") and not _flag_at(c5, "named_kiran"), "bad_victim / named_kiran rolled back on retry")
	_check(not _flag_at(c5, "calmed_amrutha") and not _flag_at(c5, "bad_cannot_stop"), "no lingering calmed / cannot_stop flags")
	_check(int(c5.get("flow", -1)) == 0 and bool(c5.get("confronting", false)) and not bool(c5.get("ending_active", true)), "confrontation restarted cleanly after surrender")
	_check(_line_logged("The dining room settles around you again"), "surrender retry plays the shorter finale_retry opening")
	_check(await _wait_choices(7), "beat 2 appears on the second retry")
	_check(await _wait_for(func() -> bool: return seen_endings >= 2, 30.0, "take ending"), "'Take her' reaches an ending")
	var e1 := _ending_at(1)
	_check(str(e1.get("type", "")) == "BAD ENDING" and str(e1.get("title", "")) == "The Fire Takes the House", "take her -> The Fire Takes the House, BAD ENDING (got %s / %s)" % [str(e1.get("type", "")), str(e1.get("title", ""))])
	_check(str(e1.get("seen", "")).contains("2 / 5"), "take ending: 2 / 5 discovered ('%s')" % str(e1.get("seen", "")))
	_check(_flag_at(e1, "bad_cannot_stop") and not _flag_at(e1, "bad_victim"), "take her sets bad_cannot_stop only")
	_check((e1.get("endings_seen", []) as Array).has("ending_bad_victim") and (e1.get("endings_seen", []) as Array).has("ending_bad_cannot_stop"), "both bad endings recorded ('%s')" % str(e1.get("endings_seen", [])))

	_step("retry after take -> force (safe) -> lamp -> letter -> true ending")
	_check(await _wait_choices(8), "retry after take returns to beat 1")
	var c7 := _choice_at(7)
	_check(not _flag_at(c7, "bad_cannot_stop") and not _flag_at(c7, "named_kiran"), "bad_cannot_stop / named_kiran rolled back on retry")
	_check(int(c7.get("flow", -1)) == 0 and bool(c7.get("confronting", false)) and not bool(c7.get("ending_active", true)), "confrontation restarted cleanly after take")
	_check(await _wait_choices(9), "beat 2 appears on the third run")
	_check(_enabled_of(8).has("lamp") and _enabled_of(8).has("force"), "lamp and force enabled with the lesson on the third run")
	_check(await _wait_choices(10), "'force' with the lesson re-asks instead of killing (beat 2 again)")
	_check(seen_deaths == 0, "'force' with the lamp lesson is not fatal")
	_check(_line_logged("He told me a lamp does not fight the dark."), "'force' with the lesson plays the reprimand lines")
	_check(await _wait_choices(11), "beat 3 appears after 'lamp'")
	_check(_enabled_of(10).has("letter") and _enabled_of(10).has("father") and _enabled_of(10).has("name"), "letter, father and name all enabled at beat 3 (enabled: %s)" % str(_enabled_of(10)))
	_check(await _wait_for(func() -> bool: return seen_endings >= 3, 30.0, "letter ending"), "the letter after the lamp lesson reaches the good ending")
	var e2 := _ending_at(2)
	_check(str(e2.get("type", "")) == "TRUE ENDING" and str(e2.get("title", "")) == "What the Sea Remembers", "good ending: TRUE ENDING / What the Sea Remembers (got %s / %s)" % [str(e2.get("type", "")), str(e2.get("title", ""))])
	_check(str(e2.get("seen", "")).contains("3 / 5"), "good ending: 3 / 5 discovered ('%s')" % str(e2.get("seen", "")))
	_check(bool(e2.get("again_visible", false)) and not bool(e2.get("retry_visible", true)), "good ending offers Play Again, hides retry")
	_check(str(e2.get("stats", "")).contains("Deductions 2 / 2") and str(e2.get("stats", "")).contains("Memories 3 / 4"), "good ending stats ('%s')" % str(e2.get("stats", "")))
	_check(str(e2.get("stats", "")).contains("Clues 5 / %d" % GameState.total_clues()), "good ending stats: 5 clues ('%s')" % str(e2.get("stats", "")))
	_check(not _flag_at(e2, "bad_cannot_stop") and _flag_at(e2, "chose_letter") and _flag_at(e2, "calmed_amrutha"), "chose_letter + calmed_amrutha without bad_cannot_stop")
	_check((e2.get("endings_seen", []) as Array).size() == 3 and (e2.get("endings_seen", []) as Array).has("ending_true"), "three endings recorded in the profile ('%s')" % str(e2.get("endings_seen", [])))
	_check(await _wait_for(func() -> bool: return title_log.size() == 2, 15.0, "back at title"), "Return to Title returns to the title screen")
	var t1 := _title_at(1)
	_check(not bool(t1.get("continue", true)), "CONTINUE hidden after the ending cleared the checkpoint")
	_check(not bool(t1.get("checkpoint", true)), "no checkpoint remains after ending -> title")
	_check(str(t1.get("seen", "")).contains("3 / 5"), "title shows 3 / 5 endings discovered ('%s')" % str(t1.get("seen", "")))


# =====================================================================
#  Backup / finish
# =====================================================================
func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func _restore_backup() -> void:
	_restore_file(SaveSystem.SAVE_PATH, _backup_save)
	_restore_file(SaveSystem.PROFILE_PATH, _backup_profile)
	GameState.endings_seen.clear()
	var parsed = JSON.parse_string(_backup_profile) if _backup_profile != "" else null
	if parsed is Dictionary:
		for e in parsed.get("endings_seen", []):
			GameState.endings_seen.append(str(e))


func _restore_file(path: String, text: String) -> void:
	if text == "":
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


func _finish() -> void:
	if _done:
		return
	_done = true
	await _next_frames(3)
	_restore_backup()
	print("choices: %s" % str(choice_log.map(func(c): return "%s->%s" % [str(c["title"]).left(26), str(c["picked"])])))
	print("deaths: %s" % str(death_log.map(func(d): return str(d["title"]))))
	print("endings: %s" % str(ending_log.map(func(e): return "%s | %s | %s" % [str(e["type"]), str(e["title"]), str(e["seen"])])))
	print("== %d checks, %d failures ==" % [_checks, _fail])
	if _fail == 0:
		print("FINALE TEST PASSED (%s)" % scenario)
	else:
		printerr("FINALE TEST FAILED (%s)" % scenario)
	await _next_frames(2)
	get_tree().quit(1 if _fail > 0 else 0)
