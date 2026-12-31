class_name Door
extends Node3D
## Hinged door. The hinge sits at the opening edge; the leaf extends along +X.
## Rotation +Y swings the leaf toward -Z (into a room to the north).

signal toggled(door, is_open)

var door_id: String = ""
var width: float = 1.2
var height: float = 2.2
var open_angle: float = 1.72
var locked_check: Callable = Callable()   # returns true while locked
var locked_message: String = "Locked."
var locked_dialogue: String = ""          # optional dialogue id on locked use
var label: String = "Open door"
var locked_label: String = "Sealed door"
var is_open: bool = false
var busy: bool = false

var _inter: Interactable = null
var _leaf: Node3D = null
var _base_yaw: float = 0.0


func configure(p_id: String, p_width: float = 1.2, p_label: String = "Open door") -> Door:
	door_id = p_id
	width = p_width
	label = p_label
	return self


func _ready() -> void:
	_base_yaw = rotation.y
	_leaf = Node3D.new()
	_leaf.name = "Leaf"
	add_child(_leaf)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_leaf.add_child(body)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(width, height, 0.1)
	shape.shape = box_shape
	shape.position = Vector3(width * 0.5, height * 0.5, 0.0)
	body.add_child(shape)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width - 0.04, height - 0.04, 0.07)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.17, 0.12)
	mat.roughness = 0.8
	mesh.material_override = mat
	mesh.position = Vector3(width * 0.5, height * 0.5, 0.0)
	_leaf.add_child(mesh)

	# A simple brass handle so the door reads clearly.
	var handle := MeshInstance3D.new()
	var hmesh := SphereMesh.new()
	hmesh.radius = 0.045
	hmesh.height = 0.09
	handle.mesh = hmesh
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.8, 0.65, 0.35)
	hmat.metallic = 0.8
	hmat.roughness = 0.35
	handle.material_override = hmat
	handle.position = Vector3(width - 0.14, 1.02, 0.07)
	_leaf.add_child(handle)

	_inter = Interactable.new().setup("door:" + door_id, label, 0.55, false, false)
	_inter.position = Vector3(width * 0.5, 1.25, 0.0)
	_inter.prompt_provider = _prompt_for
	add_child(_inter)
	_inter.used.connect(_on_used)


func is_locked() -> bool:
	return locked_check.is_valid() and bool(locked_check.call())


func _prompt_for(_inter_ref) -> String:
	if is_locked():
		return "[E]  %s — locked" % locked_label
	return "[E]  " + ("Close door" if is_open else label)


func _on_used(_inter_ref) -> void:
	if busy:
		return
	if is_locked():
		AudioDirector.sfx("door_locked", -3.0)
		if locked_dialogue != "" and Game.has_dialogue(locked_dialogue) and not is_open:
			Game.speak_locked(locked_dialogue, locked_message)
		else:
			EventBus.toast.emit(locked_message, 2.5)
		return
	AudioDirector.sfx("door_creak", -4.0)
	busy = true
	is_open = not is_open
	var target_yaw := _base_yaw + (open_angle if is_open else 0.0)
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", target_yaw, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.finished.connect(func() -> void:
		busy = false
		toggled.emit(self, is_open)
	)
