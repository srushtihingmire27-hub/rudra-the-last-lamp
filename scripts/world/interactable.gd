class_name Interactable
extends Area3D
## A point in the world the player can aim at and press E.
## Lives on physics layer 2 (interaction layer); the player's camera ray
## only tests that layer.

signal used(inter)

var id: String = ""
var label: String = "Inspect"
var used_once: bool = false
var enabled: bool = true
var condition: Callable = Callable()      # extra availability rule (chapter/flags)
var marker_condition: Callable = Callable() # optional separate rule for showing the marker
var prompt_provider: Callable = Callable() # optional dynamic prompt override
var radius: float = 0.5
var show_marker: bool = true
var is_used: bool = false

var _marker: MeshInstance3D = null
var _t: float = 0.0
var _marker_mat: StandardMaterial3D = null


func setup(p_id: String, p_label: String, p_radius: float = 0.5, p_once: bool = false, p_marker: bool = true) -> Interactable:
	id = p_id
	label = p_label
	radius = p_radius
	used_once = p_once
	show_marker = p_marker
	return self


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)
	if show_marker:
		_marker = MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.028
		mesh.height = 0.056
		mesh.radial_segments = 8
		mesh.rings = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.95, 0.82, 0.5)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.78, 0.42)
		mat.emission_energy_multiplier = 1.4
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_marker_mat = mat
		mesh.material = mat
		_marker.mesh = mesh
		_marker.position = Vector3(0, 0.32, 0)
		_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_marker)
	_t = randf() * TAU


func _process(delta: float) -> void:
	if _marker == null:
		return
	_t += delta
	var avail := available()
	_marker.visible = avail and show_marker and (not marker_condition.is_valid() or bool(marker_condition.call()))
	if _marker.visible:
		_marker.position.y = 0.32 + sin(_t * 2.2) * 0.03
		_marker.rotation.y = _t * 1.3
		if _marker_mat:
			_marker_mat.albedo_color.a = 0.55 + 0.35 * sin(_t * 3.0)


func available() -> bool:
	if not enabled:
		return false
	if used_once and is_used:
		return false
	if condition.is_valid():
		return bool(condition.call())
	return true


func get_prompt() -> String:
	if prompt_provider.is_valid():
		return str(prompt_provider.call(self))
	return "[E]  " + label


func set_condition(cb: Callable) -> Interactable:
	condition = cb
	return self


func trigger() -> void:
	if not available():
		return
	if not is_inside_tree():
		return
	is_used = true
	used.emit(self)
