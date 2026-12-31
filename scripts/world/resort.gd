class_name ResortWorld
extends Node3D
## Procedurally builds Nilaya Sands: lobby, dining room, corridor, five north
## rooms (Ashwin, Praveen, Kishore, bathroom, staff room), plus forecourt,
## pool deck, shore and sea. Owns every clue, hazard, NPC and light, and
## routes interactions to Game.
##
## PLAN (x east, z south, floor y = 0, wall height 3):
##   Lobby    x[-10,  3] z[-3,  6]    entrance gap x[-7.5,-5.0] at z=6
##   Dining   x[  3, 16] z[-3,  6]    south opening x[7.5,10.5] at z=6
##   Corridor x[-10, 16] z[-5.5,-3]   openings to lobby x[-8,-4], dining x[12.5,14.5]
##   North rooms z[-12,-5.5]: Ashwin x[-10,-5], Praveen x[-5,0], Kishore x[0,5],
##                            Bathroom x[5,10], Staff room x[10,16]
##   Outside: forecourt z>6, pool deck x[3,22] z[6,18], pool x[7,17] z[10,16],
##            sand z[18,33], sea z>33, shore bench at (-15.5, 21.5).

const SPAWN_POINTS := {
	1: [Vector3(-6.25, 0.1, 12.6), 0.0],
	2: [Vector3(-6.25, 0.1, 4.2), 0.0],
	3: [Vector3(-5.2, 0.1, 4.4), 0.35],
	4: [Vector3(-6.25, 0.1, 4.2), 0.0],
	5: [Vector3(-5.6, 0.1, 4.9), -0.45],
	6: [Vector3(8.4, 0.1, 4.9), 0.0],
}

const WALL_COL := Color(0.4, 0.36, 0.3)
const FLOOR_LOBBY := Color(0.3, 0.17, 0.14)
const FLOOR_DINING := Color(0.28, 0.2, 0.13)
const FLOOR_CORRIDOR := Color(0.25, 0.16, 0.14)
const FLOOR_ROOM := Color(0.3, 0.24, 0.18)
const FLOOR_TILE := Color(0.34, 0.4, 0.42)
const FLOOR_STAFF := Color(0.22, 0.2, 0.17)

var player: Player = null
var _environment: WorldEnvironment
var _env: Environment
var _moon: DirectionalLight3D
var _interior_lights: Array = []
var _exterior_lights: Array = []
var _blackout: bool = false
var _mats: Dictionary = {}
var _inter: Dictionary = {}

var _kiran_root: Node3D
var _finale_ghost: Node3D
var _finale_mat: StandardMaterial3D
var _peek_ghost: Node3D
var _peek_mat: StandardMaterial3D
var _lamp_light: OmniLight3D
var _lamp_shade_mat: StandardMaterial3D
var _confront: bool = false
var _red_card_visuals: Dictionary = {}


func _ready() -> void:
	_build_environment()
	_build_ground_and_floors()
	_build_walls()
	_build_doors()
	_build_lobby()
	_build_corridor()
	_build_rooms()
	_build_dining()
	_build_exterior()
	_build_lights()
	_build_people()
	_build_red_file()
	_build_interactables()
	refresh_state()


# =====================================================================
#  Material + mesh helpers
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


func _box(size: Vector3, pos: Vector3, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO, parent: Node = null, node_name: String = "Box") -> Node3D:
	var host: Node = parent if parent != null else self
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.name = node_name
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
		mesh.position = Vector3.ZERO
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
	cm.rings = 2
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
	sm.radial_segments = 16
	sm.rings = 8
	mesh.mesh = sm
	mesh.material_override = mat
	mesh.position = pos
	mesh.scale = scale
	(parent if parent != null else self).add_child(mesh)
	return mesh


func _label3d(text: String, pos: Vector3, rot_y: float, size: int, color: Color, pixel: float = 0.01, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0.03, 0.025, 0.02, 0.95)
	l.position = pos
	l.rotation.y = rot_y
	l.shaded = false
	l.double_sided = false
	(parent if parent != null else self).add_child(l)
	return l


func _flat_light(pos: Vector3, color: Color, energy: float, light_range: float, flicker: float = 0.12, speed: float = 1.0, interior: bool = true) -> FlickerLight:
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
	if interior:
		_interior_lights.append(l)
	else:
		_exterior_lights.append(l)
	return l


# =====================================================================
#  Environment, ground, floors, ceilings
# =====================================================================
func _build_environment() -> void:
	_environment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.012, 0.02, 0.045)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.17, 0.21, 0.33)
	_env.ambient_light_energy = 0.6
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.055, 0.085, 0.16)
	_env.fog_light_energy = 0.7
	_env.fog_density = 0.011
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.1
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.07
	_environment.environment = _env
	add_child(_environment)

	_moon = DirectionalLight3D.new()
	_moon.rotation_degrees = Vector3(-46, 30, 0)
	_moon.light_color = Color(0.55, 0.68, 1.0)
	_moon.light_energy = 0.32
	_moon.shadow_enabled = true
	add_child(_moon)


func _build_ground_and_floors() -> void:
	# One big ground collider at y = 0. Visual slabs sit a hair above it.
	_box(Vector3(160, 0.5, 140), Vector3(0, -0.25, 15), _mat(Color(0.07, 0.075, 0.09), 0.75), true, Vector3.ZERO, null, "Ground")

	# Interior floor slabs (top at y = 0.02)
	_box(Vector3(13, 0.1, 9), Vector3(-3.5, -0.03, 1.5), _mat(FLOOR_LOBBY, 0.95), true, Vector3.ZERO, null, "FloorLobby")
	_box(Vector3(13, 0.1, 9), Vector3(9.5, -0.03, 1.5), _mat(FLOOR_DINING, 0.85), true, Vector3.ZERO, null, "FloorDining")
	_box(Vector3(26, 0.1, 2.5), Vector3(3, -0.03, -4.25), _mat(FLOOR_CORRIDOR, 0.95), true, Vector3.ZERO, null, "FloorCorridor")
	_box(Vector3(5, 0.1, 6.5), Vector3(-7.5, -0.03, -8.75), _mat(FLOOR_ROOM, 0.9), true, Vector3.ZERO, null, "FloorAshwin")
	_box(Vector3(5, 0.1, 6.5), Vector3(-2.5, -0.03, -8.75), _mat(FLOOR_ROOM, 0.9), true, Vector3.ZERO, null, "FloorPraveen")
	_box(Vector3(5, 0.1, 6.5), Vector3(2.5, -0.03, -8.75), _mat(FLOOR_ROOM, 0.9), true, Vector3.ZERO, null, "FloorKishore")
	_box(Vector3(5, 0.1, 6.5), Vector3(7.5, -0.03, -8.75), _mat(FLOOR_TILE, 0.6), true, Vector3.ZERO, null, "FloorBathroom")
	_box(Vector3(6, 0.1, 6.5), Vector3(13, -0.03, -8.75), _mat(FLOOR_STAFF, 0.9), true, Vector3.ZERO, null, "FloorStaff")

	# Ceiling + roof slab (visual only)
	_box(Vector3(26.2, 0.05, 18.2), Vector3(3, 3.03, -3), _mat(Color(0.09, 0.085, 0.08), 1.0), false, Vector3.ZERO, null, "Ceiling")
	_box(Vector3(27.0, 0.22, 19.0), Vector3(3, 3.18, -3), _mat(Color(0.1, 0.1, 0.115), 0.9), false, Vector3.ZERO, null, "Roof")

	# Corridor runner carpet
	_box(Vector3(25.2, 0.012, 0.95), Vector3(3, 0.026, -4.25), _mat(Color(0.3, 0.1, 0.1), 0.95), false, Vector3.ZERO, null, "Runner")


# =====================================================================
#  Walls
# =====================================================================
func _wx(x0: float, x1: float, z: float, y0: float = 0.0, y1: float = 3.0) -> void:
	var h := y1 - y0
	_box(Vector3(x1 - x0, h, 0.2), Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z), _mat(WALL_COL, 0.95), true, Vector3.ZERO, null, "WallX")


func _wz(x: float, z0: float, z1: float, y0: float = 0.0, y1: float = 3.0) -> void:
	var h := y1 - y0
	_box(Vector3(0.2, h, z1 - z0), Vector3(x, y0 + h * 0.5, (z0 + z1) * 0.5), _mat(WALL_COL, 0.95), true, Vector3.ZERO, null, "WallZ")


func _build_walls() -> void:
	# ---- Exterior
	_wx(-10, 16, -12.0)                                    # north
	_wz(-10.0, -12, 6)                                     # west
	_wz(16.0, -12, 6)                                      # east
	# south wall at z=6: lobby entrance gap [-7.5,-5.0], dining opening [7.5,10.5]
	_wx(-10.0, -7.5, 6.0)
	_wx(-7.5, -5.0, 6.0, 2.6, 3.0)
	_wx(-5.0, 7.5, 6.0)
	_wx(7.5, 10.5, 6.0, 2.6, 3.0)
	_wx(10.5, 16.0, 6.0)

	# ---- Lobby / dining partition at x=3, opening z[-1.5, 3.5]
	_wz(3.0, -3.0, -1.5)
	_wz(3.0, -1.5, 3.5, 2.6, 3.0)
	_wz(3.0, 3.5, 6.0)

	# ---- Corridor south wall at z=-3: lobby opening x[-8,-4], dining doorway x[12.5,14.5]
	_wx(-10.0, -8.0, -3.0)
	_wx(-8.0, -4.0, -3.0, 2.6, 3.0)
	_wx(-4.0, 12.5, -3.0)
	_wx(12.5, 14.5, -3.0, 2.6, 3.0)
	_wx(14.5, 16.0, -3.0)

	# ---- Corridor north wall at z=-5.5 with 5 doorways
	_wx(-10.0, -8.2, -5.5)
	_wx(-8.2, -7.0, -5.5, 2.2, 3.0)
	_wx(-7.0, -3.2, -5.5)
	_wx(-3.2, -2.0, -5.5, 2.2, 3.0)
	_wx(-2.0, 1.8, -5.5)
	_wx(1.8, 3.0, -5.5, 2.2, 3.0)
	_wx(3.0, 6.8, -5.5)
	_wx(6.8, 8.0, -5.5, 2.2, 3.0)
	_wx(8.0, 12.2, -5.5)
	_wx(12.2, 13.4, -5.5, 2.2, 3.0)
	_wx(13.4, 16.0, -5.5)

	# ---- Partition walls between north rooms
	_wz(-5.0, -12.0, -5.5)
	_wz(0.0, -12.0, -5.5)
	_wz(5.0, -12.0, -5.5)
	_wz(10.0, -12.0, -5.5)

	# Door frames (visual trim around each doorway)
	for gx in [-8.2, -3.2, 1.8, 6.8, 12.2]:
		_box(Vector3(0.07, 2.2, 0.26), Vector3(gx - 0.035, 1.12, -5.5), _mat(Color(0.2, 0.15, 0.11), 0.8), false)
		_box(Vector3(0.07, 2.2, 0.26), Vector3(gx + 1.235, 1.12, -5.5), _mat(Color(0.2, 0.15, 0.11), 0.8), false)
		_box(Vector3(1.3, 0.07, 0.26), Vector3(gx + 0.6, 2.2, -5.5), _mat(Color(0.2, 0.15, 0.11), 0.8), false)


func _build_doors() -> void:
	var entrance := Door.new().configure("entrance", 2.5, "Enter Nilaya Sands")
	entrance.height = 2.45
	entrance.position = Vector3(-7.5, 0.02, 6.0)
	add_child(entrance)

	var door_defs := [
		["ashwin", -8.2, "Open Ashwin's room"],
		["praveen", -3.2, "Open Praveen's room"],
		["kishore", 1.8, "Open Kishore's room"],
		["bathroom", 6.8, "Open the bathroom"],
		["staff", 12.2, "Open the staff room"],
	]
	for d in door_defs:
		var door := Door.new().configure(str(d[0]), 1.2, str(d[2]))
		door.position = Vector3(float(d[1]), 0.02, -5.5)
		if str(d[0]) == "staff":
			door.locked_label = "Staff room door"
			door.locked_message = "The staff room is sealed. A new brass padlock holds it."
			door.locked_dialogue = "inspect_staff_door_locked"
			door.locked_check = Callable(self, "_staff_door_locked")
		add_child(door)


func _staff_door_locked() -> bool:
	return GameState.chapter < 4


# =====================================================================
#  Lobby (x -10..3, z -3..6) — reception, counter lamp, register, Ashwin
# =====================================================================
func _build_lobby() -> void:
	var wood := _mat(Color(0.23, 0.16, 0.11), 0.7)
	var wood_dark := _mat(Color(0.15, 0.1, 0.075), 0.75)
	var brass := _mat(Color(0.72, 0.55, 0.28), 0.35, 0.85)

	# Reception counter
	_box(Vector3(0.9, 1.04, 3.0), Vector3(-8.2, 0.54, 0.4), wood, true, Vector3.ZERO, null, "ReceptionCounter")
	_box(Vector3(1.08, 0.06, 3.16), Vector3(-8.2, 1.08, 0.4), wood_dark, true, Vector3.ZERO, null, "ReceptionTop")
	# Back shelves + pigeonholes
	_box(Vector3(0.18, 1.15, 2.9), Vector3(-9.79, 2.02, 0.4), wood_dark, false)
	for row in 3:
		for col in 3:
			_box(Vector3(0.1, 0.16, 0.34), Vector3(-9.66, 1.72 + row * 0.32, -0.5 + col * 0.9), _mat(Color(0.32, 0.25, 0.18), 0.9), false)
	_label3d("RECEPTION", Vector3(-9.62, 2.76, 0.4), PI * 0.5, 64, Color(0.9, 0.78, 0.52), 0.0072)

	# Register on the counter
	_box(Vector3(0.44, 0.05, 0.32), Vector3(-8.0, 1.135, 1.15), _mat(Color(0.58, 0.5, 0.36), 0.85), false, Vector3(0, 0.1, 0))
	_box(Vector3(0.38, 0.02, 0.28), Vector3(-8.0, 1.168, 1.15), _mat(Color(0.82, 0.8, 0.72), 0.9), false, Vector3(0, 0.1, 0))

	# The old brass lamp with the tiny lamp charm (memory anchor)
	_cyl(0.1, 0.08, 0.06, Vector3(-8.25, 1.14, -0.5), brass)
	_cyl(0.026, 0.026, 0.34, Vector3(-8.25, 1.34, -0.5), brass)
	_lamp_shade_mat = StandardMaterial3D.new()
	_lamp_shade_mat.albedo_color = Color(0.84, 0.65, 0.34)
	_lamp_shade_mat.roughness = 0.5
	_lamp_shade_mat.emission_enabled = true
	_lamp_shade_mat.emission = Color(1.0, 0.76, 0.42)
	_lamp_shade_mat.emission_energy_multiplier = 0.15
	_cyl(0.19, 0.085, 0.24, Vector3(-8.25, 1.54, -0.5), _lamp_shade_mat)
	_sph(0.022, Vector3(-8.25, 1.25, -0.37), _mat(Color(0.85, 0.68, 0.3), 0.3, 0.9))  # charm on a thread
	_lamp_light = OmniLight3D.new()
	_lamp_light.position = Vector3(-8.22, 1.6, -0.5)
	_lamp_light.light_color = Color(1.0, 0.76, 0.44)
	_lamp_light.light_energy = 0.12
	_lamp_light.omni_range = 5.5
	add_child(_lamp_light)

	# Waiting chairs + low table
	_add_armchair(Vector3(0.3, 0.02, 3.0), PI * 0.5, Color(0.3, 0.14, 0.13))
	_add_armchair(Vector3(0.3, 0.02, 1.4), PI * 0.5, Color(0.3, 0.14, 0.13))
	_cyl(0.42, 0.42, 0.05, Vector3(1.45, 0.5, 2.2), wood_dark)
	_cyl(0.05, 0.07, 0.46, Vector3(1.45, 0.25, 2.2), wood_dark)
	# Dead potted palm in the corner
	_cyl(0.24, 0.3, 0.45, Vector3(2.2, 0.245, -2.3), _mat(Color(0.3, 0.2, 0.15), 0.9))
	_cyl(0.04, 0.03, 1.3, Vector3(2.2, 1.1, -2.3), _mat(Color(0.24, 0.2, 0.14), 0.9))
	# Wall clock (stopped at 11:42)
	_cyl(0.24, 0.24, 0.05, Vector3(-1.0, 2.3, -2.86), _mat(Color(0.7, 0.68, 0.62), 0.7), false, Vector3(PI * 0.5, 0, 0))
	_box(Vector3(0.015, 0.15, 0.012), Vector3(-1.0, 2.36, -2.83), _mat(Color(0.06, 0.06, 0.06), 0.6), false)
	_box(Vector3(0.012, 0.2, 0.012), Vector3(-1.11, 2.26, -2.83), _mat(Color(0.06, 0.06, 0.06), 0.6), false, Vector3(0, 0, -1.0))

	# Ashwin behind the counter
	var ashwin := _make_person(Color(0.3, 0.32, 0.4), false, Color(0.12, 0.1, 0.09))
	ashwin.position = Vector3(-9.25, 0.02, 0.3)
	ashwin.rotation.y = -PI * 0.5
	ashwin.name = "Ashwin"


func _add_armchair(pos: Vector3, yaw: float, color: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var m := _mat(color, 0.95)
	_box(Vector3(0.72, 0.42, 0.7), Vector3(0, 0.23, 0), m, false, Vector3.ZERO, root)
	_box(Vector3(0.72, 0.6, 0.16), Vector3(0, 0.66, 0.33), m, false, Vector3.ZERO, root)
	_box(Vector3(0.14, 0.6, 0.7), Vector3(-0.36, 0.4, 0), m, false, Vector3.ZERO, root)
	_box(Vector3(0.14, 0.6, 0.7), Vector3(0.36, 0.4, 0), m, false, Vector3.ZERO, root)
	_box(Vector3(0.56, 0.12, 0.56), Vector3(0, 0.49, -0.02), _mat(color.lightened(0.12)), false, Vector3.ZERO, root)


func _add_chair(pos: Vector3, yaw: float, collide: bool = false) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var m := _mat(Color(0.24, 0.16, 0.11), 0.8)
	_box(Vector3(0.46, 0.06, 0.46), Vector3(0, 0.46, 0), m, collide, Vector3.ZERO, root)
	_box(Vector3(0.46, 0.56, 0.06), Vector3(0, 0.76, 0.21), m, collide, Vector3.ZERO, root)
	for lx in [-0.19, 0.19]:
		for lz in [-0.19, 0.19]:
			_box(Vector3(0.045, 0.45, 0.045), Vector3(lx, 0.225, lz), m, false, Vector3.ZERO, root)
	return root


func _add_bed(center_x: float, center_z: float, blanket_color: Color) -> void:
	_box(Vector3(1.4, 0.25, 2.15), Vector3(center_x, 0.145, center_z), _mat(Color(0.2, 0.14, 0.1), 0.8), true, Vector3.ZERO, null, "BedBase")
	_box(Vector3(1.33, 0.2, 2.06), Vector3(center_x, 0.37, center_z), _mat(Color(0.5, 0.49, 0.46), 0.95), false)
	_box(Vector3(1.36, 0.06, 1.25), Vector3(center_x, 0.5, center_z + 0.36), _mat(blanket_color, 0.98), false)
	_box(Vector3(0.58, 0.12, 0.34), Vector3(center_x, 0.53, center_z - 0.82), _mat(Color(0.7, 0.68, 0.64), 0.95), false)
	# headboard
	_box(Vector3(1.42, 0.85, 0.08), Vector3(center_x, 0.44, center_z - 1.12), _mat(Color(0.2, 0.14, 0.1), 0.8), false)


# =====================================================================
#  Corridor
# =====================================================================
func _build_corridor() -> void:
	# College team photo on the north wall
	_box(Vector3(1.24, 0.88, 0.05), Vector3(-1.5, 1.75, -5.38), _mat(Color(0.24, 0.16, 0.1), 0.7), false)
	_box(Vector3(1.08, 0.72, 0.02), Vector3(-1.5, 1.75, -5.35), _mat(Color(0.22, 0.25, 0.3), 0.9), false)
	var shirts := [Color(0.36, 0.38, 0.44), Color(0.4, 0.3, 0.3), Color(0.3, 0.36, 0.4), Color(0.52, 0.47, 0.4), Color(0.44, 0.32, 0.36)]
	for i in 5:
		var px := -1.92 + i * 0.21
		_box(Vector3(0.1, 0.28, 0.012), Vector3(px, 1.61, -5.335), _mat(shirts[i], 0.9), false)
		_sph(0.035, Vector3(px, 1.8, -5.33), _mat(Color(0.62, 0.54, 0.46), 0.9))
	_box(Vector3(0.07, 0.11, 0.03), Vector3(-1.14, 1.6, -5.32), _mat(Color(0.85, 0.7, 0.35), 0.3, 0.9))  # trophy

	# Side table with a dried vase
	_box(Vector3(0.95, 0.06, 0.36), Vector3(8.7, 0.79, -5.2), _mat(Color(0.2, 0.14, 0.1), 0.8), true)
	_cyl(0.18, 0.14, 0.06, Vector3(8.7, 0.84, -5.2), _mat(Color(0.2, 0.14, 0.1), 0.8))
	_cyl(0.07, 0.1, 0.34, Vector3(8.7, 1.0, -5.2), _mat(Color(0.3, 0.36, 0.4), 0.6))
	for i in 3:
		_box(Vector3(0.015, 0.42, 0.015), Vector3(8.7 + (i - 1) * 0.05, 1.36, -5.2 + (i - 1) * 0.03), _mat(Color(0.32, 0.28, 0.2), 0.9), false, Vector3(0.1 * (i - 1), 0, 0.2 * (i - 1)))

	# Skirting shadows / dust: a few dark strips along the baseboards
	_box(Vector3(25.6, 0.1, 0.03), Vector3(3, 0.07, -5.38), _mat(Color(0.18, 0.14, 0.11), 0.9), false)
	_box(Vector3(25.6, 0.1, 0.03), Vector3(3, 0.07, -3.12), _mat(Color(0.18, 0.14, 0.11), 0.9), false)


# =====================================================================
#  North rooms
# =====================================================================
func _build_rooms() -> void:
	var wood := _mat(Color(0.24, 0.17, 0.11), 0.75)
	var wood_dark := _mat(Color(0.16, 0.11, 0.08), 0.8)

	# ---------------- Ashwin's room (x -10..-5)
	_add_bed(-9.08, -8.2, Color(0.2, 0.24, 0.33))
	_box(Vector3(2.4, 0.09, 0.8), Vector3(-7.4, 0.8, -11.3), wood, true, Vector3.ZERO, null, "AshwinDesk")
	for lx in [-1.1, 1.1]:
		_box(Vector3(0.08, 0.76, 0.08), Vector3(-7.4 + lx, 0.42, -11.3), wood_dark, false)
	_add_chair(Vector3(-7.4, 0.02, -10.45), 0.0)
	_box(Vector3(0.36, 0.05, 0.46), Vector3(-7.15, 0.87, -11.3), _mat(Color(0.58, 0.5, 0.36), 0.85), false, Vector3(0, 0.12, 0))
	_box(Vector3(0.3, 0.012, 0.4), Vector3(-7.75, 0.855, -11.25), _mat(Color(0.76, 0.74, 0.69), 0.9), false, Vector3(0, -0.2, 0))
	_cyl(0.08, 0.08, 0.03, Vector3(-6.55, 0.86, -11.45), _mat(Color(0.2, 0.18, 0.16), 0.5))
	_cyl(0.016, 0.016, 0.32, Vector3(-6.55, 1.02, -11.45), _mat(Color(0.2, 0.18, 0.16), 0.5))
	_cyl(0.12, 0.06, 0.16, Vector3(-6.55, 1.22, -11.45), _mat(Color(0.55, 0.45, 0.3), 0.8))
	# pinboard above desk
	_box(Vector3(1.6, 0.9, 0.04), Vector3(-7.4, 1.95, -11.88), _mat(Color(0.35, 0.28, 0.2), 0.95), false)
	for i in 5:
		_box(Vector3(0.26, 0.2, 0.012), Vector3(-8.05 + i * 0.3, 1.98 + (i % 2) * 0.22, -11.85), _mat(Color(0.72, 0.69, 0.6), 0.9), false, Vector3(0, 0, (i - 2) * 0.07))

	# ---------------- Praveen's room (x -5..0)
	_add_bed(-4.25, -8.3, Color(0.2, 0.28, 0.22))
	_box(Vector3(2.4, 0.09, 0.8), Vector3(-2.4, 0.8, -11.3), wood, true, Vector3.ZERO, null, "PraveenDesk")
	for lx in [-1.1, 1.1]:
		_box(Vector3(0.08, 0.76, 0.08), Vector3(-2.4 + lx, 0.42, -11.3), wood_dark, false)
	_add_chair(Vector3(-2.4, 0.02, -10.45), 0.0)
	# voice recorder
	_box(Vector3(0.18, 0.055, 0.11), Vector3(-1.85, 0.875, -11.3), _mat(Color(0.09, 0.09, 0.1), 0.5), false)
	_sph(0.016, Vector3(-1.79, 0.91, -11.28), _mat(Color(0.95, 0.2, 0.15), 0.4, 0.0, Color(1, 0.15, 0.1), 2.5))
	# camera
	_box(Vector3(0.19, 0.125, 0.12), Vector3(-3.0, 0.9, -11.3), _mat(Color(0.07, 0.07, 0.08), 0.5, 0.2), false)
	_cyl(0.05, 0.05, 0.09, Vector3(-3.0, 0.9, -11.2), _mat(Color(0.03, 0.03, 0.035), 0.2, 0.5), false, Vector3(PI * 0.5, 0, 0))
	_box(Vector3(0.2, 0.02, 0.42), Vector3(-2.45, 0.855, -11.25), _mat(Color(0.78, 0.76, 0.7), 0.9), false, Vector3(0, 0.08, 0))
	# tripod leaning by the wall
	_cyl(0.022, 0.022, 1.5, Vector3(-4.6, 0.78, -10.7), _mat(Color(0.12, 0.12, 0.13), 0.5, 0.4), false, Vector3(0, 0, 0.16))
	_cyl(0.022, 0.022, 1.5, Vector3(-4.66, 0.78, -10.8), _mat(Color(0.12, 0.12, 0.13), 0.5, 0.4), false, Vector3(0.1, 0, 0.06))

	# ---------------- Kishore's room (x 0..5)
	_add_bed(4.18, -8.3, Color(0.3, 0.24, 0.19))
	_box(Vector3(0.5, 0.58, 0.46), Vector3(0.55, 0.31, -11.3), wood, true, Vector3.ZERO, null, "Nightstand")
	_box(Vector3(0.09, 0.018, 0.17), Vector3(0.55, 0.61, -11.3), _mat(Color(0.06, 0.06, 0.07), 0.4), false, Vector3(0, 0.45, 0))
	_box(Vector3(0.62, 0.92, 0.55), Vector3(0.5, 0.48, -8.9), wood, true, Vector3.ZERO, null, "Dresser")
	_cyl(0.08, 0.06, 0.24, Vector3(0.5, 1.06, -8.9), _mat(Color(0.35, 0.4, 0.44), 0.5))
	# crumpled blanket on the floor
	_box(Vector3(0.7, 0.08, 0.55), Vector3(2.7, 0.06, -10.9), _mat(Color(0.3, 0.25, 0.2), 1.0), false, Vector3(0, 0.4, 0))
	# ---------------- Bathroom (x 5..10)
	_box(Vector3(2.6, 0.6, 1.1), Vector3(7.5, 0.32, -10.9), _mat(Color(0.68, 0.7, 0.72), 0.35), true, Vector3.ZERO, null, "Bathtub")
	_box(Vector3(2.42, 0.03, 0.94), Vector3(7.5, 0.612, -10.9), _mat(Color(0.02, 0.06, 0.08), 0.06, 0.5), false)
	# hairpin + charm glint in the water
	_box(Vector3(0.022, 0.014, 0.15), Vector3(7.25, 0.634, -10.86), _mat(Color(0.85, 0.87, 0.9), 0.2, 0.95), false, Vector3(0, 0.4, 0))
	_sph(0.022, Vector3(7.18, 0.645, -10.81), _mat(Color(0.9, 0.72, 0.34), 0.25, 0.9, Color(1, 0.8, 0.4), 1.0))
	# mirror (west wall) + covering cloth + note beside it
	_box(Vector3(0.05, 0.98, 0.84), Vector3(5.115, 1.65, -8.6), _mat(Color(0.2, 0.15, 0.11), 0.7), false)
	_box(Vector3(0.04, 0.86, 0.72), Vector3(5.135, 1.65, -8.6), _mat(Color(0.32, 0.4, 0.46), 0.05, 0.95), false)
	_box(Vector3(0.06, 1.0, 0.9), Vector3(5.175, 1.64, -8.6), _mat(Color(0.44, 0.44, 0.41), 1.0), false, Vector3(0.05, 0, 0.03))
	_box(Vector3(0.02, 0.27, 0.21), Vector3(5.125, 1.72, -7.95), _mat(Color(0.8, 0.77, 0.66), 0.9), false, Vector3(0, 0, 0.05))
	# sink + toilet
	_box(Vector3(0.56, 0.82, 0.85), Vector3(9.55, 0.43, -6.5), _mat(Color(0.6, 0.64, 0.66), 0.4), true, Vector3.ZERO, null, "Sink")
	_cyl(0.022, 0.022, 0.24, Vector3(9.55, 0.93, -6.82), _mat(Color(0.55, 0.56, 0.58), 0.25, 0.8))
	_box(Vector3(0.4, 0.4, 0.55), Vector3(9.55, 0.22, -9.1), _mat(Color(0.66, 0.69, 0.7), 0.35), true, Vector3.ZERO, null, "ToiletBase")
	_box(Vector3(0.18, 0.46, 0.46), Vector3(9.78, 0.43, -9.1), _mat(Color(0.66, 0.69, 0.7), 0.35), false)

	# ---------------- Staff room (x 10..16)
	_box(Vector3(2.8, 0.09, 0.8), Vector3(13.0, 0.8, -11.3), wood, true, Vector3.ZERO, null, "StaffDesk")
	for lx in [-1.3, 1.3]:
		_box(Vector3(0.08, 0.76, 0.08), Vector3(13.0 + lx, 0.42, -11.3), wood_dark, false)
	_add_chair(Vector3(13.0, 0.02, -10.45), 0.0)
	# old office phone
	_box(Vector3(0.27, 0.06, 0.21), Vector3(12.3, 0.875, -11.3), _mat(Color(0.12, 0.12, 0.13), 0.5), false)
	_box(Vector3(0.25, 0.05, 0.065), Vector3(12.3, 0.93, -11.33), _mat(Color(0.08, 0.08, 0.09), 0.45), false)
	# legal letter
	_box(Vector3(0.33, 0.02, 0.45), Vector3(13.7, 0.856, -11.3), _mat(Color(0.82, 0.8, 0.74), 0.9), false, Vector3(0, -0.12, 0))
	_box(Vector3(0.05, 0.012, 0.06), Vector3(13.7, 0.872, -11.44), _mat(Color(0.6, 0.15, 0.12), 0.7), false)  # red seal
	# Amrutha's cardboard box of belongings + books
	_box(Vector3(0.55, 0.36, 0.42), Vector3(15.25, 0.2, -11.4), _mat(Color(0.44, 0.35, 0.24), 0.95), true, Vector3.ZERO, null, "BelongingsBox")
	_box(Vector3(0.3, 0.05, 0.22), Vector3(15.25, 0.41, -11.4), _mat(Color(0.2, 0.25, 0.38), 0.85), false, Vector3(0, 0.3, 0))
	_box(Vector3(0.28, 0.04, 0.2), Vector3(15.22, 0.455, -11.38), _mat(Color(0.42, 0.2, 0.18), 0.85), false, Vector3(0, -0.2, 0))
	# shelf unit
	_box(Vector3(0.36, 2.0, 1.3), Vector3(10.32, 1.02, -11.2), wood_dark, true, Vector3.ZERO, null, "StaffShelf")
	for i in 4:
		_box(Vector3(0.3, 0.3, 0.34), Vector3(10.34, 0.35 + i * 0.45, -11.55 + (i % 2) * 0.55), _mat(Color(0.3 + i * 0.04, 0.27, 0.22), 0.95), false)
	# old table + two chairs
	_box(Vector3(1.8, 0.07, 0.9), Vector3(13.0, 0.78, -8.6), wood, true, Vector3.ZERO, null, "StaffTable")
	for lx in [-0.8, 0.8]:
		for lz in [-0.36, 0.36]:
			_box(Vector3(0.07, 0.75, 0.07), Vector3(13.0 + lx, 0.4, -8.6 + lz), wood_dark, false)
	_add_chair(Vector3(12.3, 0.02, -7.8), PI, true)
	_add_chair(Vector3(13.7, 0.02, -9.4), 0.0, true)
	# coat rack with Nandu's old coat
	_cyl(0.22, 0.26, 0.05, Vector3(15.3, 0.045, -8.0), wood_dark)
	_cyl(0.035, 0.035, 1.85, Vector3(15.3, 0.97, -8.0), wood_dark)
	_box(Vector3(0.52, 0.14, 0.22), Vector3(15.3, 1.72, -8.0), _mat(Color(0.15, 0.19, 0.27), 0.95), false)
	_box(Vector3(0.46, 0.9, 0.2), Vector3(15.3, 1.26, -8.0), _mat(Color(0.15, 0.19, 0.27), 0.95), false, Vector3(0, 0, 0.05))
	# bare bulb cord
	_cyl(0.008, 0.008, 0.55, Vector3(13.0, 2.75, -8.9), _mat(Color(0.1, 0.1, 0.1), 0.8))
	# framed certificate on wall
	_box(Vector3(0.7, 0.5, 0.03), Vector3(12.6, 1.9, -11.88), _mat(Color(0.15, 0.1, 0.07), 0.7), false)
	_box(Vector3(0.58, 0.38, 0.012), Vector3(12.6, 1.9, -11.86), _mat(Color(0.74, 0.72, 0.64), 0.9), false)


# =====================================================================
#  Dining room (x 3..16, z -3..6) — table, chairs, Kiran's seat
# =====================================================================
func _build_dining() -> void:
	var wood := _mat(Color(0.22, 0.15, 0.1), 0.7)
	var wood_dark := _mat(Color(0.14, 0.1, 0.07), 0.75)

	_box(Vector3(5.0, 0.09, 1.3), Vector3(9.5, 0.815, 1.5), wood, true, Vector3.ZERO, null, "DiningTable")
	_box(Vector3(4.72, 0.02, 0.5), Vector3(9.5, 0.87, 1.5), _mat(Color(0.52, 0.16, 0.14), 0.95), false)
	for lx in [-2.25, 2.25]:
		for lz in [-0.48, 0.48]:
			_box(Vector3(0.1, 0.77, 0.1), Vector3(9.5 + lx, 0.405, 1.5 + lz), wood_dark, false)
	# chairs: three north (facing +z), three south (facing -z)
	for cx in [7.8, 9.5, 11.2]:
		_add_chair(Vector3(cx, 0.02, 0.52), PI, false)
		_add_chair(Vector3(cx, 0.02, 2.48), 0.0, false)
	# two glasses + candle holder
	_cyl(0.035, 0.05, 0.13, Vector3(10.1, 0.925, 1.25), _mat(Color(0.4, 0.45, 0.5), 0.1, 0.5))
	_cyl(0.035, 0.05, 0.13, Vector3(9.0, 0.925, 1.8), _mat(Color(0.4, 0.45, 0.5), 0.1, 0.5))
	_cyl(0.05, 0.035, 0.2, Vector3(9.5, 0.96, 1.5), _mat(Color(0.6, 0.52, 0.32), 0.4, 0.6))
	# sideboard along the east wall
	_box(Vector3(0.65, 0.92, 2.6), Vector3(15.45, 0.48, 1.2), wood, true, Vector3.ZERO, null, "Sideboard")
	_cyl(0.09, 0.12, 0.38, Vector3(15.45, 1.13, 0.5), _mat(Color(0.28, 0.34, 0.4), 0.5))
	_cyl(0.2, 0.14, 0.1, Vector3(15.45, 0.99, 1.9), _mat(Color(0.6, 0.52, 0.32), 0.5, 0.6))
	# Kiran's notebook on the table (hidden clue after her confession)
	_box(Vector3(0.32, 0.04, 0.42), Vector3(7.25, 0.88, 1.55), _mat(Color(0.32, 0.1, 0.1), 0.8), false, Vector3(0, 0.25, 0))
	_box(Vector3(0.29, 0.025, 0.39), Vector3(7.26, 0.885, 1.55), _mat(Color(0.78, 0.76, 0.69), 0.9), false, Vector3(0, 0.25, 0))
	# two framed seascapes on the north wall
	for fx in [5.8, 13.6]:
		_box(Vector3(1.5, 1.0, 0.04), Vector3(fx, 1.85, -2.87), wood_dark, false)
		_box(Vector3(1.34, 0.84, 0.02), Vector3(fx, 1.85, -2.85), _mat(Color(0.16, 0.24, 0.34), 0.85), false)
		_box(Vector3(1.34, 0.3, 0.016), Vector3(fx, 1.56, -2.845), _mat(Color(0.1, 0.16, 0.22), 0.7), false)
	# chandelier body (visual) above the table
	_cyl(0.05, 0.05, 0.5, Vector3(9.5, 2.75, 1.5), _mat(Color(0.1, 0.09, 0.08), 0.6))
	_cyl(0.42, 0.28, 0.22, Vector3(9.5, 2.44, 1.5), _mat(Color(0.55, 0.45, 0.28), 0.4, 0.7))
	for i in 6:
		var ang := i * TAU / 6.0
		_sph(0.06, Vector3(9.5 + cos(ang) * 0.38, 2.52, 1.5 + sin(ang) * 0.38), _mat(Color(1.0, 0.85, 0.6), 0.3, 0.0, Color(1.0, 0.8, 0.5), 2.0))


# =====================================================================
#  Exterior: forecourt, pool deck + rotten cover, shore, sea, sign
# =====================================================================
func _build_exterior() -> void:
	# Front path from the forecourt to the entrance
	_box(Vector3(3.4, 0.02, 11.5), Vector3(-6.25, 0.012, 11.75), _mat(Color(0.28, 0.28, 0.3), 0.9), false, Vector3.ZERO, null, "FrontPath")
	_box(Vector3(3.4, 0.02, 3.6), Vector3(-11.0, 0.012, 18.2), _mat(Color(0.28, 0.28, 0.3), 0.9), false, Vector3(0, 0.55, 0))
	# Pool deck slab (visual)
	_box(Vector3(19, 0.02, 12), Vector3(12.5, 0.014, 12.0), _mat(Color(0.32, 0.3, 0.27), 0.85), false, Vector3.ZERO, null, "PoolDeck")
	# Pool border
	var border := _mat(Color(0.19, 0.18, 0.17), 0.8)
	_box(Vector3(10.35, 0.1, 0.18), Vector3(12.0, 0.05, 9.91), border, false)
	_box(Vector3(10.35, 0.1, 0.18), Vector3(12.0, 0.05, 16.09), border, false)
	_box(Vector3(0.18, 0.1, 6.35), Vector3(6.91, 0.05, 13.0), border, false)
	_box(Vector3(0.18, 0.1, 6.35), Vector3(17.09, 0.05, 13.0), border, false)
	# Rotten cover over the black water
	_box(Vector3(10.0, 0.025, 6.0), Vector3(12.0, 0.056, 13.0), _mat(Color(0.1, 0.15, 0.11), 0.96), false, Vector3.ZERO, null, "PoolCover")
	_box(Vector3(2.0, 0.008, 1.3), Vector3(9.6, 0.072, 11.3), _mat(Color(0.06, 0.09, 0.065), 0.98), false, Vector3(0, 0.3, 0))
	_box(Vector3(2.4, 0.008, 1.5), Vector3(13.8, 0.073, 14.3), _mat(Color(0.06, 0.09, 0.065), 0.98), false, Vector3(0, -0.2, 0))
	_box(Vector3(1.6, 0.008, 1.1), Vector3(15.2, 0.074, 11.6), _mat(Color(0.07, 0.1, 0.07), 0.98), false, Vector3(0, 0.5, 0))
	# Ripples/torn seams on the cover
	for i in 4:
		_box(Vector3(0.05, 0.008, 5.2), Vector3(8.4 + i * 2.4, 0.075, 13.0), _mat(Color(0.16, 0.2, 0.16), 0.9), false, Vector3(0, 0.04 * (i - 1.5), 0))

	# Hazard: stepping onto the cover is fatal (fair: the notice warns you)
	var hazard := Area3D.new()
	hazard.name = "PoolHazard"
	hazard.collision_layer = 4
	hazard.collision_mask = 1
	hazard.monitoring = true
	hazard.monitorable = false
	var hcs := CollisionShape3D.new()
	var hbox := BoxShape3D.new()
	hbox.size = Vector3(9.5, 2.0, 5.5)
	hcs.shape = hbox
	hazard.add_child(hcs)
	hazard.position = Vector3(12.0, 1.05, 13.0)
	add_child(hazard)
	hazard.body_entered.connect(_on_pool_entered)

	# Pool safety notice on a post at the deck corner
	_box(Vector3(0.07, 1.5, 0.07), Vector3(6.0, 0.75, 9.3), _mat(Color(0.2, 0.16, 0.12), 0.85), true)
	_box(Vector3(0.46, 0.52, 0.035), Vector3(6.0, 1.3, 9.36), _mat(Color(0.78, 0.76, 0.64), 0.85), false)
	# Plaque on the post

	# Skimmer pole leaning by a post on the far side of the pool
	_box(Vector3(0.08, 1.9, 0.08), Vector3(18.6, 0.95, 13.0), _mat(Color(0.2, 0.16, 0.12), 0.85), true)
	_cyl(0.028, 0.024, 3.7, Vector3(18.2, 1.02, 13.0), _mat(Color(0.5, 0.46, 0.38), 0.6), false, Vector3(0, 0, -0.22))
	_box(Vector3(0.32, 0.04, 0.42), Vector3(18.62, 1.72, 13.0), _mat(Color(0.3, 0.36, 0.38), 0.7), false)

	# Beach sand + sea
	_box(Vector3(90, 0.03, 15.0), Vector3(0, 0.006, 25.5), _mat(Color(0.34, 0.31, 0.25), 1.0), false, Vector3.ZERO, null, "Sand")
	_box(Vector3(160, 0.04, 54.0), Vector3(0, 0.012, 60.0), _mat(Color(0.014, 0.04, 0.075), 0.08, 0.35), false, Vector3.ZERO, null, "Sea")
	# Invisible stop at the water's edge
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var wcs := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(160, 3.0, 0.4)
	wcs.shape = wbox
	wall.add_child(wcs)
	wall.position = Vector3(0, 1.5, 33.4)
	add_child(wall)
	_invisible_wall(Vector3(0.4, 3.0, 60.0), Vector3(-32.0, 1.5, 15.0))
	_invisible_wall(Vector3(0.4, 3.0, 60.0), Vector3(30.0, 1.5, 15.0))

	# Shore bench
	var bench := Node3D.new()
	bench.name = "ShoreBench"
	bench.position = Vector3(-15.5, 0.02, 21.6)
	add_child(bench)
	var bw := _mat(Color(0.22, 0.19, 0.16), 0.9)
	_box(Vector3(1.7, 0.08, 0.5), Vector3(0, 0.45, 0), bw, true, Vector3.ZERO, bench)
	_box(Vector3(1.7, 0.5, 0.07), Vector3(0, 0.82, 0.26), bw, true, Vector3.ZERO, bench)
	for lx in [-0.72, 0.72]:
		_box(Vector3(0.08, 0.45, 0.46), Vector3(lx, 0.225, 0), bw, false, Vector3.ZERO, bench)

	# Palms
	var palm_spots := [
		[-11.5, 10.5, 5.6], [2.6, 11.6, 5.0], [-12.8, 16.8, 6.2], [4.6, 19.2, 5.4],
		[-6.6, 22.6, 6.0], [10.5, 23.6, 5.8], [24.5, 11.0, 5.2], [-18.0, 20.0, 6.4],
	]
	for p in palm_spots:
		_add_palm(float(p[0]), float(p[1]), float(p[2]))

	# Forecourt lamp posts
	_add_lamp_post(Vector3(-3.6, 0, 10.6), Color(1.0, 0.8, 0.56), 1.9, 13.0)
	_add_lamp_post(Vector3(4.6, 0, 8.4), Color(1.0, 0.8, 0.56), 1.7, 12.0)
	_add_lamp_post(Vector3(18.9, 0, 8.2), Color(0.68, 0.8, 1.0), 1.6, 12.0)
	_add_lamp_post(Vector3(-9.8, 0, 17.4), Color(1.0, 0.8, 0.56), 1.5, 11.0)

	# Roof sign: the resort name (from the story brief)
	_box(Vector3(8.8, 1.2, 0.12), Vector3(3.0, 3.95, 6.42), _mat(Color(0.06, 0.055, 0.05), 0.8), false, Vector3.ZERO, null, "SignBoard")
	_label3d("NILAYA SANDS", Vector3(3.0, 3.95, 6.5), 0.0, 128, Color(0.92, 0.8, 0.55), 0.0082)
	_label3d("EST. 1981", Vector3(3.0, 3.42, 6.5), 0.0, 44, Color(0.7, 0.62, 0.48), 0.007)
	# A small red neon vacancy-ish dot, unlit: decorative lamp over the door
	_sph(0.11, Vector3(-6.25, 2.86, 6.22), _mat(Color(1.0, 0.82, 0.55), 0.3, 0.0, Color(1.0, 0.78, 0.48), 2.0))


func _invisible_wall(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	add_child(body)


func _add_palm(x: float, z: float, height: float) -> void:
	var trunk_mat := _mat(Color(0.2, 0.16, 0.12), 0.95)
	var leaf_mat := _mat(Color(0.08, 0.14, 0.1), 0.9)
	var root := Node3D.new()
	root.position = Vector3(x, 0.02, z)
	root.rotation.z = 0.035 * sin(x * 1.7 + z)
	add_child(root)
	_cyl(0.2, 0.11, height, Vector3(0, height * 0.5, 0), trunk_mat, true, Vector3.ZERO, root)
	for k in 7:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, height, 0)
		pivot.rotation.y = k * TAU / 7.0 + 0.25 * sin(x + k)
		root.add_child(pivot)
		var droop := -0.42 - 0.18 * (k % 3)
		_box(Vector3(2.5, 0.035, 0.46), Vector3(cos(droop) * 1.16, sin(droop) * 1.16, 0), leaf_mat, false, Vector3(0, 0, droop), pivot)


func _add_lamp_post(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var pole_mat := _mat(Color(0.12, 0.12, 0.13), 0.6, 0.5)
	_cyl(0.055, 0.04, 2.85, pos + Vector3(0, 1.425, 0), pole_mat, true)
	_cyl(0.2, 0.12, 0.08, pos + Vector3(0, 2.86, 0), pole_mat)
	_sph(0.15, pos + Vector3(0, 2.98, 0), _mat(color, 0.3, 0.0, color, 2.4), Vector3(1, 1.15, 1))
	_flat_light(pos + Vector3(0, 2.86, 0), color, energy, light_range, 0.07, 0.7, false)


# =====================================================================
#  Interior lights
# =====================================================================
func _build_lights() -> void:
	var warm := Color(1.0, 0.84, 0.62)
	_flat_light(Vector3(-3.5, 2.55, 1.6), warm, 1.9, 13.0, 0.14, 0.8)            # lobby chandelier
	_flat_light(Vector3(-6.5, 2.3, 4.2), Color(1.0, 0.82, 0.6), 0.7, 7.0, 0.1, 1.1)
	_flat_light(Vector3(-6.0, 2.45, -4.25), warm, 0.78, 7.5, 0.14, 1.0)         # corridor sconces
	_flat_light(Vector3(2.5, 2.45, -4.25), warm, 0.72, 7.5, 0.2, 1.3)
	_flat_light(Vector3(10.5, 2.45, -4.25), warm, 0.66, 7.5, 0.18, 1.2)
	_flat_light(Vector3(-7.5, 2.4, -8.8), warm, 1.25, 9.0, 0.12, 0.9)           # Ashwin
	_flat_light(Vector3(-2.5, 2.4, -8.8), warm, 1.15, 9.0, 0.12, 1.0)           # Praveen
	_flat_light(Vector3(2.5, 2.4, -8.8), warm, 1.05, 9.0, 0.16, 1.15)           # Kishore
	_flat_light(Vector3(7.5, 2.4, -8.8), Color(0.62, 0.78, 0.92), 1.15, 8.5, 0.3, 1.7)  # bathroom
	_flat_light(Vector3(13.0, 2.45, -8.9), Color(1.0, 0.8, 0.58), 0.95, 9.5, 0.26, 1.3) # staff
	_flat_light(Vector3(7.5, 2.42, 1.5), warm, 1.45, 9.5, 0.1, 0.85)            # dining chandeliers
	_flat_light(Vector3(11.5, 2.42, 1.5), warm, 1.45, 9.5, 0.1, 0.95)
	# Small glowing props: corridor sconce shades, desk lamps
	for p in [Vector3(-6.0, 2.5, -5.28), Vector3(2.5, 2.5, -5.28), Vector3(10.5, 2.5, -5.28)]:
		_sph(0.09, p, _mat(Color(1.0, 0.8, 0.55), 0.4, 0.0, Color(1.0, 0.78, 0.5), 2.0))


# =====================================================================
#  People, Kiran, ghosts
# =====================================================================
func _make_person(color: Color, sitting: bool, hair_color: Color) -> Node3D:
	var root := Node3D.new()
	var skin := _mat(Color(0.6, 0.5, 0.42), 0.85)
	var cloth := _mat(color, 0.92)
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


func _make_ghost(alpha: float) -> Array:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.74, 0.84, 0.95, alpha)
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.62, 0.8)
	mat.emission_energy_multiplier = 0.5
	var root := Node3D.new()
	# pale dress body
	_sph(1.0, Vector3(0, 0.82, 0), mat, Vector3(0.24, 0.8, 0.2), root)
	# head
	_sph(0.11, Vector3(0, 1.66, 0), mat, Vector3.ONE, root)
	# long black-seeming hair as a larger pale-blue silhouette around the head and down the back
	_sph(0.145, Vector3(0, 1.68, 0.03), mat, Vector3(1.05, 1.15, 1.0), root)
	_sph(0.1, Vector3(0, 1.42, 0.09), mat, Vector3(1.45, 2.6, 0.72), root)
	# the silver hairpin catches the light (always its own material)
	var pin := _sph(0.022, Vector3(0.13, 1.74, -0.01), _mat(Color(1.0, 0.88, 0.55), 0.2, 0.5, Color(1.0, 0.85, 0.5), 3.0), Vector3.ONE, root)
	pin.name = "PinGlint"
	return [root, mat]


func _build_people() -> void:
	var praveen := _make_person(Color(0.26, 0.34, 0.32), false, Color(0.14, 0.11, 0.09))
	praveen.name = "Praveen"
	praveen.position = Vector3(-2.6, 0.02, -9.8)
	praveen.rotation.y = PI
	add_child(praveen)

	var kishore := _make_person(Color(0.36, 0.3, 0.24), false, Color(0.09, 0.08, 0.08))
	kishore.name = "Kishore"
	kishore.position = Vector3(3.3, 0.02, -8.2)
	kishore.rotation.y = 2.356
	add_child(kishore)

	_kiran_root = Node3D.new()
	_kiran_root.name = "Kiran"
	_kiran_root.position = Vector3(7.8, 0.02, 2.5)
	add_child(_kiran_root)
	var kiran_body := _make_person(Color(0.42, 0.2, 0.22), true, Color(0.09, 0.07, 0.06))
	_kiran_root.add_child(kiran_body)
	# red thread bracelet
	_sph(0.06, Vector3(0.27, 0.62, -0.28), _mat(Color(0.75, 0.12, 0.1), 0.7), Vector3(0.5, 0.5, 1.4), kiran_body)

	var finale := _make_ghost(0.82)
	_finale_ghost = finale[0]
	_finale_mat = finale[1]
	_finale_ghost.name = "AmruthaApparition"
	_finale_ghost.position = Vector3(12.15, 0.02, 2.05)
	_finale_ghost.rotation.y = PI * 0.5
	_finale_ghost.visible = false
	add_child(_finale_ghost)

	var peek_fig := _make_ghost(0.0)
	_peek_ghost = peek_fig[0]
	_peek_mat = peek_fig[1]
	_peek_ghost.name = "PeekApparition"
	_peek_ghost.visible = false
	add_child(_peek_ghost)


# =====================================================================
#  The Red File — Amrutha's folder on the staff table and five hidden cards
# =====================================================================
func _build_red_file() -> void:
	var red := _mat(Color(0.66, 0.09, 0.08), 0.62, 0.0, Color(0.62, 0.07, 0.05), 0.32)
	var red_dark := _mat(Color(0.4, 0.06, 0.05), 0.75)
	var cream := _mat(Color(0.9, 0.86, 0.76), 0.9, 0.0, Color(0.9, 0.84, 0.72), 0.12)

	# The folder on the old staff table (the staff room opens in chapter 4).
	var folder := Node3D.new()
	folder.name = "RedFileFolder"
	folder.position = Vector3(12.75, 0.818, -8.55)
	folder.rotation.y = 0.16
	add_child(folder)
	_box(Vector3(0.4, 0.03, 0.3), Vector3(0, 0.015, 0), red, false, Vector3.ZERO, folder)
	_box(Vector3(0.34, 0.01, 0.24), Vector3(0.01, 0.034, 0), cream, false, Vector3(0, 0.04, 0), folder)
	for i in 5:
		_box(Vector3(0.05, 0.012, 0.015), Vector3(-0.11 + i * 0.055, 0.012, 0.152), red_dark, false, Vector3.ZERO, folder)

	# Card 1: Ashwin's desk.  Card 2: beside Praveen's recorder.  Card 3: Kishore's dresser.
	# Card 4: beside the old office phone in the staff room.  Card 5: under the brass lamp on reception.
	_red_card("red_card_keep", Vector3(-7.95, 0.85, -11.24), 0.35, red, cream)
	_red_card("red_card_report", Vector3(-1.32, 0.848, -11.22), 0.4, red, cream)
	_red_card("red_card_trust", Vector3(0.68, 0.945, -8.8), -0.5, red, cream)
	_red_card("red_card_never_pay", Vector3(11.86, 0.848, -11.24), -0.25, red, cream)
	_red_card("red_card_stop_spread", Vector3(-8.02, 1.113, -0.92), 0.5, red, cream)


func _red_card(card_id: String, pos: Vector3, yaw: float, red: Material, cream: Material) -> void:
	var root := Node3D.new()
	root.name = "RedCard_" + card_id
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	_box(Vector3(0.1, 0.008, 0.145), Vector3(0, 0.004, 0), red, false, Vector3.ZERO, root)
	_box(Vector3(0.07, 0.006, 0.012), Vector3(0, 0.011, -0.042), cream, false, Vector3.ZERO, root)
	for i in 3:
		_box(Vector3(0.062 - i * 0.009, 0.006, 0.008), Vector3(0, 0.011, -0.004 + i * 0.026), cream, false, Vector3.ZERO, root)
	_red_card_visuals[card_id] = root


# =====================================================================
#  Interactables
# =====================================================================
func _add_inter(id: String, label: String, pos: Vector3, radius: float = 0.45, once: bool = false, marker: bool = true, condition: Callable = Callable(), prompt_provider: Callable = Callable(), marker_condition: Callable = Callable()) -> Interactable:
	var it := Interactable.new().setup(id, label, radius, once, marker)
	it.position = pos
	if condition.is_valid():
		it.condition = condition
	if prompt_provider.is_valid():
		it.prompt_provider = prompt_provider
	if marker_condition.is_valid():
		it.marker_condition = marker_condition
	add_child(it)
	it.used.connect(_on_inter_used)
	_inter[id] = it
	return it


func _build_interactables() -> void:
	# ---- Lobby
	_add_inter("talk_ashwin", "Talk to Ashwin", Vector3(-9.15, 1.35, 0.3), 0.7)
	_add_inter("inspect_register", "Read the guest register", Vector3(-8.0, 1.22, 1.15), 0.42, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("guest_register"))
	_add_inter("lamp_spot", "Look at the old brass lamp", Vector3(-8.1, 1.5, -0.5), 0.38, false, true, Callable(), Callable(self, "_lamp_prompt"), Callable(self, "_lamp_active"))
	_add_inter("inspect_red_card_stop_spread", "Read the red card under the lamp", Vector3(-8.05, 1.19, -0.95), 0.28, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("red_card_stop_spread"))
	# ---- Corridor + north rooms
	_add_inter("photo_spot", "Look at the college photograph", Vector3(-1.5, 1.72, -5.2), 0.5, false, true, Callable(), Callable(self, "_photo_prompt"), Callable(self, "_photo_active"))
	_add_inter("inspect_ashwin_notes", "Read Ashwin's notes", Vector3(-7.15, 0.95, -11.15), 0.42, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("ashwin_notes"))
	_add_inter("inspect_red_card_keep", "Read the red card on the desk", Vector3(-7.95, 0.95, -11.15), 0.32, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("red_card_keep"))
	_add_inter("talk_praveen", "Talk to Praveen", Vector3(-2.6, 1.3, -9.6), 0.7)
	_add_inter("inspect_evp", "Play the voice recorder", Vector3(-1.85, 0.95, -11.15), 0.38, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("evp_recording"))
	_add_inter("inspect_red_card_report", "Read the red card beside the recorder", Vector3(-1.15, 0.95, -11.15), 0.3, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("red_card_report"))
	_add_inter("inspect_camera", "Check Praveen's camera", Vector3(-3.0, 0.97, -11.15), 0.42, false, true, Callable(), Callable(self, "_camera_prompt"), Callable(self, "_camera_marker"))
	_add_inter("talk_kishore", "Talk to Kishore", Vector3(3.3, 1.3, -7.95), 0.7)
	_add_inter("inspect_red_card_trust", "Read the red card on the dresser", Vector3(0.7, 1.06, -8.72), 0.32, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("red_card_trust"))
	_add_inter("inspect_hairpin", "Inspect the bathtub", Vector3(7.4, 0.86, -10.5), 0.58, false, true, Callable(), Callable(self, "_hairpin_prompt"), Callable(self, "_marker_not_flag").bind("found_hairpin"))
	_add_inter("inspect_bathroom_note", "Read the note taped to the wall", Vector3(5.32, 1.7, -7.95), 0.34, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("bathroom_note"))
	_add_inter("pull_cloth", "Pull the cloth from the mirror", Vector3(5.4, 1.65, -8.6), 0.42)
	_add_inter("inspect_voice_note", "Play the office phone's messages", Vector3(12.3, 0.98, -11.15), 0.4, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("kiran_voice_note"))
	_add_inter("inspect_red_card_never_pay", "Read the red card beside the phone", Vector3(11.85, 0.95, -11.15), 0.3, false, true, Callable(self, "_in_staff_chapter"), Callable(), Callable(self, "_marker_not_clue").bind("red_card_never_pay"))
	_add_inter("inspect_legal_notice", "Read the letter on the letterhead", Vector3(13.7, 0.94, -11.15), 0.4, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("kiran_legal_notice"))
	_add_inter("inspect_nandu_letter", "Search the old coat", Vector3(15.3, 1.35, -7.74), 0.5, false, true, Callable(self, "_in_staff_chapter"), Callable(), Callable(self, "_marker_not_clue").bind("nandu_unsent_letter"))
	_add_inter("inspect_red_file", "Read the red folder", Vector3(12.75, 0.95, -8.5), 0.36, false, true, Callable(self, "_in_staff_chapter"), Callable(), Callable(self, "_marker_not_clue").bind("red_file"))
	# ---- Dining room (Kiran)
	_add_inter("talk_kiran", "Talk to Kiran", Vector3(7.8, 1.15, 2.15), 0.55, false, true, Callable(self, "_kiran_available"), Callable(self, "_kiran_prompt"), Callable(self, "_kiran_marker"))
	_add_inter("inspect_kiran_note", "Read Kiran's notebook", Vector3(7.25, 0.95, 1.5), 0.36, true, true, Callable(self, "_kiran_note_available"))
	# ---- Outside
	_add_inter("inspect_pool_notice", "Read the pool safety notice", Vector3(6.0, 1.3, 9.52), 0.42, false, true, Callable(), Callable(), Callable(self, "_marker_not_clue").bind("pool_notice"))
	_add_inter("skimmer_pole", "Take the skimmer pole", Vector3(18.2, 1.15, 12.9), 0.58, false, true, Callable(self, "_pole_available"))
	_add_inter("shore_bench", "Sit on the shore bench", Vector3(-15.5, 0.95, 21.25), 0.6, false, true, Callable(), Callable(self, "_bench_prompt"), Callable(self, "_bench_active"))


func _marker_not_clue(clue_id: String) -> bool:
	return not GameState.has_clue(clue_id)


func _marker_not_flag(flag: String) -> bool:
	return not GameState.has_flag(flag)


func _lamp_active() -> bool:
	return GameState.chapter == 3 and not GameState.has_flag("memory_childhood")


func _lamp_prompt(_i) -> String:
	if _lamp_active():
		return "[E]  Touch the old brass lamp"
	return "[E]  Look at the old brass lamp"


func _photo_active() -> bool:
	return GameState.chapter == 3 and GameState.has_flag("memory_childhood") and not GameState.has_flag("memory_college")


func _photo_prompt(_i) -> String:
	if _photo_active():
		return "[E]  Touch the photograph"
	return "[E]  Look at the college photograph"


func _camera_memory_ready() -> bool:
	return GameState.chapter == 3 and GameState.has_flag("memory_college") and not GameState.has_flag("memory_betrayal")


func _camera_marker() -> bool:
	return not GameState.has_flag("found_camera") or _camera_memory_ready()


func _camera_prompt(_i) -> String:
	if _camera_memory_ready():
		return "[E]  Look at the photograph again"
	if GameState.has_flag("found_camera"):
		return "[E]  Look at the photograph"
	return "[E]  Check Praveen's camera"


func _hairpin_prompt(_i) -> String:
	if GameState.has_flag("found_hairpin"):
		return "[E]  Look at the bathtub"
	return "[E]  Inspect the bathtub"


func _in_staff_chapter() -> bool:
	return GameState.chapter >= 4


func _kiran_available() -> bool:
	return GameState.chapter == 5


func _kiran_marker() -> bool:
	return GameState.chapter == 5 and not GameState.has_flag("ready_for_finale")


func _kiran_prompt(_i) -> String:
	if GameState.has_flag("kiran_confessed"):
		return "[E]  Talk to Kiran"
	return "[E]  Question Kiran"


func _kiran_note_available() -> bool:
	return GameState.has_flag("kiran_confessed") and not GameState.has_flag("found_kiran_note")


func _pole_available() -> bool:
	return not GameState.has_flag("found_kishore_phone")


func _bench_active() -> bool:
	return (GameState.chapter == 4 or GameState.chapter == 5) and not GameState.has_flag("memory_last_letter")


func _bench_prompt(_i) -> String:
	return "[E]  Sit on the shore bench"


func _on_inter_used(inter: Interactable) -> void:
	match inter.id:
		"talk_ashwin":
			Game.talk_ashwin()
		"inspect_register":
			Game.inspect_event("inspect_register", "inspect_register")
		"lamp_spot":
			if _lamp_active():
				Game.start_memory("memory_childhood")
			else:
				Game.play_dialogue_id("inspect_lamp_locked")
		"photo_spot":
			_use_photo()
		"inspect_ashwin_notes":
			Game.inspect_event("inspect_ashwin_notes", "inspect_ashwin_notes")
		"talk_praveen":
			Game.talk_praveen()
		"inspect_evp":
			Game.inspect_event("inspect_evp", "inspect_evp")
		"inspect_camera":
			_use_camera()
		"talk_kishore":
			Game.talk_kishore()
		"inspect_hairpin":
			Game.inspect_event("inspect_hairpin", "inspect_hairpin", "inspect_hairpin_again")
		"inspect_bathroom_note":
			Game.inspect_event("inspect_bathroom_note", "inspect_bathroom_note", "inspect_bathroom_note_again")
		"pull_cloth":
			Game.trigger_death("death_mirror")
		"inspect_voice_note":
			Game.inspect_event("inspect_voice_note", "inspect_voice_note")
		"inspect_legal_notice":
			Game.inspect_event("inspect_legal_notice", "inspect_legal_notice")
		"inspect_nandu_letter":
			Game.inspect_event("inspect_nandu_letter", "inspect_nandu_letter")
		"inspect_red_file":
			Game.inspect_event("inspect_red_file", "red_file", "red_file_again")
		"inspect_red_card_keep":
			Game.inspect_event("inspect_red_card_keep", "red_card_keep", "red_card_keep_again")
		"inspect_red_card_report":
			Game.inspect_event("inspect_red_card_report", "red_card_report", "red_card_report_again")
		"inspect_red_card_trust":
			Game.inspect_event("inspect_red_card_trust", "red_card_trust", "red_card_trust_again")
		"inspect_red_card_never_pay":
			Game.inspect_event("inspect_red_card_never_pay", "red_card_never_pay", "red_card_never_pay_again")
		"inspect_red_card_stop_spread":
			Game.inspect_event("inspect_red_card_stop_spread", "red_card_stop_spread", "red_card_stop_spread_again")
		"talk_kiran":
			Game.talk_kiran()
		"inspect_kiran_note":
			Game.inspect_event("inspect_kiran_note", "inspect_kiran_note")
		"inspect_pool_notice":
			Game.inspect_event("inspect_pool_notice", "inspect_pool_notice")
		"skimmer_pole":
			Game.skimmer_pole()
		"shore_bench":
			_use_bench()


func _use_photo() -> void:
	if _photo_active():
		Game.start_memory("memory_college")
	else:
		await Game.play_dialogue_id("inspect_photo_locked")


func _use_camera() -> void:
	if _camera_memory_ready():
		Game.start_memory("memory_betrayal")
	elif GameState.has_flag("found_camera"):
		await Game.play_dialogue_id("inspect_camera_cold")
	else:
		await Game.play_dialogue_id("inspect_camera_first")
		Game.apply_story_event("inspect_camera")
		Game.check_progress()


func _use_bench() -> void:
	if _bench_active():
		Game.start_memory("memory_last_letter")
	else:
		await Game.play_lines([["", "The sea is very quiet tonight. Whatever this bench is for, you are not ready yet."]])


func _on_pool_entered(body: Node) -> void:
	if body is Player:
		Game.trigger_death("death_pool")


# =====================================================================
#  World API used by Game
# =====================================================================
func spawn_player(pos: Vector3, yaw: float) -> Player:
	if player == null or not is_instance_valid(player):
		player = Player.new()
		player.name = "Player"
		add_child(player)
	player.teleport(pos, yaw)
	return player


func refresh_state() -> void:
	var ch := GameState.chapter
	if _kiran_root:
		_kiran_root.visible = ch >= 5
	if _lamp_light:
		var la := _lamp_active()
		_lamp_light.light_energy = 1.9 if la else 0.12
		if _lamp_shade_mat:
			_lamp_shade_mat.emission_energy_multiplier = 2.4 if la else 0.15
	if _finale_ghost:
		_finale_ghost.visible = _confront
	for cid in _red_card_visuals.keys():
		_red_card_visuals[cid].visible = not GameState.has_clue(str(cid))
	set_blackout(_confront)


func set_blackout(on: bool) -> void:
	_blackout = on
	for l in _interior_lights:
		l.set_dim(0.06 if on else 1.0)
	for l in _exterior_lights:
		l.set_dim(0.3 if on else 1.0)
	if _moon:
		_moon.light_energy = 0.1 if on else 0.32
	if _env:
		_env.ambient_light_energy = 0.16 if on else 0.6
		_env.fog_density = 0.03 if on else 0.011
		_env.fog_light_color = Color(0.03, 0.02, 0.04) if on else Color(0.055, 0.085, 0.16)


func set_confrontation(on: bool) -> void:
	_confront = on
	if _finale_ghost:
		_finale_ghost.visible = on
	set_blackout(on)


func peek(kind: String = "corridor") -> void:
	if _peek_ghost == null or _peek_mat == null:
		return
	if kind == "corridor":
		_peek_ghost.position = Vector3(14.9, 0.02, -4.25)
		_peek_ghost.rotation.y = 0.0
	elif kind == "lobby":
		_peek_ghost.position = Vector3(1.8, 0.02, -2.2)
		_peek_ghost.rotation.y = PI * 0.5
	elif kind == "dining":
		_peek_ghost.position = Vector3(14.2, 0.02, 4.6)
		_peek_ghost.rotation.y = 0.5
	else:
		_peek_ghost.position = Vector3(14.9, 0.02, -4.25)
		_peek_ghost.rotation.y = 0.0
	_peek_ghost.visible = true
	_peek_mat.albedo_color.a = 0.0
	var mat := _peek_mat
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.62, 0.25)
	tw.tween_interval(1.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(func() -> void: _peek_ghost.visible = false)
	AudioDirector.sfx("apparition", -7.0)
