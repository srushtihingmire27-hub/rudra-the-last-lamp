extends Node
## Game — autoload orchestrator for RUDRA — Case 07: The Last Lamp.
##
## Game owns the flow of a playthrough: title screen, chapter transitions,
## dialogue/calls, memories, the final confrontation, deaths and endings.
## It reads story state from GameState and content from ContentDB, swaps the
## procedural worlds (ResortWorld / MemoryWorld), and drives UIManager.
## Nothing here contains story text; every line and rule lives in data/.

const DEATH_RETRY_ACTION := "retry_death"

# ---------------------------------------------------------------- Runtime refs
var root: Node = null
var ui: UIManager = null
var world: Node3D = null          # whichever world is currently mounted
var resort: ResortWorld = null
var memory: MemoryWorld = null

# ---------------------------------------------------------------- Flags
var _in_title: bool = true
var _in_memory: bool = false
var _confronting: bool = false
var _transitioning: bool = false
var _dead: bool = false
var _ending_active: bool = false
var _flow_held: bool = false
var _bus_connected: bool = false
var _input_lock_until_ms: int = 0
var _confront_token: int = 0

# ---------------------------------------------------------------- Bookmarks
var _memory_id: String = ""
var _memory_return: Dictionary = {}
var _pre_finale_state: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# =====================================================================
#  Query API used by UI / player / doors
# =====================================================================
func in_play() -> bool:
	return world != null and not _in_title and not _dead and not _ending_active


func is_modal() -> bool:
	return ui == null or ui.is_modal()


func lock_input(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	if until > _input_lock_until_ms:
		_input_lock_until_ms = until


func input_locked() -> bool:
	return Time.get_ticks_msec() < _input_lock_until_ms


func has_dialogue(dialogue_id: String) -> bool:
	return ContentDB.dialogue_exists(dialogue_id)


# =====================================================================
#  Boot / title
# =====================================================================
func boot(p_root: Node) -> void:
	root = p_root
	if ui == null or not is_instance_valid(ui):
		ui = UIManager.new()
		ui.name = "UI"
		root.add_child(ui)
	_connect_bus()
	show_title_loop()


func _connect_bus() -> void:
	if _bus_connected:
		return
	_bus_connected = true
	EventBus.clue_added.connect(_on_clue_added)
	EventBus.state_changed.connect(_on_state_changed)
	EventBus.threat_changed.connect(_on_threat_changed)
	EventBus.chapter_changed.connect(_on_chapter_changed)
	EventBus.world_rebuilt.connect(_on_world_rebuilt)
	EventBus.story_event_requested.connect(_on_story_event_requested)
	EventBus.death_requested.connect(_on_death_requested)
	EventBus.ending_requested.connect(_on_ending_requested)


func show_title_loop() -> void:
	_in_title = true
	_in_memory = false
	_confronting = false
	_transitioning = false
	_dead = false
	_ending_active = false
	_confront_token += 1
	_block_flow(false)
	_teardown_world()
	if ui == null:
		return
	ui.show_hud(false)
	ui.set_prompt("")
	AudioDirector.set_heartbeat(0.0)
	AudioDirector.play_music("music_title", -7.0)
	AudioDirector.set_ambience({"amb_ocean": 0.32, "amb_drone": 0.18})
	while true:
		var action: String = await ui.show_title(SaveSystem.has_checkpoint(), GameState.endings_seen.size(), ContentDB.all_endings().size())
		if action == "quit":
			get_tree().quit()
			return
		elif action == "continue":
			var data := SaveSystem.load_checkpoint()
			_in_title = false
			if not data.is_empty() and data.has("state"):
				_resume_from_checkpoint(data)
			else:
				start_new_game()
			return
		else:
			_in_title = false
			start_new_game()
			return


func request_title() -> void:
	if ui == null:
		return
	if in_play() and not _in_memory and not _confronting and not _dead and not _ending_active and not _transitioning:
		SaveSystem.save_checkpoint()
	show_title_loop()


# =====================================================================
#  New game
# =====================================================================
func start_new_game() -> void:
	if ui == null:
		return
	_in_title = false
	_in_memory = false
	_confronting = false
	_dead = false
	_ending_active = false
	_transitioning = true
	_confront_token += 1
	_block_flow(true)
	ui.set_prompt("")
	await ui.fade_out(0.35)
	ui.show_hud(false)
	_teardown_world()
	GameState.start_new()
	SaveSystem.clear_checkpoint()
	_pre_finale_state = {}
	_memory_return = {}
	_memory_id = ""
	AudioDirector.set_heartbeat(0.0)
	_mount_resort()
	_spawn_at_chapter(1)
	resort.refresh_state()
	_apply_resort_audio()
	_set_objective(_objective_for_chapter(1))
	ui.show_hud(true)
	SaveSystem.save_checkpoint()
	await ui.show_chapter_card(ContentDB.chapter(1), 2.5)
	await ui.fade_in(0.7)
	ui.reset_hint_timer()
	_transitioning = false
	_block_flow(false)
	await play_dialogue_id("intro_crawl")


func _resume_from_checkpoint(data: Dictionary) -> void:
	_in_title = false
	_in_memory = false
	_confronting = false
	_dead = false
	_ending_active = false
	_transitioning = true
	_confront_token += 1
	_block_flow(true)
	ui.set_prompt("")
	await ui.fade_out(0.2)
	ui.show_hud(false)
	_teardown_world()
	GameState.from_dict(data.get("state", {}))
	var ch: int = clampi(GameState.chapter, 1, 6)
	GameState.chapter = ch
	_mount_resort()
	if ch >= 6:
		# The checkpoint before a confrontation always restarts the confrontation.
		GameState.chapter = 6
		_spawn_at_chapter(6)
		resort.refresh_state()
		_apply_resort_audio()
		_set_objective(_objective_for_chapter(6))
		ui.show_hud(true)
		_block_flow(false)
		run_confrontation(true)
		return
	_spawn_at_chapter(ch)
	resort.refresh_state()
	_apply_resort_audio()
	_set_objective(_objective_for_chapter(ch))
	ui.show_hud(true)
	await ui.fade_in(0.6)
	ui.reset_hint_timer()
	_transitioning = false
	_block_flow(false)
	ui.toast("Checkpoint loaded — %s" % str(ContentDB.chapter(ch).get("title", "")), 2.8)
	_check_progress()


# =====================================================================
#  Flow / persistence helpers
# =====================================================================
func _block_flow(on: bool) -> void:
	if ui == null:
		_flow_held = false
		return
	if on and not _flow_held:
		_flow_held = true
		ui.set_flow_block(true)
	elif not on and _flow_held:
		_flow_held = false
		ui.set_flow_block(false)


func _teardown_world() -> void:
	if memory != null and is_instance_valid(memory):
		if memory.get_parent() != null:
			memory.get_parent().remove_child(memory)
		memory.queue_free()
	if resort != null and is_instance_valid(resort):
		if resort.get_parent() != null:
			resort.get_parent().remove_child(resort)
		resort.queue_free()
	memory = null
	resort = null
	world = null


func _mount_resort() -> void:
	if resort != null and is_instance_valid(resort):
		world = resort
		return
	resort = ResortWorld.new()
	resort.name = "NilayaSands"
	root.add_child(resort)
	world = resort


func _spawn_at_chapter(chapter_number: int) -> void:
	if resort == null or not is_instance_valid(resort):
		return
	resort.set_confrontation(false)
	var sp: Array = ResortWorld.SPAWN_POINTS.get(chapter_number, ResortWorld.SPAWN_POINTS[1])
	var p: Player = resort.spawn_player(sp[0], float(sp[1]))
	if p != null:
		p.set_flashlight(true)


func _can_interact() -> bool:
	return ui != null and not _in_title and not _in_memory and not _confronting \
		and not _transitioning and not _dead and not _ending_active \
		and resort != null and is_instance_valid(resort)


func _set_objective(text: String) -> void:
	if ui == null:
		return
	ui.set_objective(ContentDB.chapter(GameState.chapter), text)


func _objective_for_chapter(n: int) -> String:
	match n:
		1:
			return "Ask Ashwin what is happening. Search the lobby — and read the register."
		2:
			return "Question Kishore and Praveen. Search their rooms and the bathroom for evidence. Read any red cards you find."
		3:
			if not GameState.has_flag("memory_childhood"):
				return "Touch the old brass lamp on the reception counter."
			elif not GameState.has_flag("memory_college"):
				return "Touch the framed photograph in the corridor."
			elif not GameState.has_flag("memory_betrayal"):
				return "Look at Praveen's camera on his desk again."
			return "Follow what the memories show you."
		4:
			return "The staff room is open. Search it carefully — and read the Red File on the old table. Do not disturb the covered mirror in the bathroom."
		5:
			if GameState.has_flag("kiran_confessed"):
				return "Kiran has confessed. Read her notebook on the dining table, find every red card, then talk to Kiran when you are ready to face what is waiting."
			return "Question Kiran in the dining room. Prove who recorded Amrutha in your notebook (Tab), then confront her with it."
		6:
			return "Face what is waiting at the end of the dining table."
	return ""


# =====================================================================
#  Audio moods
# =====================================================================
func _apply_resort_audio() -> void:
	if _confronting:
		_apply_confront_audio()
		return
	var ch := GameState.chapter
	if ch <= 2:
		AudioDirector.play_music("music_dawn", -11.0)
		AudioDirector.set_ambience({"amb_ocean": 0.35, "amb_rain": 0.18, "amb_drone": 0.10})
	elif ch == 3:
		AudioDirector.play_music("music_memory", -12.0)
		AudioDirector.set_ambience({"amb_ocean": 0.22, "amb_drone": 0.22})
	elif ch == 4:
		AudioDirector.play_music("music_dawn", -11.0)
		AudioDirector.set_ambience({"amb_ocean": 0.28, "amb_drone": 0.26})
	else:
		AudioDirector.play_music("music_tension", -15.0)
		AudioDirector.set_ambience({"amb_drone": 0.32, "amb_ocean": 0.15})
	_update_heartbeat()


func _apply_confront_audio() -> void:
	AudioDirector.play_music("music_tension", -3.0)
	AudioDirector.set_ambience({"amb_drone": 0.5})
	AudioDirector.set_heartbeat(0.85)


func _update_heartbeat() -> void:
	if _confronting:
		AudioDirector.set_heartbeat(0.85)
		return
	if _in_title or _in_memory or _dead or _ending_active:
		AudioDirector.set_heartbeat(0.0)
		return
	AudioDirector.set_heartbeat(clampf(float(GameState.threat) / 100.0, 0.0, 1.0) * 0.5)


# =====================================================================
#  Signal reactions
# =====================================================================
func _on_clue_added(clue_id: String) -> void:
	if ui == null:
		return
	if _in_title or _ending_active:
		return
	ui.show_clue_card(clue_id)
	AudioDirector.sfx("clue", -7.0)


func _on_state_changed() -> void:
	if _in_memory or ui == null:
		return
	if resort != null and is_instance_valid(resort) and world == resort:
		resort.refresh_state()


func _on_threat_changed(_value: int) -> void:
	_update_heartbeat()


func _on_chapter_changed(_value: int) -> void:
	if _in_memory or ui == null:
		return
	if resort != null and is_instance_valid(resort) and world == resort:
		resort.refresh_state()


func _on_world_rebuilt() -> void:
	if _in_memory or ui == null:
		return
	if resort != null and is_instance_valid(resort) and world == resort:
		resort.refresh_state()


func _on_story_event_requested(event_id: String) -> void:
	_apply_story_event_internal(event_id)
	check_progress()


func _on_death_requested(death_id: String) -> void:
	trigger_death(death_id)


func _on_ending_requested(ending_id: String) -> void:
	trigger_ending(ending_id)


# =====================================================================
#  Dialogue helpers
# =====================================================================
func play_lines(lines: Array) -> void:
	if ui == null or lines.is_empty():
		return
	await ui.play_dialogue(lines)


## Plays a dialogue id. Dialogues with a "caller" ring in like a phone call.
func play_dialogue_id(dialogue_id: String, with_call: bool = true) -> void:
	var d := ContentDB.dialogue(dialogue_id)
	if d.is_empty():
		push_warning("Game.play_dialogue_id: unknown dialogue '%s'" % dialogue_id)
		return
	var lines: Array = d.get("lines", [])
	var caller := str(d.get("caller", ""))
	if with_call and caller != "":
		ui.show_call_banner(caller)
		AudioDirector.sfx("phone_ring", -4.0)
		await ui.wait(0.9)
		await ui.play_dialogue(lines)
		ui.hide_call_banner()
	else:
		await ui.play_dialogue(lines)


## Used by doors when locked: speak the explanatory dialogue, or toast.
func speak_locked(dialogue_id: String, fallback: String) -> void:
	if ContentDB.dialogue_exists(dialogue_id):
		await play_dialogue_id(dialogue_id)
	else:
		EventBus.toast.emit(fallback, 2.5)


# =====================================================================
#  Story events
# =====================================================================
func apply_story_event(event_id: String) -> void:
	_apply_story_event_internal(event_id)


func _apply_story_event_internal(event_id: String) -> void:
	var ev := ContentDB.story_event(event_id)
	if ev.is_empty():
		push_warning("Game.apply_story_event: unknown event '%s'" % event_id)
		return
	var clues: Array = ev.get("clues", [])
	for c in clues:
		GameState.add_clue(str(c))
	var flags: Dictionary = ev.get("flags", {})
	for f in flags.keys():
		if bool(flags[f]):
			GameState.add_flag(str(f))
	if ev.has("threat"):
		GameState.add_threat(int(ev["threat"]))


func _event_applied(ev: Dictionary) -> bool:
	var clues: Array = ev.get("clues", [])
	var flags: Dictionary = ev.get("flags", {})
	if clues.is_empty() and flags.is_empty():
		return false
	for c in clues:
		if not GameState.has_clue(str(c)):
			return false
	for f in flags.keys():
		if bool(flags[f]) and not GameState.has_flag(str(f)):
			return false
	return true


## Generic "look at a thing" handler. First time: play first_dialogue, apply
## the event's clues/flags, autosave, then check chapter progress. Later
## times: replay again_dialogue (or the first dialogue).
func inspect_event(event_id: String, first_dialogue: String, again_dialogue: String = "") -> void:
	if not _can_interact():
		return
	var ev := ContentDB.story_event(event_id)
	if ev.is_empty():
		push_warning("Game.inspect_event: unknown event '%s'" % event_id)
		return
	if _event_applied(ev):
		var dlg := again_dialogue if again_dialogue != "" else first_dialogue
		if dlg != "" and ContentDB.dialogue_exists(dlg):
			await play_dialogue_id(dlg)
		return
	if first_dialogue != "" and ContentDB.dialogue_exists(first_dialogue):
		await play_dialogue_id(first_dialogue)
	_apply_story_event_internal(event_id)
	var cards_done := _red_cards_complete_now(ev)
	if cards_done:
		GameState.add_flag("red_cards_complete")
	SaveSystem.save_checkpoint()
	if cards_done:
		# The fifth Red File card: every lamp dips, and Amrutha whispers where the folder lives.
		AudioDirector.sfx("apparition", -8.0)
		await play_dialogue_id("red_cards_all")
	check_progress()


## True when this event just granted the last missing Red File card.
func _red_cards_complete_now(ev: Dictionary) -> bool:
	var ev_clues: Array = ev.get("clues", [])
	var gives_card := false
	for cid in ContentDB.RED_CARD_IDS:
		if ev_clues.has(str(cid)):
			gives_card = true
			break
	if not gives_card or GameState.has_flag("red_cards_complete"):
		return false
	for cid in ContentDB.RED_CARD_IDS:
		if not GameState.has_clue(str(cid)):
			return false
	return true


# =====================================================================
#  People & things in the resort (called by ResortWorld interactables)
# =====================================================================
func talk_ashwin() -> void:
	if not _can_interact():
		return
	if not GameState.has_flag("talked_ashwin"):
		await play_dialogue_id("ashwin_intro")
		_apply_story_event_internal("talk_ashwin")
		SaveSystem.save_checkpoint()
	elif GameState.chapter <= 2:
		await play_dialogue_id("ashwin_hub")
	else:
		await play_dialogue_id("ashwin_hub_after")
	check_progress()


func talk_kishore() -> void:
	if not _can_interact():
		return
	if not GameState.has_flag("talked_kishore"):
		await play_dialogue_id("kishore_talk")
		_apply_story_event_internal("talk_kishore")
		SaveSystem.save_checkpoint()
	else:
		await play_dialogue_id("inspect_kishore_cold")
	check_progress()


func talk_praveen() -> void:
	if not _can_interact():
		return
	if not GameState.has_flag("talked_praveen"):
		await play_dialogue_id("praveen_talk")
		_apply_story_event_internal("talk_praveen")
		SaveSystem.save_checkpoint()
	else:
		await play_lines([
			["Praveen", "The recorder and the camera are still on the desk. I keep thinking if I play it back enough times it will say something kinder."],
			["", "He has not looked at the corridor door all night."],
		])
	check_progress()


func skimmer_pole() -> void:
	if not _can_interact():
		return
	var ev := ContentDB.story_event("inspect_kishore_phone")
	if _event_applied(ev):
		await play_dialogue_id("inspect_kishore_phone")
		return
	AudioDirector.sfx("splash", -8.0)
	await play_dialogue_id("inspect_kishore_phone")
	_apply_story_event_internal("inspect_kishore_phone")
	SaveSystem.save_checkpoint()
	check_progress()


func talk_kiran() -> void:
	if not _can_interact():
		return
	if GameState.chapter != 5:
		return
	if not GameState.has_flag("kiran_spoken"):
		GameState.add_flag("kiran_spoken")
		await play_dialogue_id("kiran_intro")
	elif GameState.has_flag("kiran_confessed"):
		await _kiran_post_confession()
		return
	var presented_voice := false
	var presented_legal := false
	while not GameState.has_flag("kiran_confessed"):
		var has_voice: bool = GameState.has_clue("kiran_voice_note")
		var has_legal: bool = GameState.has_clue("kiran_legal_notice")
		var can_confront: bool = GameState.has_deduction("ded_recording")
		var opts: Array = [
			{"id": "where", "text": "“Where were you the night Amrutha died?”"},
			{"id": "why", "text": "“Why did you really come back to Nilaya Sands tonight?”"},
			{
				"id": "voice",
				"text": "Play her the voice message from the old office phone" + ("  ✓" if presented_voice else ""),
				"enabled": has_voice and not presented_voice,
				"note": "Find the office phone in the staff room",
			},
			{
				"id": "legal",
				"text": "Show her the letter she sent to seal the staff room" + ("  ✓" if presented_legal else ""),
				"enabled": has_legal and not presented_legal,
				"note": "Search the desk in the staff room",
			},
			{
				"id": "confront",
				"text": "Confront her: “You recorded Amrutha. You shared it. You threatened her.”",
				"enabled": can_confront,
				"note": "Prove 'Who Recorded and Shared It' in your notebook (Tab)",
			},
			{"id": "leave", "text": "Step back for now."},
		]
		var pick: String = await ui.present_choices("Kiran is waiting, one hand on her briefcase.", opts)
		match pick:
			"where":
				await play_dialogue_id("kiran_q_where")
			"why":
				await play_dialogue_id("kiran_q_why")
			"voice":
				presented_voice = true
				await play_dialogue_id("kiran_evidence_voice")
			"legal":
				presented_legal = true
				await play_dialogue_id("kiran_evidence_legal")
			"confront":
				if not can_confront:
					continue
				await play_dialogue_id("kiran_evidence_deduction")
				await play_dialogue_id("kiran_after_confession")
				_apply_story_event_internal("grant_kiran_confession")
				_set_objective(_objective_for_chapter(5))
				SaveSystem.save_checkpoint()
				ui.toast("Kiran has confessed. Look around before you face what is waiting.", 3.5)
			_:
				break
	check_progress()


func _kiran_post_confession() -> void:
	if not GameState.has_flag("kiran_confessed"):
		return
	var opts: Array = [
		{"id": "ready", "text": "“It's time. Whatever is waiting in this dining room, we face it now.”"},
		{"id": "wait", "text": "“Not yet. There is something I still need to check.”"},
	]
	var title := "Kiran sits on the floor by her chair, scarf loose, watching you. Are you ready to face what is waiting in this room?"
	var pick: String = await ui.present_choices(title, opts)
	if pick == "ready":
		GameState.add_flag("ready_for_finale")
		_set_objective(_objective_for_chapter(5))
		SaveSystem.save_checkpoint()
		check_progress()


# =====================================================================
#  Chapter progression
# =====================================================================
func check_progress() -> void:
	_check_progress()


func _check_progress() -> void:
	if _in_title or _in_memory or _confronting or _transitioning or _dead or _ending_active:
		return
	if resort == null or not is_instance_valid(resort):
		return
	match GameState.chapter:
		1:
			if GameState.has_flag("talked_ashwin") and GameState.has_clue("guest_register"):
				await _advance_to(2)
		2:
			var needed := ["kishore_testimony", "praveen_testimony", "evp_recording", "camera_photo", "silver_hairpin", "bathroom_note"]
			var all_found := true
			for cid in needed:
				if not GameState.has_clue(cid):
					all_found = false
			if all_found:
				await _advance_to(3)
		3:
			if GameState.has_flag("memory_betrayal"):
				await _advance_to(4)
		4:
			if GameState.has_clue("kiran_voice_note") and GameState.has_clue("kiran_legal_notice"):
				await _advance_to(5)
		5:
			if GameState.has_flag("kiran_confessed") and GameState.has_flag("ready_for_finale"):
				await _start_chapter6()


func _advance_to(n: int) -> void:
	if _transitioning or _in_memory or _in_title or _confronting or _dead or _ending_active:
		return
	if resort == null or not is_instance_valid(resort):
		return
	_transitioning = true
	_block_flow(true)
	ui.set_prompt("")
	await ui.fade_out(0.5)
	GameState.chapter = n
	EventBus.chapter_changed.emit(n)
	_spawn_at_chapter(n)
	if n == 5:
		GameState.add_flag("kiran_arrived")
	resort.refresh_state()
	_apply_resort_audio()
	_set_objective(_objective_for_chapter(n))
	SaveSystem.save_checkpoint()
	await ui.show_chapter_card(ContentDB.chapter(n), 2.4)
	await ui.fade_in(0.55)
	ui.reset_hint_timer()
	# Keep the transition lock and input block held until the incoming call
	# has finished, so nothing can start while the phone is still ringing.
	var call_id := _chapter_call(n)
	if call_id != "":
		await play_dialogue_id(call_id)
	_transitioning = false
	_block_flow(false)


func _chapter_call(n: int) -> String:
	match n:
		2:
			return "call_ch2"
		3:
			return "call_ch3"
		4:
			return "call_ch4"
		5:
			return "call_ch5"
	return ""


func _start_chapter6() -> void:
	if _transitioning or _in_memory or _in_title or _confronting or _dead or _ending_active:
		return
	if resort == null or not is_instance_valid(resort):
		return
	_transitioning = true
	_block_flow(true)
	ui.set_prompt("")
	await ui.fade_out(0.55)
	GameState.chapter = 6
	EventBus.chapter_changed.emit(6)
	_spawn_at_chapter(6)
	resort.refresh_state()
	_apply_resort_audio()
	_set_objective(_objective_for_chapter(6))
	SaveSystem.save_checkpoint()
	await ui.show_chapter_card(ContentDB.chapter(6), 2.4)
	await ui.fade_in(0.55)
	ui.reset_hint_timer()
	await play_dialogue_id("call_ch6")
	_transitioning = false
	_block_flow(false)
	# First arrival: the full opening (finale_intro + finale_beat1). Only
	# retries after a bad ending or a death use the shorter finale_retry.
	run_confrontation(false)


# =====================================================================
#  Memories (playable flashbacks)
# =====================================================================
func _memory_event_id(memory_id: String) -> String:
	if memory_id == "memory_last_letter":
		return "memory_letter_done"
	return memory_id + "_done"


func start_memory(memory_id: String) -> void:
	if not _can_interact():
		return
	var m := ContentDB.memory(memory_id)
	if m.is_empty():
		push_warning("Game.start_memory: unknown memory '%s'" % memory_id)
		return
	if GameState.has_flag(memory_id):
		return
	var p: Player = resort.player
	if p == null or not is_instance_valid(p):
		return
	_transitioning = true
	_in_memory = true
	_memory_id = memory_id
	_memory_return = {"pos": p.global_position, "yaw": p.rotation.y}
	_block_flow(true)
	ui.set_prompt("")
	AudioDirector.sfx("memory_glitch", -9.0)
	await ui.fade_out(0.55)
	ui.show_hud(false)
	if resort != null and is_instance_valid(resort):
		if resort.get_parent() != null:
			resort.get_parent().remove_child(resort)
		resort.queue_free()
	resort = null
	world = null
	memory = MemoryWorld.new()
	memory.memory_id = memory_id
	memory.name = "Memory_%s" % memory_id
	root.add_child(memory)
	world = memory
	var is_letter := memory_id == "memory_last_letter"
	AudioDirector.play_music("music_memory", -9.0 if is_letter else -7.0)
	AudioDirector.set_ambience({"amb_drone": 0.16, "amb_ocean": 0.14 if is_letter else 0.0})
	AudioDirector.set_heartbeat(0.0)
	ui.set_objective({"time": str(m.get("time", "")), "title": str(m.get("title", ""))}, str(m.get("objective", "")))
	ui.show_hud(true)
	ui.reset_hint_timer()
	await ui.fade_in(0.7)
	if is_letter:
		await play_dialogue_id("mem_letter_1")
	_transitioning = false
	_block_flow(false)


func set_memory_objective(text: String) -> void:
	if not _in_memory or _memory_id == "" or ui == null:
		return
	var m := ContentDB.memory(_memory_id)
	ui.set_objective({"time": str(m.get("time", "")), "title": str(m.get("title", ""))}, text)


func finish_memory(memory_id: String) -> void:
	if not _in_memory or _memory_id != memory_id:
		return
	_transitioning = true
	_block_flow(true)
	ui.set_prompt("")
	await ui.fade_out(0.65)
	AudioDirector.sfx("memory_glitch", -7.0)
	ui.show_hud(false)
	if memory != null and is_instance_valid(memory):
		if memory.get_parent() != null:
			memory.get_parent().remove_child(memory)
		memory.queue_free()
	memory = null
	world = null
	_apply_story_event_internal(_memory_event_id(memory_id))
	_mount_resort()
	var ret: Dictionary = _memory_return
	var rpos: Vector3 = ret.get("pos", Vector3(-6.25, 0.1, 4.2))
	var ryaw: float = float(ret.get("yaw", 0.0))
	resort.spawn_player(rpos, ryaw)
	resort.refresh_state()
	if resort.player != null:
		resort.player.set_flashlight(true)
		var cam := resort.player.get_camera()
		if cam != null:
			cam.make_current()
	_in_memory = false
	_memory_id = ""
	_memory_return = {}
	_apply_resort_audio()
	_set_objective(_objective_for_chapter(GameState.chapter))
	ui.show_hud(true)
	ui.reset_hint_timer()
	await ui.fade_in(0.75)
	_transitioning = false
	_block_flow(false)
	SaveSystem.save_checkpoint()
	ui.toast("Memory remembered — %s" % str(ContentDB.memory(memory_id).get("title", "")), 3.2)
	_check_progress()


# =====================================================================
#  Deaths
# =====================================================================
func trigger_death(death_id: String) -> void:
	if _dead or _ending_active or _in_title or ui == null:
		return
	var death := ContentDB.death(death_id)
	if death.is_empty():
		push_warning("Game.trigger_death: unknown death '%s'" % death_id)
		return
	_dead = true
	_transitioning = true
	AudioDirector.set_heartbeat(0.0)
	if death_id == "death_pool":
		AudioDirector.stop_music()
		AudioDirector.sfx("splash", -2.0)
	elif death_id == "death_mirror":
		AudioDirector.stop_music()
		AudioDirector.sfx("apparition", -4.0)
	else:
		AudioDirector.sfx("stinger", -4.0)
	ui.set_prompt("")
	var action: String = await ui.show_death(death)
	if action == DEATH_RETRY_ACTION:
		_dead = false
		_transitioning = false
		if _confronting:
			# Death during the confrontation: restore the pre-finale snapshot and
			# face her again.
			_confronting = false
			_confront_token += 1
			if not _pre_finale_state.is_empty():
				GameState.from_dict(_pre_finale_state.duplicate(true))
			run_confrontation(true)
			return
		var data := SaveSystem.load_checkpoint()
		if data.is_empty() or not data.has("state"):
			start_new_game()
			return
		_resume_from_checkpoint(data)
	else:
		_dead = false
		_transitioning = false
		_confronting = false
		_confront_token += 1
		show_title_loop()


# =====================================================================
#  Final confrontation & endings
# =====================================================================
func requirements_met(reqs: Array) -> bool:
	for r in reqs:
		var token := str(r)
		if token == "optional_all":
			for cid in ContentDB.all_clues().keys():
				if bool(ContentDB.clue(str(cid)).get("optional", false)) and not GameState.has_clue(str(cid)):
					return false
			continue
		if token == "secret_all":
			if not requirements_met(["optional_all"]):
				return false
			for did in ContentDB.all_deductions().keys():
				if not GameState.has_deduction(str(did)):
					return false
			for mid in ContentDB.all_memories().keys():
				if not GameState.has_flag(str(mid)):
					return false
			continue
		var parts: PackedStringArray = token.split(":", true, 1)
		if parts.size() != 2:
			push_warning("requirements_met: bad token '%s'" % token)
			return false
		var kind := parts[0]
		var key := parts[1]
		match kind:
			"flag":
				if not GameState.has_flag(key):
					return false
			"clue":
				if not GameState.has_clue(key):
					return false
			"deduction":
				if not GameState.has_deduction(key):
					return false
			"memory":
				if not GameState.has_flag(key):
					return false
			"lesson":
				if not (GameState.has_clue(key + "_lesson") or GameState.has_flag("lesson_" + key)):
					return false
			_:
				push_warning("requirements_met: unknown kind '%s'" % token)
				return false
	return true


## Picks the highest-priority ending whose requirements are all met.
func compute_ending() -> String:
	var best := ""
	var best_priority := -1
	for eid in ContentDB.all_endings().keys():
		var e: Dictionary = ContentDB.ending(str(eid))
		var req: Array = e.get("requires", [])
		if req.is_empty():
			continue
		if not requirements_met(req):
			continue
		var pr := int(e.get("priority", 0))
		if pr > best_priority:
			best = str(eid)
			best_priority = pr
	if best == "":
		best = "ending_bad_cannot_stop"
	return best


## Starts the confrontation in the dining room. `retry` uses the shorter
## "return to the dining room" opening (after a bad ending or a death) and
## jumps straight to the first question. Snapshotting the pre-finale state
## here is what lets bad endings and deaths restart the confrontation.
func run_confrontation(retry: bool = false) -> void:
	if _in_title or _dead or _ending_active or ui == null:
		return
	if resort == null or not is_instance_valid(resort):
		return
	_confront_token += 1
	var token := _confront_token
	_confronting = true
	_transitioning = true
	_block_flow(true)
	ui.set_prompt("")
	if GameState.chapter != 6:
		GameState.chapter = 6
		EventBus.chapter_changed.emit(6)
	# Snapshot the pre-finale state so a bad ending / death can return here.
	_pre_finale_state = GameState.to_dict()
	await ui.fade_out(0.45)
	_spawn_at_chapter(6)
	resort.set_confrontation(true)
	resort.refresh_state()
	_apply_confront_audio()
	_set_objective(_objective_for_chapter(6))
	SaveSystem.save_checkpoint()
	await ui.fade_in(0.65)
	ui.reset_hint_timer()
	_transitioning = false
	_block_flow(false)
	await _run_boss(token, retry)


func _run_boss(token: int, retry: bool = false) -> void:
	if token != _confront_token:
		return
	if retry:
		await play_lines(ContentDB.dialogue("finale_retry").get("lines", []))
		if token != _confront_token:
			return
	else:
		await play_lines(ContentDB.dialogue("finale_intro").get("lines", []))
		if token != _confront_token:
			return
		await play_lines(ContentDB.dialogue("finale_beat1").get("lines", []))
		if token != _confront_token:
			return
	var b1: Array = [
		{"id": "kiran", "text": "Kiran. She recorded Amrutha without consent, shared it, and threatened her to stay quiet."},
		{"id": "nandu", "text": "Nandu. He was the one holding the phone at the classroom door."},
		{"id": "college", "text": "The college. The authorities wanted her gone."},
		{"id": "amrutha", "text": "Amrutha herself. She invented it for attention."},
	]
	while true:
		var pick: String = await ui.present_choices("Name who did this to you, Amrutha.", b1)
		if token != _confront_token:
			return
		if pick == "kiran":
			var proven: bool = GameState.has_deduction("ded_recording") and GameState.has_flag("kiran_confessed")
			if proven:
				GameState.add_flag("named_kiran")
				await play_lines(ContentDB.dialogue("finale_b1_kiran").get("lines", []))
				if token != _confront_token:
					return
				break
			else:
				await play_lines(ContentDB.dialogue("finale_b1_kiran_unproven").get("lines", []))
				if token != _confront_token:
					return
		elif pick == "nandu" or pick == "college" or pick == "amrutha":
			GameState.add_flag("bad_wrong_person")
			await play_lines(ContentDB.dialogue("finale_b1_wrong").get("lines", []))
			if token != _confront_token:
				return
			await _conclude_ending("ending_bad_wrong_person", token)
			return

	# ---------------- Beat 2: the lesson ----------------
	await play_lines(ContentDB.dialogue("finale_beat2").get("lines", []))
	if token != _confront_token:
		return
	while true:
		var has_lesson: bool = GameState.has_flag("lamp_lesson") or GameState.has_clue("lamp_lesson")
		var b2: Array = [
			{
				"id": "lamp",
				"text": "“A lamp does not stop being a lamp because someone calls it dark. It only stops when it stops burning for itself.”",
				"enabled": has_lesson,
				"note": "You never learned what Appa taught her",
			},
			{"id": "truth", "text": "“It was wrong. It was a crime. What they did to you was never a joke.”"},
			{"id": "force", "text": "“Leave this place. Now.”"},
			{"id": "take", "text": "“She's yours, Amrutha. Take her.”"},
			{"id": "surrender", "text": "Lower the flashlight... and let her come."},
		]
		var pick: String = await ui.present_choices("They said it was a joke. They said you were too much. What do you say?", b2)
		if token != _confront_token:
			return
		if pick == "lamp":
			if has_lesson:
				GameState.add_flag("calmed_amrutha")
				GameState.add_flag("remembered_dream")
				await play_lines(ContentDB.dialogue("finale_b2_lamp").get("lines", []))
				if token != _confront_token:
					return
				break
			await play_lines(ContentDB.dialogue("finale_b2_truth").get("lines", []))
			if token != _confront_token:
				return
		elif pick == "truth":
			await play_lines(ContentDB.dialogue("finale_b2_truth").get("lines", []))
			if token != _confront_token:
				return
		elif pick == "force":
			if has_lesson:
				await play_lines(ContentDB.dialogue("finale_b2_force").get("lines", []))
				if token != _confront_token:
					return
			else:
				await trigger_death("death_final_force")
				return
		elif pick == "take":
			GameState.add_flag("bad_cannot_stop")
			await play_lines(ContentDB.dialogue("finale_b3_take_her").get("lines", []))
			if token != _confront_token:
				return
			await _conclude_ending("ending_bad_cannot_stop", token)
			return
		elif pick == "surrender":
			GameState.add_flag("bad_victim")
			await play_lines(ContentDB.dialogue("finale_b3_surrender").get("lines", []))
			if token != _confront_token:
				return
			await _conclude_ending("ending_bad_victim", token)
			return

	# ---------------- Beat 3: what she wanted to hear ----------------
	await play_lines(ContentDB.dialogue("finale_beat3").get("lines", []))
	if token != _confront_token:
		return
	var has_letter: bool = GameState.has_clue("nandu_unsent_letter")
	var has_father: bool = GameState.has_clue("father_last_letter")
	var b3: Array = [
		{
			"id": "letter",
			"text": "Read Nandu's unsent letter aloud: “I chose you. I was going to tell you the day after the fest.”",
			"enabled": has_letter,
			"note": "Search the old coat in the staff room",
		},
		{
			"id": "father",
			"text": "Tell her about Appa's last letter: he never stopped leaving the light on.",
			"enabled": has_father,
			"note": "Optional memory: the shore bench",
		},
		{"id": "name", "text": "Say her name, kindly: “Amrutha Parandhamaiah. You were here. You were loved. You can rest now.”"},
	]
	var pick3: String = await ui.present_choices("Tell her what she wanted to hear.", b3)
	if token != _confront_token:
		return
	if pick3 == "letter" and has_letter:
		GameState.add_flag("chose_letter")
		await play_lines(ContentDB.dialogue("finale_b3_letter").get("lines", []))
	elif pick3 == "father" and has_father:
		await play_lines(ContentDB.dialogue("finale_b3_father").get("lines", []))
	else:
		await play_lines(ContentDB.dialogue("finale_b3_plain").get("lines", []))
	if token != _confront_token:
		return
	if not GameState.has_flag("calmed_amrutha"):
		GameState.add_flag("bad_cannot_stop")
	await _conclude_ending(compute_ending(), token)


func _ending_stats_text() -> String:
	var optional_found := 0
	var optional_total := 0
	for cid in ContentDB.all_clues().keys():
		var c: Dictionary = ContentDB.clue(str(cid))
		if bool(c.get("optional", false)):
			optional_total += 1
			if GameState.has_clue(str(cid)):
				optional_found += 1
	var memories_done := 0
	for mid in ContentDB.all_memories().keys():
		if GameState.has_flag(str(mid)):
			memories_done += 1
	return "Clues %d / %d   ·   Optional clues %d / %d   ·   Deductions %d / %d   ·   Memories %d / %d" % [
		GameState.clues.size(), GameState.total_clues(),
		optional_found, optional_total,
		GameState.deductions.size(), ContentDB.all_deductions().size(),
		memories_done, ContentDB.all_memories().size(),
	]


func _conclude_ending(ending_id: String, token: int) -> void:
	if token != _confront_token:
		return
	var ending := ContentDB.ending(ending_id)
	if ending.is_empty():
		push_warning("Game._conclude_ending: unknown ending '%s'" % ending_id)
		ending_id = "ending_bad_cannot_stop"
		ending = ContentDB.ending(ending_id)
	if ending.is_empty():
		return
	_ending_active = true
	_transitioning = true
	SaveSystem.record_ending(ending_id)
	SaveSystem.clear_checkpoint()
	var is_bad: bool = str(ending.get("type", "")).to_upper().begins_with("BAD")
	AudioDirector.set_heartbeat(0.0)
	if is_bad:
		AudioDirector.stop_music()
		AudioDirector.set_ambience({"amb_drone": 0.4})
	else:
		AudioDirector.play_music("music_dawn", -6.0)
		AudioDirector.set_ambience({"amb_ocean": 0.35, "amb_drone": 0.1})
	ui.set_prompt("")
	var action: String = await ui.show_ending(ending, _ending_stats_text(), is_bad, GameState.endings_seen.size(), ContentDB.all_endings().size())
	_ending_active = false
	_transitioning = false
	match action:
		"retry_confrontation":
			_confronting = false
			if _pre_finale_state.is_empty():
				start_new_game()
				return
			_restart_confrontation()
		"again":
			_confronting = false
			start_new_game()
		_:
			_confronting = false
			show_title_loop()


func _restart_confrontation() -> void:
	_ending_active = false
	_dead = false
	_confronting = false
	_confront_token += 1
	if not _pre_finale_state.is_empty():
		GameState.from_dict(_pre_finale_state.duplicate(true))
	run_confrontation(true)


## Public entry point for EventBus.ending_requested / debugging.
func trigger_ending(ending_id: String) -> void:
	if _in_title or _dead or _ending_active or ui == null:
		return
	_conclude_ending(ending_id, _confront_token)
