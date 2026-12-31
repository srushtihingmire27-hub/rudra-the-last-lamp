extends Node
## GameState — the single source of truth for a playthrough.
## Holds clues, flags, solved deductions, the current chapter and dread.
## It never decides what happens next; Game reads this and reacts.

var chapter: int = 1
var clues: Array = []
var flags: Dictionary = {}
var deductions: Array = []
var threat: int = 0
var started: bool = false
var endings_seen: Array = []


func reset() -> void:
	chapter = 1
	clues = []
	flags = {}
	deductions = []
	threat = 0
	started = false
	_notify()


func start_new() -> void:
	reset()
	started = true
	_notify()


func _notify() -> void:
	EventBus.state_changed.emit()


func add_clue(clue_id: String) -> bool:
	if clue_id.is_empty() or clues.has(clue_id):
		return false
	if ContentDB.clue(clue_id).is_empty():
		push_warning("Unknown clue: %s" % clue_id)
		return false
	clues.append(clue_id)
	EventBus.clue_added.emit(clue_id)
	_notify()
	return true


func has_clue(clue_id: String) -> bool:
	return clues.has(clue_id)


func add_flag(flag: String) -> bool:
	if flag.is_empty() or flags.get(flag, false):
		return false
	flags[flag] = true
	_notify()
	return true


func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func solve_deduction(deduction_id: String) -> bool:
	if deductions.has(deduction_id):
		return false
	if ContentDB.deduction(deduction_id).is_empty():
		return false
	deductions.append(deduction_id)
	_notify()
	return true


func has_deduction(deduction_id: String) -> bool:
	return deductions.has(deduction_id)


func set_threat(value: int) -> void:
	value = clampi(value, 0, 100)
	if value != threat:
		threat = value
		EventBus.threat_changed.emit(threat)


func add_threat(delta: int) -> void:
	set_threat(threat + delta)


func mark_ending_seen(ending_id: String) -> void:
	if not endings_seen.has(ending_id):
		endings_seen.append(ending_id)


func total_clues() -> int:
	return ContentDB.all_clues().size()


func to_dict() -> Dictionary:
	return {
		"chapter": chapter,
		"clues": clues.duplicate(),
		"flags": flags.duplicate(true),
		"deductions": deductions.duplicate(),
		"threat": threat,
		"started": started,
		"endings_seen": endings_seen.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	chapter = int(data.get("chapter", 1))
	clues = []
	for c in data.get("clues", []):
		if not ContentDB.clue(str(c)).is_empty() and not clues.has(str(c)):
			clues.append(str(c))
	flags = {}
	var f = data.get("flags", {})
	if f is Dictionary:
		for k in f:
			if bool(f[k]):
				flags[str(k)] = true
	deductions = []
	for d in data.get("deductions", []):
		if not ContentDB.deduction(str(d)).is_empty() and not deductions.has(str(d)):
			deductions.append(str(d))
	threat = int(data.get("threat", 0))
	started = bool(data.get("started", true))
	# endings_seen is a profile across playthroughs: keep what is already known
	# and merge in anything the restored snapshot has.
	for e in data.get("endings_seen", []):
		if not ContentDB.ending(str(e)).is_empty() and not endings_seen.has(str(e)):
			endings_seen.append(str(e))
	_notify()
