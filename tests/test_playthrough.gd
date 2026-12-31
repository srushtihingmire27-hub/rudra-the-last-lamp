extends Node
## Automated end-to-end playthrough of RUDRA — Case 07: The Last Lamp.
## Boots the real game (UI + worlds + audio), then drives the real menus,
## dialogue, choices, interactables, memories, deaths and confrontation by
## injecting the same actions a player's clicks/keys would produce. Nothing
## in the game is bypassed: every story state change comes from its normal
## gameplay code path.
##
## Run:  Godot --headless --path rudra res://tests/test_playthrough.tscn
## Note: this is a real playthrough (it writes and clears the normal save
## checkpoint and ending profile under user://), so the test backs both files
## up before it starts and restores them when it finishes or times out.
## The exit code is 0 when every check passes, 1 on a failed check, 2 when
## the watchdog fires.

## Set to true for a verbose dialogue/choice trace while debugging the test.
const TRACE := false

var ui: UIManager = null
var plan: Array = []
var _prev: Dictionary = {"title": false, "choices": false, "death": false, "ending": false}
var _checks := 0
var _fail := 0
var _done := false

# Observations made by the driver while the scenario runs.
var seen_deaths := 0
var seen_endings := 0
var seen_titles := 0
var seen_choices: Array = []
var title_log: Array = []
var ending_log: Array = []
var death_log: Array = []
var _started_ms: int = 0
var _armed: bool = false
var _boot_ok: bool = false
var _backup_save: String = ""
var _backup_profile: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 3.0
	_started_ms = Time.get_ticks_msec()
	# This is a real playthrough: back up the player's checkpoint/profile and
	# start from a clean slate, then restore the backup when the test ends.
	_backup_save = _read_text(SaveSystem.SAVE_PATH)
	_backup_profile = _read_text(SaveSystem.PROFILE_PATH)
	SaveSystem.clear_checkpoint()
	if FileAccess.file_exists(SaveSystem.PROFILE_PATH):
		DirAccess.remove_absolute(SaveSystem.PROFILE_PATH)
	GameState.endings_seen.clear()
	ui = null
	# The title screen is already up as soon as Game.boot() runs, so queue the
	# first planned action before booting.
	plan.append("new")
	Game.boot(self)
	ui = Game.ui
	_boot_ok = Game._in_title and ui._title_open and not ui._title_continue.visible
	_armed = true
	_run()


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


func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if not cond:
		_fail += 1
		printerr("  FAIL: %s" % msg)
	return cond


func _process(_delta: float) -> void:
	if ui == null or not _armed:
		return
	if not _done and Time.get_ticks_msec() - _started_ms > 100000:
		printerr("  FAIL: playthrough watchdog fired (stuck for 100s)")
		_fail += 1
		_done = true
		_restore_backup()
		get_tree().quit(2)
		return
	# Auto-advance dialogue: first press completes the typewriter reveal, the
	# next press moves to the following line.
	if ui._dialogue_active and not ui._choices_active:
		if TRACE and ui._line_active and ui._line_chars > 0 and ui._reveal_chars >= float(ui._line_chars):
			print("      [dlg] %s | %s" % [str(ui._dlg_speaker.text), ui._dlg_text.text.left(60).replace("\n", " ")])
		ui._advance_dialogue()
	_tick("title", ui._title_open)
	_tick("choices", ui._choices_active)
	_tick("death", ui._death_open)
	_tick("ending", ui._ending_open)


func _tick(key: String, now: bool) -> void:
	var was: bool = bool(_prev.get(key, false))
	_prev[key] = now
	if not now or was:
		return
	match key:
		"title":
			seen_titles += 1
			title_log.append({"seen": str(ui._title_seen.text), "continue": ui._title_continue.visible})
		"death":
			seen_deaths += 1
			death_log.append(str(ui._death_title.text))
		"ending":
			seen_endings += 1
			ending_log.append({"type": str(ui._ending_type.text), "title": str(ui._ending_title.text), "seen": str(ui._ending_seen.text), "stats": str(ui._ending_stats.text)})
	var action := ""
	if plan.is_empty():
		_fail += 1
		printerr("  FAIL: unexpected %s screen with no planned action" % key)
		# Best-effort fallback so the run can still finish and report.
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
	else:
		action = str(plan.pop_front())
	if key == "choices":
		var found := false
		var avail: Array = []
		for b in _choice_buttons():
			if not bool(b["disabled"]):
				avail.append(str(b["id"]))
			if str(b["id"]) == action:
				found = not bool(b["disabled"])
		seen_choices.append(action)
		if TRACE:
			print("      [choice] %s -> '%s'   enabled=%s" % [_last_choice_title(), action, str(avail)])
		if not found:
			_fail += 1
			printerr("  FAIL: planned choice '%s' is not an enabled option (enabled: %s)" % [action, str(avail)])
			if not avail.is_empty():
				action = str(avail[0])
	if action != "":
		ui._menu_action.emit(action)


func _last_choice_title() -> String:
	# The newest label is the current prompt; older (queue_freed) labels from
	# the previous menu may linger in the box until the end of the frame.
	var t := ""
	for c in ui._choices_box.get_children():
		if c is Label:
			t = str(c.text)
	return t.left(46).replace("\n", " ")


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
#  Wait helpers
# =====================================================================
func _wait_for(cond: Callable, timeout: float = 40.0, label: String = "") -> bool:
	var start := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - start > int(timeout * 1000.0):
			_fail += 1
			printerr("  FAIL: timeout waiting for %s (chapter=%d in_title=%s in_memory=%s confronting=%s dead=%s ending=%s transitioning=%s flow=%d dialogue=%s choices=%s card=%s)" % [
				label, GameState.chapter, str(Game._in_title), str(Game._in_memory), str(Game._confronting),
				str(Game._dead), str(Game._ending_active), str(Game._transitioning), ui._flow_block,
				str(ui._dialogue_active), str(ui._choices_active), str(ui._card_active)])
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


func _wait_memory(memory_id: String) -> bool:
	return await _wait_for(func() -> bool:
		return Game._in_memory and Game.memory != null and is_instance_valid(Game.memory) \
			and Game.memory.memory_id == memory_id and not Game._transitioning \
			and ui._flow_block == 0 and not ui._dialogue_active and ui._hud.visible, 30.0, "memory %s" % memory_id)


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
	return true


func _next_frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


# =====================================================================
#  Scenario
# =====================================================================
func _step(label: String) -> void:
	print("  · %s" % label)


func _run() -> void:
	print("== RUDRA automated playthrough ==")
	await _next_frames(2)
	_check(_boot_ok, "boots to the title screen (no CONTINUE on a fresh profile)")
	_check(seen_titles == 1, "title screen was presented once at boot")

	# ------------------------------------------------------------ New game
	_step("new game")
	_check(await _wait_resort(1), "NEW CASE reaches chapter 1 gameplay")
	_check(GameState.chapter == 1 and GameState.started, "state: chapter 1, started")
	_check(GameState.clues.is_empty() and GameState.flags.is_empty(), "state: fresh clues and flags")
	_check(ui._hud.visible, "HUD visible in resort play")
	_check(str(ui._obj_title.text) == "THE ARRIVAL", "objective shows chapter title (got '%s')" % str(ui._obj_title.text))
	_check(ui._obj_text.text.begins_with("Ask Ashwin"), "chapter 1 objective text set (got '%s')" % str(ui._obj_text.text))
	_check(Game.resort.player != null and Game.resort.player.get_camera().current, "resort player camera is current")
	_check(Game.resort.player.global_position.distance_to(ResortWorld.SPAWN_POINTS[1][0]) < 0.4, "player spawned at chapter 1 spawn")

	# ------------------------------------------------------------ Chapter 1
	_check(_use("talk_ashwin"), "trigger talk_ashwin")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_flag("talked_ashwin"), 15.0, "ashwin talked"), "Ashwin dialogue completes")
	_check(GameState.has_clue("ashwin_testimony"), "Ashwin testimony clue added")
	_check(GameState.chapter == 1, "still chapter 1 before reading the register")

	# Register -> chapter 2 transition (card + Ashwin's call)
	_step("chapter 1 -> 2")
	_check(_use("inspect_register"), "trigger inspect_register")
	_check(await _wait_resort(2), "chapter 1 -> 2 transition completes")
	_check(GameState.has_clue("guest_register"), "guest register clue added")
	_check(GameState.flags.has("saw_register"), "register flag set")
	_check(seen_titles == 1, "title was shown once so far")
	_check(str(ui._obj_title.text) == "THE HAUNTED RESORT", "objective now chapter 2 ('%s')" % str(ui._obj_title.text))

	# ------------------------------------------------------------ Chapter 2: deaths
	_step("chapter 2: mirror death")
	# Fair-death #1: covered mirror (state is restored from checkpoint on retry).
	_check(_use("inspect_bathroom_note"), "trigger inspect_bathroom_note")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("bathroom_note"), 15.0, "bathroom note read"), "bathroom note read")
	var deaths_before := seen_deaths
	plan.append("retry_death")
	_check(_use("pull_cloth"), "trigger pull_cloth")
	_check(await _wait_for(func() -> bool: return seen_deaths == deaths_before + 1, 10.0, "death_mirror screen"), "mirror death screen shown")
	_check(await _wait_for(func() -> bool: return death_log.size() > 0 and str(death_log[death_log.size() - 1]) == "Behind the Cloth", 5.0, "death title"), "mirror death title shown")
	_check(await _wait_resort(2), "returns to chapter 2 after mirror death retry")
	_check(GameState.has_clue("bathroom_note") and GameState.has_clue("guest_register"), "clues preserved across death retry")
	_check(not Game._dead and GameState.chapter == 2, "alive in chapter 2 after retry")
	_check(Game.resort.player.global_position.distance_to(ResortWorld.SPAWN_POINTS[2][0]) < 0.6, "respawned at chapter 2 spawn (at %s)" % str(Game.resort.player.global_position))

	# Pool notice (optional clue) then stepping on the rotten pool cover.
	_step("chapter 2: pool death")
	_check(_use("inspect_pool_notice"), "trigger inspect_pool_notice")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("pool_notice"), 15.0, "pool notice read"), "pool notice read")
	# Pool hazard is a real Area3D: teleport the player onto the cover and let physics fire.
	deaths_before = seen_deaths
	plan.append("retry_death")
	Game.resort.player.teleport(Vector3(12.0, 0.5, 13.0), 0.0)
	_check(await _wait_for(func() -> bool: return seen_deaths == deaths_before + 1, 12.0, "death_pool screen"), "pool death screen shown")
	_check(death_log.size() > 0 and str(death_log[death_log.size() - 1]) == "The Cover Gives Way", "pool death title shown")
	_check(await _wait_resort(2), "returns to chapter 2 after pool death retry")
	_check(Game._dead == false and GameState.chapter == 2, "alive in chapter 2 after pool retry")
	_check(Game.resort.player.global_position.distance_to(ResortWorld.SPAWN_POINTS[2][0]) < 0.6, "respawned at chapter 2 spawn after pool death")
	_check(GameState.has_clue("pool_notice"), "optional clue pool_notice preserved after death")

	# ------------------------------------------------------------ Chapter 2: evidence
	_step("chapter 2: evidence")
	# Optional hidden clues first.
	_check(_use("inspect_ashwin_notes"), "trigger inspect_ashwin_notes")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("ashwin_notes"), 15.0, "ashwin notes"), "Ashwin notes collected (optional)")
	# The Red File cards hidden in the rooms of people who stayed silent.
	_step("chapter 2: red cards")
	for id in ["inspect_red_card_keep", "inspect_red_card_report", "inspect_red_card_trust", "inspect_red_card_stop_spread"]:
		_check(_use(id), "trigger %s" % id)
		await _next_frames(2)
		_check(await _wait_for(func() -> bool: return _resort_idle() and not ui._dialogue_active, 15.0, id), "%s read" % id)
	_check(GameState.has_clue("red_card_keep") and GameState.has_clue("red_card_report") and GameState.has_clue("red_card_trust") and GameState.has_clue("red_card_stop_spread"), "four Red File cards collected in chapter 2")
	_check(not GameState.has_flag("red_cards_complete"), "red_cards_complete waits for all five cards")
	_check(Game.resort._red_card_visuals.size() == 5, "five red card visuals built")
	_check(not Game.resort._red_card_visuals["red_card_keep"].visible and Game.resort._red_card_visuals["red_card_never_pay"].visible, "read cards are hidden, unread cards stay visible")
	_check(_use("skimmer_pole"), "trigger skimmer_pole")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("kishore_phone"), 15.0, "kishore phone"), "Kishore's phone retrieved (optional)")
	# Required chapter 2 evidence.
	for id in ["talk_kishore", "talk_praveen", "inspect_evp", "inspect_hairpin", "inspect_camera"]:
		_check(_use(id), "trigger %s" % id)
		await _next_frames(2)
		_check(await _wait_for(func() -> bool: return _resort_idle() and not ui._dialogue_active and _card_active() == false, 15.0, id), "%s interaction completes" % id)
	_check(GameState.has_clue("kishore_testimony"), "kishore testimony clue")
	_check(GameState.has_clue("praveen_testimony"), "praveen testimony clue")
	_check(GameState.has_clue("evp_recording"), "evp recording clue")
	_check(GameState.has_clue("silver_hairpin"), "silver hairpin clue")
	_check(GameState.has_clue("camera_photo"), "camera photo clue")
	_check(GameState.has_flag("found_camera"), "found_camera flag")
	# The last required clue triggers the chapter 3 transition automatically.
	_check(await _wait_resort(3), "chapter 2 -> 3 transition completes")
	_check(str(ui._obj_title.text) == "AMRUTHA'S MEMORIES", "objective now chapter 3 ('%s')" % str(ui._obj_title.text))

	# ------------------------------------------------------------ Chapter 3: Memory I
	_step("chapter 3: memory I")
	_check(_use("lamp_spot"), "trigger lamp_spot")
	_check(await _wait_memory("memory_childhood"), "memory I starts")
	_check(Game.resort == null and Game.memory != null, "resort swapped out for MemoryWorld")
	_check(Game.memory.player.get_camera().current, "memory camera is current")
	_check(str(ui._obj_title.text) == "The Lamp", "memory objective title ('%s')" % str(ui._obj_title.text))
	_check(not Game.memory._inter["m1_lamp"].available(), "m1_lamp starts disabled")
	_use_memory("m1_appa")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m1_lamp"].available(), 15.0, "m1_lamp unlock"), "Appa interaction unlocks the lamp")
	_use_memory("m1_lamp")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m1_ink"].available(), 15.0, "m1_ink unlock"), "lamp interaction unlocks the notebook")
	_use_memory("m1_ink")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == 3 and Game.memory == null, 20.0, "back from memory I"), "memory I finishes and returns to resort")
	_check(GameState.has_flag("memory_childhood") and GameState.has_flag("reveal_amrutha"), "memory_childhood + reveal flags")
	_check(GameState.has_clue("lamp_lesson"), "lamp lesson clue granted")
	_check(Game.resort.player.get_camera().current, "resort camera is current again after memory")
	_check(Game.resort.player.global_position.distance_to(Vector3(-5.2, 0.1, 4.4)) < 2.5, "player returned near the lamp spot")
	_check(GameState.chapter == 3, "still chapter 3 after memory I")

	# ------------------------------------------------------------ Chapter 3: Memory II
	_step("chapter 3: memory II")
	_check(_use("photo_spot"), "trigger photo_spot")
	_check(await _wait_memory("memory_college"), "memory II starts")
	_use_memory("m2_nandu")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m2_desk"].available() and Game.memory._inter["m2_kiran"].available(), 15.0, "m2 desk unlock"), "Nandu interaction unlocks Kiran and the case notes")
	_use_memory("m2_desk")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m2_podium"].available(), 15.0, "m2 podium unlock"), "case notes unlock the podium")
	_use_memory("m2_podium")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == 3 and not Game._in_memory, 20.0, "back from memory II"), "memory II finishes and returns to resort")
	_check(GameState.has_flag("memory_college") and GameState.has_flag("reveal_nandu"), "memory_college + reveal_nandu flags")
	_check(GameState.has_clue("kiran_jealousy"), "kiran jealousy clue granted")
	_check(not GameState.has_flag("memory_betrayal"), "not yet memory III")

	# ------------------------------------------------------------ Chapter 3: Memory III
	_step("chapter 3: memory III")
	_check(_use("inspect_camera"), "trigger inspect_camera for memory III")
	_check(await _wait_memory("memory_betrayal"), "memory III starts")
	_check(Game.memory._step == 0, "memory III starts at the classroom door step")
	# Walk into the door trigger (Area3D with collision_mask 1) to fire _door_reached.
	Game.memory.player.teleport(Vector3(-1.45, 0.2, -2.1), 0.0)
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._step == 1 and not ui._dialogue_active, 15.0, "memory III door trigger"), "walking to the classroom door triggers the memory")
	_check(Game.memory._inter["m3_phone"].available(), "m3_phone enabled after the door scene")
	_use_memory("m3_phone")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m3_message"].available(), 15.0, "m3 message unlock"), "phone unlocks the group message")
	_use_memory("m3_message")
	_check(await _wait_for(func() -> bool: return Game.memory != null and is_instance_valid(Game.memory) and Game.memory._inter["m3_complaint"].available(), 15.0, "m3 complaint unlock"), "message unlocks the complaint")
	_use_memory("m3_complaint")
	# Finishing memory III should return to the resort and immediately advance to chapter 4.
	_check(await _wait_resort(4), "memory III -> chapter 4 transition completes")
	_check(GameState.has_flag("memory_betrayal"), "memory_betrayal flag")
	_check(GameState.has_clue("kiran_recording") and GameState.has_clue("kiran_message") and GameState.has_clue("grievance_dismissed"), "memory III grants its three recording clues")
	_check(str(ui._obj_title.text) == "THE BETRAYAL", "objective now chapter 4 ('%s')" % str(ui._obj_title.text))
	_check(Game.memory == null and Game.resort != null, "back in the resort for chapter 4")

	# ------------------------------------------------------------ Chapter 4: optional memory IV
	_step("chapter 4: optional memory IV")
	_check(_use("shore_bench"), "trigger shore_bench")
	_check(await _wait_memory("memory_last_letter"), "optional memory IV starts")
	_check(GameState.chapter == 4, "memory IV played in chapter 4")
	_use_memory("m4_letter")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.chapter == 4 and not Game._in_memory, 20.0, "back from memory IV"), "memory IV finishes and returns to resort")
	_check(GameState.has_flag("memory_last_letter"), "memory_last_letter flag")
	_check(GameState.has_clue("father_last_letter"), "father's last letter clue granted")
	_check(Game.resort.player.get_camera().current, "resort camera current after memory IV")

	# ------------------------------------------------------------ Chapter 4: staff room evidence
	_step("chapter 4: staff room evidence")
	_check(_use("inspect_nandu_letter"), "trigger inspect_nandu_letter")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("nandu_unsent_letter"), 15.0, "nandu letter"), "Nandu's unsent letter collected (optional hidden)")
	_check(GameState.chapter == 4, "still chapter 4 (one staff-room clue so far)")
	# The Red File folder on the old staff table, and the fifth card beside the
	# office phone — the fifth card triggers the whisper beat.
	_step("chapter 4: the Red File + fifth card")
	_check(_use("inspect_red_file"), "trigger inspect_red_file")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("red_file"), 15.0, "red file"), "The Red File collected")
	_check(GameState.has_flag("found_red_file"), "found_red_file flag set")
	_check(_use("inspect_red_card_never_pay"), "trigger inspect_red_card_never_pay")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_flag("red_cards_complete"), 20.0, "fifth red card beat"), "fifth Red File card completes the set (whisper beat plays)")
	_check(GameState.has_clue("red_card_never_pay") and GameState.has_flag("found_red_card_never_pay"), "fifth card clue + flag")
	_check(not Game._in_memory and not Game._confronting and GameState.chapter == 4, "whisper beat leaves the player in chapter 4")
	_check(GameState.chapter == 4, "still chapter 4 (red file + card were optional reading)")
	_check(_use("inspect_voice_note"), "trigger inspect_voice_note")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("kiran_voice_note"), 15.0, "voice note"), "Kiran's voice note clue collected")
	_check(GameState.chapter == 4, "still chapter 4 (voice note only)")
	_check(_use("inspect_legal_notice"), "trigger inspect_legal_notice")
	_check(await _wait_resort(5), "chapter 4 -> 5 transition completes")
	_check(GameState.has_clue("kiran_legal_notice") and GameState.has_flag("kiran_arrived"), "legal notice clue + kiran_arrived flag")
	_check(str(ui._obj_title.text) == "THE INVESTIGATION", "objective now chapter 5 ('%s')" % str(ui._obj_title.text))
	_check(Game.resort._inter["talk_kiran"].available(), "Kiran is now available to question")
	_check(Game.resort._inter["talk_kiran"]._marker != null and Game.resort._inter["talk_kiran"]._marker.visible, "Kiran has a marker in chapter 5")

	# ------------------------------------------------------------ Chapter 5: FIND HELP page
	_step("chapter 5: Find Help page")
	ui.open_notebook("Find Help")
	await _next_frames(2)
	_check(ui._nb_open and ui._nb_tab == "Find Help", "notebook opens on Find Help")
	var help_text := _nb_detail_text()
	_check(help_text.contains("FIND HELP") and help_text.contains("Keep the proof"), "Find Help leads with the first step")
	for needle in ["Report it", "Tell someone you trust", "Don't pay", "Stop it spreading"]:
		_check(help_text.contains(needle), "Find Help teaches step '%s'" % needle)
	for needle in ["112", "1930", "cybercrime.gov.in", "181", "1098", "15100", "14416"]:
		_check(help_text.contains(needle), "Find Help lists %s" % needle)
	_check(help_text.contains("5 / 5"), "Find Help counts the five red cards found")
	_check(help_text.contains("not legal advice"), "Find Help carries the general-information note")
	ui.close_notebook()
	await _next_frames(2)
	_check(not ui._nb_open and not Game.is_modal(), "Find Help closes back to play")

	# ------------------------------------------------------------ Chapter 5: notebook deductions
	_step("chapter 5: notebook deductions")
	ui.open_notebook("Deductions")
	await _next_frames(2)
	_check(ui._nb_open and ui._nb_tab == "Deductions", "notebook opens on Deductions")
	# Wrong deduction is rejected with feedback.
	ui._on_ded_option("ded_motive", "motive_nandu")
	ui._on_confirm_deduction("ded_motive")
	_check(not GameState.has_deduction("ded_motive"), "wrong motive is not accepted")
	_check(ui._nb_ded_wrong.has("ded_motive"), "wrong motive shows a hint")
	# Correct deductions through the real notebook UI.
	ui._on_ded_option("ded_motive", "motive_kiran")
	ui._on_confirm_deduction("ded_motive")
	_check(GameState.has_deduction("ded_motive"), "correct motive deduction solved through the notebook")
	ui._on_ded_option("ded_recording", "rec_kiran")
	ui._on_confirm_deduction("ded_recording")
	_check(GameState.has_deduction("ded_recording"), "correct recording deduction solved through the notebook")
	ui.close_notebook()
	await _next_frames(2)
	_check(not ui._nb_open and not Game.is_modal(), "notebook closed returns to play")

	# ------------------------------------------------------------ Chapter 5: Kiran
	_step("chapter 5: Kiran hub")
	plan.append_array(["where", "why", "voice", "legal", "confront"])
	_check(_use("talk_kiran"), "trigger talk_kiran")
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_flag("kiran_confessed") and GameState.has_clue("kiran_confession"), 30.0, "kiran confession"), "Kiran hub -> confession completes")
	_check(GameState.has_deduction("ded_recording"), "deduction still solved")
	_check(GameState.chapter == 5 and not Game._confronting, "still in chapter 5 after confession (finale waits for readiness)")
	_check(str(ui._obj_text.text).contains("Kiran has confessed"), "objective updates after confession ('%s')" % str(ui._obj_text.text))
	_check(ui._obj_text.text.contains("Kiran has confessed"), "objective label mentions confession")

	# Optional hidden clue in Kiran's notebook, then talk to her again.
	_step("chapter 5: kiran note + finale")
	_check(_use("inspect_kiran_note"), "trigger inspect_kiran_note")
	await _next_frames(2)
	_check(await _wait_for(func() -> bool: return _resort_idle() and GameState.has_clue("kiran_note"), 15.0, "kiran note"), "Kiran's margin note collected")
	_check(await _wait_for(func() -> bool: return _resort_idle(), 5.0, "idle before ready"), "idle before telling Kiran we are ready")
	plan.append_array(["ready", "kiran", "lamp", "letter", "title", "new"])
	_check(_use("talk_kiran"), "trigger talk_kiran for finale")
	_check(await _wait_for(func() -> bool: return seen_endings == 1, 45.0, "ending screen"), "final confrontation reaches the ending screen")
	_check(ending_log.size() == 1, "one ending screen shown")
	if ending_log.size() == 1:
		var e: Dictionary = ending_log[0]
		_check(str(e["type"]) == "SECRET ENDING", "ending type is SECRET ENDING (got '%s')" % str(e["type"]))
		_check(str(e["title"]) == "The Last Lamp", "ending title is The Last Lamp (got '%s')" % str(e["title"]))
		_check(str(e["seen"]).contains("1 / 5"), "ending screen shows 1 / 5 discovered (got '%s')" % str(e["seen"]))
		_check(str(e["stats"]).contains("Clues 28 / 28"), "ending stats show all 28 clues (got '%s')" % str(e["stats"]))
		_check(str(e["stats"]).contains("Optional clues 11 / 11"), "ending stats show all 11 optional clues (got '%s')" % str(e["stats"]))
		_check(str(e["stats"]).contains("Deductions 2 / 2"), "ending stats show both deductions (got '%s')" % str(e["stats"]))
		_check(str(e["stats"]).contains("Memories 4 / 4"), "ending stats show all memories (got '%s')" % str(e["stats"]))
	_check(GameState.endings_seen.has("ending_secret"), "ending_secret recorded in profile")
	var profile: Dictionary = SaveSystem._read_json(SaveSystem.PROFILE_PATH)
	_check(profile.get("endings_seen", []).has("ending_secret"), "ending_secret written to profile file")
	_check(not SaveSystem.has_checkpoint(), "checkpoint cleared after the ending")

	# Ending screen button "Return to Title" was planned; the driver then picks
	# NEW CASE on the second title screen. The title snapshot is captured when
	# the title opens (it is closed again by the planned "new" action).
	_check(await _wait_for(func() -> bool: return seen_titles == 2, 15.0, "title after ending"), "returns to title after the ending")
	_check(title_log.size() == 2, "title log has two entries")
	if title_log.size() == 2:
		_check(not bool(title_log[1]["continue"]), "CONTINUE hidden after ending cleared the checkpoint")
		_check(str(title_log[1]["seen"]).contains("1 / 5"), "title screen shows endings discovered 1 / 5 ('%s')" % str(title_log[1]["seen"]))

	# ------------------------------------------------------------ New game cycle
	_step("second new game")
	_check(await _wait_resort(1), "second NEW CASE reaches chapter 1 gameplay")
	_check(GameState.chapter == 1 and GameState.clues.is_empty() and GameState.flags.is_empty(), "second new game starts with fresh state")
	_check(GameState.deductions.is_empty(), "second new game starts with no deductions")
	_check(GameState.endings_seen.has("ending_secret"), "endings_seen persists into the new game")
	_check(Game.resort != null and Game.memory == null, "fresh resort mounted for the new game")
	_check(SaveSystem.has_checkpoint(), "new game autosaved a chapter 1 checkpoint")

	_finish()


func _card_active() -> bool:
	return ui._card_active


func _nb_detail_text() -> String:
	var out := ""
	for c in ui._nb_detail_box.get_children():
		if c is RichTextLabel:
			out += str(c.text) + "\n"
		elif c is Label:
			out += str(c.text) + "\n"
	return out


func _use_memory(id: String) -> void:
	if Game.memory == null or not is_instance_valid(Game.memory):
		_fail += 1
		printerr("  FAIL: no memory world for '%s'" % id)
		return
	var it: Interactable = Game.memory._inter.get(id)
	if it == null:
		_fail += 1
		printerr("  FAIL: memory interactable '%s' not found" % id)
		return
	if not it.available():
		_fail += 1
		printerr("  FAIL: memory interactable '%s' is not available (step=%d busy=%s)" % [id, Game.memory._step, str(Game.memory._busy)])
		return
	it.trigger()


func _finish() -> void:
	if _done:
		return
	_done = true
	await _next_frames(3)
	_restore_backup()
	print("cheat sheet: choices=%s deaths=%s endings=%s" % [str(seen_choices), str(death_log), str(ending_log)])
	print("== %d checks, %d failures ==" % [_checks, _fail])
	if _fail == 0:
		print("PLAYTHROUGH PASSED")
	else:
		printerr("PLAYTHROUGH FAILED")
	await _next_frames(2)
	get_tree().quit(1 if _fail > 0 else 0)
