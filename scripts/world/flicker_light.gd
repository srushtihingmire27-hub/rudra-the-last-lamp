class_name FlickerLight
extends OmniLight3D
## Warm bulb that breathes and occasionally dips, like tired wiring.

var base_energy: float = 1.5
var flicker_amount: float = 0.16
var flicker_speed: float = 1.0
var flickering: bool = true
var boost: float = 0.0   # temporary surge (e.g. chapter reveal)

var _t: float = 0.0
var _seed: float = 0.0
var _dim_target: float = 1.0
var _dim_current: float = 1.0


func _ready() -> void:
	_seed = randf() * 20.0
	light_energy = base_energy


func set_dim(target: float, instant: bool = false) -> void:
	_dim_target = clampf(target, 0.0, 2.0)
	if instant:
		_dim_current = _dim_target


func _process(delta: float) -> void:
	_dim_current = move_toward(_dim_current, _dim_target, delta * 2.5)
	if not flickering:
		light_energy = (base_energy + boost) * _dim_current
		return
	_t += delta * flicker_speed
	var s := sin(_t * 11.3 + _seed) * 0.55 + sin(_t * 5.7 + _seed * 1.7) * 0.35 + sin(_t * 23.1) * 0.1
	var dip := 1.0
	if sin(_t * 0.9 + _seed) > 0.985:
		dip = 0.45
	light_energy = maxf(0.0, (base_energy + boost) * (1.0 + s * flicker_amount) * dip) * _dim_current
