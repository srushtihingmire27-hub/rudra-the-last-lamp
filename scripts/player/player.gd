class_name Player
extends CharacterBody3D
## First-person controller for RUDRA: walk, sprint, crouch, mouse-look,
## flashlight, head bob, footsteps and raycast interaction with Interactables.

const WALK_SPEED := 3.3
const SPRINT_SPEED := 5.3
const CROUCH_SPEED := 1.7
const ACCEL := 11.0
const MOUSE_SENS := 0.0022
const HEAD_STAND := 1.6
const HEAD_CROUCH := 1.05

var flashlight_on: bool = true
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head: Node3D
var _camera: Camera3D
var _ray: RayCast3D
var _flashlight: SpotLight3D
var _focus: Interactable = null
var _last_prompt: String = ""
var _bob_time: float = 0.0
var _step_timer: float = 0.0
var _head_target: float = HEAD_STAND
var _crouch_amount: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, HEAD_STAND, 0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 74.0
	_camera.near = 0.04
	_camera.far = 140.0
	_camera.current = true
	_head.add_child(_camera)

	_flashlight = SpotLight3D.new()
	_flashlight.name = "Flashlight"
	_flashlight.position = Vector3(0.22, -0.2, -0.05)
	_flashlight.rotation_degrees = Vector3(-1.5, 1.5, 0)
	_flashlight.spot_range = 17.0
	_flashlight.spot_angle = 27.0
	_flashlight.spot_angle_attenuation = 0.9
	_flashlight.light_energy = 3.0
	_flashlight.light_color = Color(1.0, 0.94, 0.82)
	_flashlight.light_specular = 0.4
	_flashlight.shadow_enabled = true
	_flashlight.visible = flashlight_on
	_camera.add_child(_flashlight)

	_ray = RayCast3D.new()
	_ray.name = "InteractRay"
	_ray.target_position = Vector3(0, 0, -2.7)
	_ray.collision_mask = 2
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = false
	_ray.enabled = true
	_camera.add_child(_ray)

	rotation.y = _yaw


func teleport(pos: Vector3, yaw: float) -> void:
	global_position = pos
	_yaw = yaw
	_pitch = 0.0
	rotation.y = _yaw
	if _head:
		_head.rotation.x = 0.0
	velocity = Vector3.ZERO
	if _ray:
		_ray.force_raycast_update()


func get_camera() -> Camera3D:
	return _camera


func set_flashlight(on: bool) -> void:
	flashlight_on = on
	if _flashlight:
		_flashlight.visible = on


func _input(event: InputEvent) -> void:
	if Game.is_modal() or Game.input_locked():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * MOUSE_SENS
		_pitch = clampf(_pitch - event.relative.y * MOUSE_SENS, -1.32, 1.32)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			set_flashlight(not flashlight_on)
			AudioDirector.sfx("switch", -8.0)
		elif event.keycode == KEY_E:
			if _focus != null and is_instance_valid(_focus) and _focus.available():
				_focus.trigger()


func _physics_process(delta: float) -> void:
	rotation.y = _yaw
	_head.rotation.x = _pitch
	if _camera:
		_camera.rotation.z = sin(_bob_time * 0.5) * 0.004

	var active := not Game.is_modal()
	var input_dir := Vector2.ZERO
	if active:
		if Input.is_key_pressed(KEY_W):
			input_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S):
			input_dir.y += 1.0
		if Input.is_key_pressed(KEY_A):
			input_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			input_dir.x += 1.0

	var crouching := active and Input.is_key_pressed(KEY_CTRL)
	var sprinting := active and Input.is_key_pressed(KEY_SHIFT) and input_dir.y < 0.0 and not crouching
	_head_target = HEAD_CROUCH if crouching else HEAD_STAND
	_crouch_amount = move_toward(_crouch_amount, 1.0 if crouching else 0.0, delta * 6.0)
	_head.position.y = lerpf(HEAD_STAND, HEAD_CROUCH, _crouch_amount)

	var speed := WALK_SPEED
	if crouching:
		speed = CROUCH_SPEED
	elif sprinting:
		speed = SPRINT_SPEED

	var dir := Vector3.ZERO
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		dir = (Basis(Vector3.UP, _yaw) * Vector3(input_dir.x, 0.0, input_dir.y))
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta * (1.0 + speed))
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta * (1.0 + speed))
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()

	var planar := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and planar > 0.45:
		_bob_time += delta * planar * 2.6
		_camera.position.y = sin(_bob_time) * 0.03 * clampf(planar / WALK_SPEED, 0.4, 1.4)
		_step_timer -= delta * clampf(planar / WALK_SPEED, 0.5, 1.6)
		if _step_timer <= 0.0:
			_step_timer = 0.52
			AudioDirector.footstep()
	else:
		_bob_time = 0.0
		_camera.position.y = move_toward(_camera.position.y, 0.0, delta * 0.2)
		_step_timer = minf(_step_timer, 0.12)

	_update_focus()


func _update_focus() -> void:
	if Game.is_modal() or Game.input_locked():
		_focus = null
		_emit_prompt("")
		return
	_ray.force_raycast_update()
	var found: Interactable = null
	if _ray.is_colliding():
		var col = _ray.get_collider()
		if col is Interactable and col.available():
			found = col
	_focus = found
	if _focus != null:
		_emit_prompt(_focus.get_prompt())
	else:
		_emit_prompt("")


func _emit_prompt(text: String) -> void:
	if text != _last_prompt:
		_last_prompt = text
		EventBus.prompt_changed.emit(text)
