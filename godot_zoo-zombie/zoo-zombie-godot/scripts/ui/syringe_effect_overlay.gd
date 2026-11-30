class_name SyringeEffectOverlay
extends ColorRect
## Short radial blur pulse shown whenever the player injects a syringe.

@export var effects: PlayerSyringeEffects

var _remaining := 0.0
var _duration := 0.8
var _target_strength := 0.09
var _tint := Color.WHITE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if effects != null:
		_connect_effects()


func bind_effects(source: PlayerSyringeEffects) -> void:
	effects = source
	if is_node_ready():
		_connect_effects()


func _connect_effects() -> void:
	var callback := Callable(self, "_play")
	if not effects.radial_blur_requested.is_connected(callback):
		effects.radial_blur_requested.connect(callback)


func _process(delta: float) -> void:
	if _remaining <= 0.0 or material == null:
		visible = false
		return
	_remaining = maxf(_remaining - delta, 0.0)
	var progress := 1.0 - _remaining / maxf(_duration, 0.01)
	var pulse := sin(progress * PI)
	var shader_material := material as ShaderMaterial
	shader_material.set_shader_parameter("tint", _tint)
	shader_material.set_shader_parameter("blur_strength", _target_strength * pulse)
	shader_material.set_shader_parameter("intensity", pulse)
	visible = _remaining > 0.0


func _play(color: Color, duration: float, strength: float) -> void:
	_tint = color
	_duration = maxf(duration, 0.05)
	_remaining = _duration
	_target_strength = maxf(strength, 0.0)
	visible = true
