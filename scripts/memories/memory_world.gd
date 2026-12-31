class_name MemoryWorld
extends Node3D
## Playable memories. Each memory is its own small first-person 3D scene that
## the player walks through and interacts with. Game swaps the resort out,
## mounts this world, and swaps the resort back in when the memory finishes.
## Memories are played, never watched.

const SPAWNS := {
	"memory_childhood": [Vector3(0.0, 0.1, 2.7), 0.0],
	"memory_college": [Vector3(-0.4, 0.1, 3.3), 0.0],
	"memory_betrayal": [Vector3(0.0, 0.1, 7.6), 0.0],
	"memory_last_letter": [Vector3(0.0, 0.1, 3.4), 0.0],
}

var memory_id: String = ""
var player: Player = null
var _mats: Dictionary = {}
var _inter: Dictionary = {}
var _busy: bool = false
var _done: bool = false
var _step: int = 0
var _env: Environment
var _moon: DirectionalLight3D
var _m2: Dictionary = {}
var _lamp_light: FlickerLight


func _ready() -> void:
	match memory_id:
		"memory_childhood":
			_build_childhood()
		"memory_college":
			_build_college()
		"memory_betrayal":
			_build_betrayal()
		"memory_last_letter":
			_build_letter()
	var sp: Array = SPAWNS.get(memory_id, [Vector3(0, 0.1, 3.0), 0.0])
	player = Player.new()
	player.name = "MemoryPlayer"
	add_child(player)
	player.teleport(sp[0], float(sp[1]))


# =====================================================================
#  Helpers
# =====================================================================
func _mat(color: Color, rough: float = 0.9, metal: float = 0.0, emission: Color = Color(0, 0, 0), energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%s|%.2f|%.2f" % [color.to_html(true), rough, metal, emission.to_html(true), energy, alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emission != Color(0, 0, 0) or energy > 0.0:
		m.emission_enabled = true
		m.emission = emission if emission != Color(0, 0, 0) else color
		m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO, parent: Node = null) -> Node3D:
	var host: Node = parent if parent != null else self
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		body.rotation = rot
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mesh)
		host.add_child(body)
		return body
	mesh.position = pos
	mesh.rotation = rot
	host.add_child(mesh)
	return mesh


func _cyl(r_bottom: float, r_top: float, height: float, pos: Vector3, mat: Material, collide: bool = false, rot: Vector3 = Vector3.ZERO, parent: Node = null) -> Node3D:
	var host: Node = parent if parent != null else self
	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r_bottom
	cm.top_radius = r_top
	cm.height = height
	cm.radial_segments = 16
	mesh.mesh = cm
	mesh.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		body.rotation = rot
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r_bottom, r_top)
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mesh)
		host.add_child(body)
		return body
	mesh.position = pos
	mesh.rotation = rot
	host.add_child(mesh)
	return mesh


func _sph(radius: float, pos: Vector3, mat: Material, scale: Vector3 = Vector3.ONE, parent: Node = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	mesh.mesh = sm
	mesh.material_override = mat
	mesh.position = pos
	mesh.scale = scale
	(parent if parent != null else self).add_child(mesh)
	return mesh


func _person(pos: Vector3, yaw: float, cloth_color: Color, hair_color: Color, sitting: bool = false) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var cloth := _mat(cloth_color, 0.92)
	var skin := _mat(Color(0.6, 0.5, 0.42), 0.85)
	var hair := _mat(hair_color, 0.95)
	if sitting:
		_sph(1.0, Vector3(0, 0.56, 0), cloth, Vector3(0.25, 0.52, 0.22), root)
		_box(Vector3(0.36, 0.17, 0.44), Vector3(0, 0.56, -0.3), _mat(Color(0.14, 0.14, 0.18), 0.9), false, Vector3.ZERO, root)
		_sph(0.115, Vector3(0, 1.22, 0), skin, Vector3.ONE, root)
		_sph(0.125, Vector3(0, 1.27, -0.02), hair, Vector3(1.02, 0.82, 1.02), root)
		_box(Vector3(0.26, 0.38, 0.1), Vector3(0, 1.05, 0.1), hair, false, Vector3.ZERO, root)
	else:
		_sph(1.0, Vector3(0, 0.74, 0), cloth, Vector3(0.24, 0.74, 0.2), root)
		_sph(0.115, Vector3(0, 1.6, 0), skin, Vector3.ONE, root)
		_sph(0.125, Vector3(0, 1.65, -0.02), hair, Vector3(1.02, 0.82, 1.02), root)
	return root


func _chair(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var m := _mat(Color(0.24, 0.16, 0.11), 0.8)
	_box(Vector3(0.46, 0.06, 0.46), Vector3(0, 0.46, 0), m, false, Vector3.ZERO, root)
	_box(Vector3(0.46, 0.56, 0.06), Vector3(0, 0.76, 0.21), m, false, Vector3.ZERO, root)
	for lx in [-0.19, 0.19]:
		for lz in [-0.19, 0.19]:
			_box(Vector3(0.045, 0.45, 0.045), Vector3(lx, 0.225, lz), m, false, Vector3.ZERO, root)


func _light(pos: Vector3, color: Color, energy: float, light_range: float, flicker: float = 0.1, speed: float = 1.0) -> FlickerLight:
	var l := FlickerLight.new()
	l.position = pos
	l.light_color = color
	l.base_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.3
	l.flicker_amount = flicker
	l.flicker_speed = speed
	l.shadow_enabled = false
	add_child(l)
	return l


func _set_env(bg: Color, ambient: Color, amb_energy: float, fog_col: Color, fog_density: float) -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = bg
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = ambient
	_env.ambient_light_energy = amb_energy
	_env.fog_enabled = true
	_env.fog_light_color = fog_col
	_env.fog_density = fog_density
	_env.fog_sky_affect = 0.6
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.1
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.glow_bloom = 0.07
	we.environment = _env
	add_child(we)


func _label3d(text: String, pos: Vector3, rot_y: float, size: int, color: Color, pixel: float = 0.01) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 8
	l.outline_modulate = Color(0.02, 0.02, 0.03, 0.9)
	l.position = pos
	l.rotation.y = rot_y
	l.shaded = false
	add_child(l)


func _add_inter(id: String, label: String, pos: Vector3, radius: float = 0.5, enabled: bool = false) -> Interactable:
	var it := Interactable.new().setup(id, label, radius, true, true)
	it.position = pos
	it.enabled = enabled
	add_child(it)
	it.used.connect(_on_used)
	_inter[id] = it
	return it


func _enable(id: String) -> void:
	if _inter.has(id):
		var it: Interactable = _inter[id]
		it.enabled = true
		it.is_used = false


func _disable(id: String) -> void:
	if _inter.has(id):
		_inter[id].enabled = false


func _rooms_floor(rect: Rect2, y_top: float, mat: Material, collide: bool = true, thickness: float = 0.1) -> void:
	_box(Vector3(rect.size.x, thickness, rect.size.y), Vector3(rect.position.x + rect.size.x * 0.5, y_top - thickness * 0.5, rect.position.y + rect.size.y * 0.5), mat, collide)


func _on_used(inter: Interactable) -> void:
	if _busy or _done:
		return
	_busy = true
	inter.is_used = true
	inter.enabled = false
	match inter.id:
		# ---- Memory I
		"m1_appa":
			await Game.play_lines(ContentDB.dialogue("mem_child_1").get("lines", []))
			_step = 1
			_enable("m1_lamp")
			Game.set_memory_objective("Look at the lamp. Listen to what Appa says.")
		"m1_lamp":
			await Game.play_lines(ContentDB.dialogue("mem_child_2").get("lines", []))
			_step = 2
			_enable("m1_ink")
			Game.set_memory_objective("Look at what little Amrutha wrote in her notebook.")
		"m1_ink":
			await Game.play_lines(ContentDB.dialogue("mem_child_3").get("lines", []))
			_finish()
		# ---- Memory II
		"m2_nandu":
			await Game.play_lines(ContentDB.dialogue("mem_college_1").get("lines", []))
			_m2["nandu"] = true
			_enable("m2_kiran")
			_enable("m2_desk")
			Game.set_memory_objective("Kiran has stopped writing. Read the margin of her case notes.")
		"m2_kiran":
			await Game.play_lines([["Kiran", "She's brilliant, isn't she? We're all so lucky to have her."], ["", "Kiran smiles. It does not reach her eyes. Her pen lies still on her case notes."]])
		"m2_desk":
			await Game.play_lines(ContentDB.dialogue("mem_college_2").get("lines", []))
			_m2["desk"] = true
			_enable("m2_podium")
			Game.set_memory_objective("Practise Appa's closing line at the podium.")
		"m2_podium":
			await Game.play_lines(ContentDB.dialogue("mem_college_3").get("lines", []))
			_finish()
		# ---- Memory III
		"m3_phone":
			await Game.play_lines(ContentDB.dialogue("mem_betrayal_2").get("lines", []))
			_step = 2
			_enable("m3_message")
			Game.set_memory_objective("By morning the clip has travelled. Read what the group is saying on the corridor wall.")
		"m3_message":
			await Game.play_lines(ContentDB.dialogue("mem_betrayal_3").get("lines", []))
			_step = 3
			_enable("m3_complaint")
			Game.set_memory_objective("Her written complaint is on the desk inside the classroom. Read the reply.")
		"m3_complaint":
			await Game.play_lines(ContentDB.dialogue("mem_betrayal_4").get("lines", []))
			_finish()
		# ---- Memory IV
		"m4_letter":
			await Game.play_lines(ContentDB.dialogue("mem_letter_2").get("lines", []))
			_finish()
	_busy = false


func _door_reached() -> void:
	if _done or _busy or _step != 0 or memory_id != "memory_betrayal":
		return
	_busy = true
	_step = 1
	await Game.play_lines(ContentDB.dialogue("mem_betrayal_1").get("lines", []))
	_enable("m3_phone")
	Game.set_memory_objective("Someone is recording from the corridor. Look at who is holding the phone.")
	_busy = false


func _finish() -> void:
	if _done:
		return
	_done = true
	Game.finish_memory(memory_id)


# =====================================================================
#  Memory I — The Lamp (childhood, staff quarters, 15 years ago)
# =====================================================================
func _build_childhood() -> void:
	_set_env(Color(0.02, 0.02, 0.03), Color(0.4, 0.3, 0.22), 0.45, Color(0.1, 0.07, 0.05), 0.012)
	_moon = DirectionalLight3D.new()
	_moon.rotation_degrees = Vector3(-35, 40, 0)
	_moon.light_color = Color(0.5, 0.6, 0.9)
	_moon.light_energy = 0.15
	add_child(_moon)

	var plaster := _mat(Color(0.46, 0.37, 0.27), 0.95)
	var wood := _mat(Color(0.26, 0.17, 0.1), 0.8)
	var wood_dark := _mat(Color(0.16, 0.11, 0.07), 0.8)
	# Room shell x[-3.6,3.6] z[-3.2,3.2]
	_rooms_floor(Rect2(-3.6, -3.2, 7.2, 6.4), 0.02, _mat(Color(0.3, 0.2, 0.12), 0.85))
	_box(Vector3(7.4, 0.05, 6.6), Vector3(0, 3.04, 0), plaster, false)          # ceiling
	_box(Vector3(7.4, 3.0, 0.2), Vector3(0, 1.5, -3.3), plaster)                # north
	_box(Vector3(7.4, 3.0, 0.2), Vector3(0, 1.5, 3.3), plaster)                 # south
	_box(Vector3(0.2, 3.0, 6.8), Vector3(-3.7, 1.5, 0), plaster)                # west
	_box(Vector3(0.2, 3.0, 6.8), Vector3(3.7, 1.5, 0), plaster)                 # east
	# Window on the north wall with night sea beyond
	_box(Vector3(2.0, 1.35, 0.06), Vector3(0.6, 1.75, -3.19), _mat(Color(0.06, 0.1, 0.2), 0.3, 0.2, Color(0.1, 0.16, 0.32), 0.5), false)
	_box(Vector3(0.08, 1.45, 0.12), Vector3(0.6, 1.73, -3.16), wood_dark, false)
	_box(Vector3(2.1, 0.08, 0.12), Vector3(0.6, 1.73, -3.16), wood_dark, false)
	_box(Vector3(2.4, 1.0, 0.2), Vector3(0.6, 0.55, -3.1), _mat(Color(0.5, 0.4, 0.3), 0.95), false)

	# Table in the middle
	_box(Vector3(1.7, 0.08, 0.95), Vector3(0, 0.76, 0.3), wood, true)
	for lx in [-0.72, 0.72]:
		for lz in [-0.36, 0.36]:
			_box(Vector3(0.08, 0.72, 0.08), Vector3(lx, 0.38, 0.3 + lz), wood_dark, false)
	# The brass lamp — heart of the room
	var brass := _mat(Color(0.8, 0.6, 0.3), 0.3, 0.85)
	_cyl(0.14, 0.1, 0.05, Vector3(-0.45, 0.825, 0.28), brass)
	_cyl(0.03, 0.03, 0.36, Vector3(-0.45, 1.03, 0.28), brass)
	_cyl(0.05, 0.05, 0.08, Vector3(-0.45, 1.24, 0.28), brass)
	var shade_mat := _mat(Color(0.92, 0.72, 0.4), 0.6, 0.0, Color(1.0, 0.72, 0.36), 2.0)
	_cyl(0.27, 0.12, 0.3, Vector3(-0.45, 1.42, 0.28), shade_mat)
	_lamp_light = _light(Vector3(-0.45, 1.6, 0.28), Color(1.0, 0.74, 0.42), 2.2, 8.5, 0.07, 1.1)
	_light(Vector3(1.2, 2.3, 1.2), Color(0.55, 0.42, 0.3), 0.55, 7.0, 0.05, 0.8)

	# Notebook, ink bottle, ink stains
	_box(Vector3(0.34, 0.03, 0.44), Vector3(0.32, 0.815, 0.42), _mat(Color(0.82, 0.78, 0.66), 0.9), false, Vector3(0, 0.35, 0))
	_box(Vector3(0.3, 0.008, 0.38), Vector3(0.33, 0.834, 0.43), _mat(Color(0.2, 0.26, 0.42), 0.7), false, Vector3(0, 0.35, 0))
	_cyl(0.035, 0.028, 0.07, Vector3(0.64, 0.875, 0.22), _mat(Color(0.04, 0.05, 0.12), 0.25))
	_sph(0.09, Vector3(0.62, 0.806, 0.48), _mat(Color(0.06, 0.08, 0.2), 0.25), Vector3(1.0, 0.06, 0.8))
	_sph(0.05, Vector3(0.2, 0.806, 0.72), _mat(Color(0.06, 0.08, 0.2), 0.25), Vector3(1.0, 0.08, 0.7))
	# Shelf, stool, cupboard
	_box(Vector3(1.4, 0.06, 0.35), Vector3(2.6, 1.6, -3.05), wood, false)
	_box(Vector3(1.0, 0.5, 0.3), Vector3(2.8, 1.9, -3.06), _mat(Color(0.35, 0.3, 0.25), 0.9), false)
	_box(Vector3(0.9, 1.1, 0.45), Vector3(-3.2, 0.57, 1.6), wood_dark, true)
	_box(Vector3(0.8, 2.1, 0.5), Vector3(3.2, 1.06, 2.2), wood_dark, true)  # cupboard

	# Appa (north side, facing south) and little Amrutha (south side, facing north)
	_chair(Vector3(0.0, 0.02, -0.42), PI)
	_chair(Vector3(-0.05, 0.02, 1.05), 0.1)
	_person(Vector3(0.0, 0.02, -0.42), PI, Color(0.46, 0.42, 0.34), Color(0.32, 0.3, 0.28), true)
	_person(Vector3(-0.05, 0.02, 1.05), 0.1, Color(0.42, 0.34, 0.4), Color(0.08, 0.06, 0.05), true)
	# Ink on the little hand
	_sph(0.05, Vector3(-0.05, 0.55, 0.64), _mat(Color(0.06, 0.08, 0.2), 0.3), Vector3(1.5, 0.5, 1.4))

	_add_inter("m1_appa", "Sit with Appa", Vector3(0.0, 1.1, -0.3), 0.6, true)
	_add_inter("m1_lamp", "Look at the lamp", Vector3(-0.45, 1.3, 0.28), 0.5, false)
	_add_inter("m1_ink", "Look at her notebook", Vector3(0.32, 0.95, 0.45), 0.42, false)


# =====================================================================
#  Memory II — The Moot Court (Nilaya Law College, four years ago)
# =====================================================================
func _build_college() -> void:
	_set_env(Color(0.02, 0.02, 0.025), Color(0.3, 0.26, 0.22), 0.5, Color(0.06, 0.05, 0.04), 0.01)
	var panel := _mat(Color(0.24, 0.18, 0.12), 0.85)
	var wood := _mat(Color(0.3, 0.2, 0.12), 0.75)
	var wood_dark := _mat(Color(0.16, 0.11, 0.07), 0.8)
	# Hall x[-5.5,5.5] z[-4,4]
	_rooms_floor(Rect2(-5.5, -4.0, 11.0, 8.0), 0.02, _mat(Color(0.28, 0.2, 0.13), 0.8))
	_box(Vector3(11.4, 0.05, 8.4), Vector3(0, 3.04, 0), panel, false)
	_box(Vector3(11.4, 3.0, 0.2), Vector3(0, 1.5, -4.1), panel)
	_box(Vector3(11.4, 3.0, 0.2), Vector3(0, 1.5, 4.1), panel)
	_box(Vector3(0.2, 3.0, 8.4), Vector3(-5.6, 1.5, 0), panel)
	_box(Vector3(0.2, 3.0, 8.4), Vector3(5.6, 1.5, 0), panel)
	# Wainscoting strip
	_box(Vector3(11.0, 1.0, 0.06), Vector3(0, 0.52, -3.97), wood_dark, false)
	# Judge's bench
	_box(Vector3(5.2, 1.0, 0.8), Vector3(0, 0.52, -3.2), wood, true)
	_box(Vector3(5.4, 1.5, 0.14), Vector3(0, 1.75, -3.7), wood_dark, false)
	_label3d("NILAYA LAW COLLEGE  ·  MOOT COURT", Vector3(0, 2.45, -3.9), 0.0, 72, Color(0.88, 0.76, 0.52), 0.0068)
	# Podium (where young Amrutha practises)
	_box(Vector3(0.8, 1.05, 0.55), Vector3(-1.9, 0.545, -1.7), wood, true)
	_box(Vector3(0.95, 0.06, 0.68), Vector3(-1.9, 1.1, -1.7), wood_dark, false)
	# Team table + chairs
	_box(Vector3(3.0, 0.08, 0.85), Vector3(2.6, 0.78, -0.8), wood, true)
	for lx in [-1.35, 1.35]:
		for lz in [-0.33, 0.33]:
			_box(Vector3(0.08, 0.74, 0.08), Vector3(2.6 + lx, 0.39, -0.8 + lz), wood_dark, false)
	_chair(Vector3(1.7, 0.02, -0.25), 0.25)
	_chair(Vector3(3.3, 0.02, -0.25), 0.0)
	_chair(Vector3(2.2, 0.02, -1.45), PI)
	_box(Vector3(0.55, 0.03, 0.75), Vector3(3.1, 0.835, -0.8), _mat(Color(0.86, 0.83, 0.74), 0.9), false, Vector3(0, 0.18, 0))
	_box(Vector3(0.5, 0.012, 0.7), Vector3(2.25, 0.834, -0.72), _mat(Color(0.8, 0.78, 0.7), 0.9), false, Vector3(0, -0.2, 0))
	# Whiteboard on the west wall with the closing line
	_box(Vector3(0.06, 1.6, 3.2), Vector3(-5.46, 1.8, 0.2), _mat(Color(0.72, 0.74, 0.72), 0.5), false)
	_label3d("A LAMP DOES NOT STOP\nBEING A LAMP", Vector3(-5.4, 2.05, 0.2), PI * 0.5, 56, Color(0.1, 0.14, 0.3), 0.006)
	# audience benches (visual only)
	for row in 2:
		_box(Vector3(5.5, 0.45, 0.5), Vector3(0, 0.24, 1.6 + row * 1.1), wood_dark, true)
		_box(Vector3(5.5, 0.5, 0.1), Vector3(0, 0.7, 1.9 + row * 1.1), wood_dark, false)
	# Lights
	_light(Vector3(0, 2.6, 0.2), Color(1.0, 0.85, 0.65), 1.7, 12.0, 0.08, 0.9)
	_light(Vector3(-2.8, 2.6, 1.6), Color(1.0, 0.82, 0.62), 0.6, 7.5, 0.06, 1.1)
	_light(Vector3(2.8, 2.6, 1.6), Color(1.0, 0.82, 0.62), 0.6, 7.5, 0.06, 1.0)

	# Nandu (standing, left of the table), Kiran (sitting at the table)
	_person(Vector3(0.5, 0.02, 0.5), -2.3, Color(0.2, 0.26, 0.4), Color(0.1, 0.08, 0.07), false)
	_person(Vector3(3.3, 0.02, -0.22), 0.15, Color(0.42, 0.2, 0.22), Color(0.1, 0.07, 0.06), true)
	_sph(0.06, Vector3(3.05, 0.62, 0.05), _mat(Color(0.75, 0.12, 0.1), 0.7), Vector3(0.5, 0.5, 1.4))

	_add_inter("m2_nandu", "Talk to Nandu", Vector3(0.5, 1.3, 0.4), 0.65, true)
	_add_inter("m2_kiran", "Talk to Kiran", Vector3(3.15, 1.15, 0.0), 0.6, false)
	_add_inter("m2_desk", "Read Kiran's case notes", Vector3(2.25, 0.95, -0.72), 0.45, false)
	_add_inter("m2_podium", "Practise at the podium", Vector3(-1.9, 1.25, -1.7), 0.6, false)


# =====================================================================
#  Memory III — The Recording (night of the college fest)
# =====================================================================
func _build_betrayal() -> void:
	_set_env(Color(0.02, 0.03, 0.06), Color(0.25, 0.3, 0.45), 0.5, Color(0.05, 0.07, 0.12), 0.016)
	var plaster := _mat(Color(0.36, 0.34, 0.36), 0.95)
	var wood := _mat(Color(0.26, 0.18, 0.12), 0.8)
	var wood_dark := _mat(Color(0.16, 0.12, 0.09), 0.8)

	# Floors + ceilings: corridor x[-2,2] z[-9,9], classroom x[-7.5,-2] z[-5,1]
	_rooms_floor(Rect2(-2.0, -9.0, 4.0, 18.0), 0.02, _mat(Color(0.2, 0.15, 0.14), 0.95))
	_rooms_floor(Rect2(-7.5, -5.0, 5.5, 6.0), 0.02, _mat(Color(0.24, 0.2, 0.17), 0.9))
	_box(Vector3(4.4, 0.05, 18.4), Vector3(0, 3.04, 0), plaster, false)
	_box(Vector3(5.9, 0.05, 6.4), Vector3(-4.75, 3.04, -2.0), plaster, false)
	# corridor runner
	_box(Vector3(0.95, 0.012, 17.2), Vector3(0, 0.026, 0), _mat(Color(0.28, 0.1, 0.1), 0.95), false)

	# Corridor walls
	_box(Vector3(0.2, 3.0, 18.4), Vector3(2.1, 1.5, 0.0), plaster)
	_box(Vector3(4.4, 3.0, 0.2), Vector3(0, 1.5, -9.1), plaster)
	_box(Vector3(4.4, 3.0, 0.2), Vector3(0, 1.5, 9.1), plaster)
	_box(Vector3(0.2, 3.0, 6.0), Vector3(-2.1, 1.5, -6.1), plaster)
	_box(Vector3(0.2, 3.0, 10.2), Vector3(-2.1, 1.5, 4.0), plaster)
	_box(Vector3(0.2, 0.4, 2.2), Vector3(-2.1, 2.8, -2.1), plaster)
	# Classroom walls
	_box(Vector3(0.2, 3.0, 6.4), Vector3(-7.6, 1.5, -2.0), plaster)
	_box(Vector3(5.6, 3.0, 0.4), Vector3(-4.8, 1.4, -5.1), plaster)
	_box(Vector3(5.6, 3.0, 0.2), Vector3(-4.8, 1.5, 1.1), plaster)
	# Ajar classroom door leaf
	_box(Vector3(0.07, 2.1, 0.95), Vector3(-1.72, 1.07, -2.62), wood_dark, false, Vector3(0, -0.85, 0))

	# Classroom furniture
	_mini_desk(Vector3(-4.3, 0, -3.5), 0.2)
	_mini_desk(Vector3(-3.9, 0, -1.0), -0.15)
	_mini_desk(Vector3(-5.9, 0, -0.5), 0.1)
	# Teacher / office desk with the complaint on it
	_box(Vector3(1.25, 0.08, 0.7), Vector3(-6.35, 0.78, -2.1), wood, true)
	for lx in [-0.52, 0.52]:
		for lz in [-0.26, 0.26]:
			_box(Vector3(0.07, 0.75, 0.07), Vector3(-6.35 + lx, 0.39, -2.1 + lz), wood_dark, false)
	_box(Vector3(0.36, 0.02, 0.46), Vector3(-6.35, 0.832, -2.1), _mat(Color(0.8, 0.78, 0.7), 0.9), false, Vector3(0, 0.2, 0))
	_box(Vector3(0.07, 0.015, 0.07), Vector3(-6.48, 0.848, -1.98), _mat(Color(0.65, 0.15, 0.12), 0.7), false, Vector3(0, 0.2, 0))
	_box(Vector3(1.3, 1.5, 0.2), Vector3(-7.45, 0.9, -2.1), wood_dark, true)  # shelf behind the desk

	# Young Amrutha inside, crying, Nandu's coat around her shoulders
	var ammu := _person(Vector3(-3.15, 0.02, -2.45), 1.15, Color(0.42, 0.38, 0.5), Color(0.08, 0.06, 0.05), true)
	_box(Vector3(0.62, 0.3, 0.44), Vector3(0, 1.06, 0.02), _mat(Color(0.15, 0.2, 0.3), 0.95), false, Vector3.ZERO, ammu)
	_sph(0.06, Vector3(-0.02, 0.76, -0.36), _mat(Color(0.6, 0.5, 0.42), 0.9), Vector3(1.4, 1.4, 2.0), ammu)  # hands over face
	# a falling tear / phone glow on the floor
	_box(Vector3(0.09, 0.015, 0.17), Vector3(-3.75, 0.035, -2.2), _mat(Color(0.05, 0.05, 0.07), 0.3, 0.4), false, Vector3(0, 0.6, 0))
	_sph(0.02, Vector3(-3.75, 0.05, -2.14), _mat(Color(0.85, 0.3, 0.2), 0.3, 0.0, Color(1, 0.3, 0.2), 2.0))

	# Kiran in the corridor, phone raised toward the door
	var kiran := _person(Vector3(0.85, 0.02, -0.75), PI * 0.5, Color(0.42, 0.2, 0.22), Color(0.08, 0.06, 0.05), false)
	_box(Vector3(0.1, 0.16, 0.025), Vector3(0.0, 1.34, -0.3), _mat(Color(0.05, 0.05, 0.06), 0.3, 0.4), false, Vector3.ZERO, kiran)
	_sph(0.02, Vector3(0.09, 1.34, -0.315), _mat(Color(1.0, 0.35, 0.25), 0.3, 0.0, Color(1, 0.3, 0.2), 2.5), Vector3.ONE, kiran)
	_sph(0.06, Vector3(0.18, 1.24, -0.22), _mat(Color(0.75, 0.12, 0.1), 0.7), Vector3(0.5, 0.5, 1.3), kiran)  # red thread bracelet

	# Group message on the east corridor wall
	_box(Vector3(0.04, 0.9, 1.3), Vector3(1.97, 1.6, 2.4), _mat(Color(0.78, 0.76, 0.69), 0.9), false)
	_box(Vector3(0.02, 0.13, 1.2), Vector3(1.94, 1.94, 2.4), _mat(Color(0.16, 0.18, 0.24), 0.8), false)
	_box(Vector3(0.02, 0.5, 0.9), Vector3(1.94, 1.58, 2.4), _mat(Color(0.68, 0.67, 0.62), 0.9), false)
	_sph(0.07, Vector3(1.92, 1.36, 2.8), _mat(Color(0.85, 0.76, 0.3), 0.7), Vector3(0.3, 1.0, 1.0))  # drawn laughing emoji

	# Lights
	_light(Vector3(0.0, 2.5, 4.6), Color(0.55, 0.65, 0.95), 0.75, 9.5, 0.18, 1.2)
	_light(Vector3(0.0, 2.5, -3.6), Color(0.55, 0.65, 0.95), 0.55, 8.0, 0.3, 1.5)
	_light(Vector3(-4.6, 2.5, -2.0), Color(0.62, 0.7, 0.95), 0.95, 8.0, 0.14, 1.0)
	# Basketball-style banners along the east wall
	for bz in [-6.0, -3.5, 6.0]:
		_box(Vector3(0.04, 1.2, 0.7), Vector3(1.98, 2.0, bz), _mat(Color(0.2, 0.24, 0.4), 0.9), false)

	_add_inter("m3_phone", "Look at who is holding the phone", Vector3(0.42, 1.35, -0.75), 0.58, false)
	_add_inter("m3_message", "Read the group message", Vector3(1.62, 1.6, 2.4), 0.68, false)
	_add_inter("m3_complaint", "Read the complaint on the desk", Vector3(-6.3, 0.98, -2.05), 0.48, false)

	# Door trigger
	var trig := Area3D.new()
	trig.name = "DoorTrigger"
	trig.collision_layer = 8
	trig.collision_mask = 1
	trig.monitoring = true
	trig.monitorable = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 2.0, 1.6)
	cs.shape = shape
	trig.add_child(cs)
	trig.position = Vector3(-1.45, 1.0, -2.1)
	add_child(trig)
	trig.body_entered.connect(_on_door_trigger)


func _on_door_trigger(body: Node) -> void:
	if body is Player:
		_door_reached()


func _mini_desk(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var wood := _mat(Color(0.26, 0.18, 0.12), 0.8)
	_box(Vector3(1.15, 0.06, 0.55), Vector3(0, 0.72, 0), wood, false, Vector3.ZERO, root)
	_box(Vector3(0.12, 0.7, 0.45), Vector3(-0.42, 0.35, 0), _mat(Color(0.16, 0.12, 0.09), 0.8), false, Vector3.ZERO, root)
	_box(Vector3(0.12, 0.7, 0.45), Vector3(0.42, 0.35, 0), _mat(Color(0.16, 0.12, 0.09), 0.8), false, Vector3.ZERO, root)


# =====================================================================
#  Memory IV — The Last Letter (shore behind Nilaya Sands)
# =====================================================================
func _build_letter() -> void:
	_set_env(Color(0.09, 0.1, 0.2), Color(0.32, 0.34, 0.5), 0.7, Color(0.24, 0.26, 0.4), 0.014)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-13, 108, 0)
	sun.light_color = Color(1.0, 0.62, 0.46)
	sun.light_energy = 0.75
	add_child(sun)

	# Sand + sea
	_box(Vector3(44, 0.1, 22), Vector3(0, -0.03, 5.0), _mat(Color(0.4, 0.33, 0.28), 1.0), true)
	_box(Vector3(90, 0.04, 50), Vector3(0, 0.0, 40.0), _mat(Color(0.04, 0.07, 0.15), 0.08, 0.35), false)
	var barrier := StaticBody3D.new()
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(60, 3.0, 0.4)
	bcs.shape = bsh
	barrier.add_child(bcs)
	barrier.position = Vector3(0, 1.5, 13.6)
	add_child(barrier)

	# Bench facing the sea
	var wood := _mat(Color(0.25, 0.2, 0.16), 0.9)
	_box(Vector3(1.8, 0.08, 0.5), Vector3(0, 0.47, 0.0), wood, true)
	_box(Vector3(1.8, 0.5, 0.07), Vector3(0, 0.84, 0.27), wood, true)
	for lx in [-0.75, 0.75]:
		_box(Vector3(0.08, 0.47, 0.48), Vector3(lx, 0.235, 0.0), wood, true)
	# Letter + wax seal on the seat
	_box(Vector3(0.36, 0.025, 0.25), Vector3(0, 0.523, 0.02), _mat(Color(0.88, 0.84, 0.72), 0.9), false, Vector3(0, 0.18, 0))
	_sph(0.032, Vector3(0.02, 0.542, 0.02), _mat(Color(0.62, 0.14, 0.12), 0.6), Vector3(1.0, 0.4, 1.0))
	# Warm lantern on the sand beside the bench
	_cyl(0.1, 0.07, 0.05, Vector3(1.05, 0.045, 0.35), _mat(Color(0.18, 0.16, 0.14), 0.5, 0.6))
	_cyl(0.08, 0.08, 0.24, Vector3(1.05, 0.19, 0.35), _mat(Color(1.0, 0.78, 0.45), 0.4, 0.0, Color(1.0, 0.72, 0.38), 1.8))
	_cyl(0.11, 0.06, 0.06, Vector3(1.05, 0.34, 0.35), _mat(Color(0.18, 0.16, 0.14), 0.5, 0.6))
	_light(Vector3(1.05, 0.55, 0.35), Color(1.0, 0.72, 0.42), 1.4, 7.5, 0.12, 1.0)
	_light(Vector3(0, 2.2, 4.0), Color(0.62, 0.62, 0.9), 0.4, 10.0, 0.05, 0.8)

	# Two palms framing the bench
	_palm(-3.4, -1.4, 5.2)
	_palm(3.9, -2.4, 5.8)

	_add_inter("m4_letter", "Read Appa's letter", Vector3(0, 0.72, 0.02), 0.52, true)


func _palm(x: float, z: float, height: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.02, z)
	add_child(root)
	_cyl(0.2, 0.11, height, Vector3(0, height * 0.5, 0), _mat(Color(0.17, 0.14, 0.11), 0.95), true, Vector3.ZERO, root)
	var leaf := _mat(Color(0.07, 0.12, 0.09), 0.9)
	for k in 7:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, height, 0)
		pivot.rotation.y = k * TAU / 7.0 + 0.2
		root.add_child(pivot)
		var droop := -0.44 - 0.14 * (k % 3)
		_box(Vector3(2.5, 0.035, 0.46), Vector3(cos(droop) * 1.16, sin(droop) * 1.16, 0), leaf, false, Vector3(0, 0, droop), pivot)

