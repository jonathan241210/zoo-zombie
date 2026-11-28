class_name Crosshair
extends Control
## Centre-screen aiming reticle (spec 001 RF-10C): four arms and a dot, outlined so it
## reads on any background. Turns red while it is over a zombie within range (before
## firing), hides while carrying food (weapons are blocked) and follows the
## "crosshair" gameplay setting.

@export var config: CrosshairConfig
## Excluded from the aim ray.
@export var player: PlayerController

var _on_enemy := false
var _carrying := false
var _check_elapsed := 0.0


func _ready() -> void:
	assert(config != null)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	EventBus.player_carry_changed.connect(func(is_carrying: bool) -> void:
		_carrying = is_carrying
		_refresh_visibility())
	SettingsManager.setting_changed.connect(func(section: String, key: String, _value: Variant) -> void:
		if section == "gameplay" and key == "crosshair":
			_refresh_visibility())
	_refresh_visibility()


func _physics_process(delta: float) -> void:
	if not visible:
		_set_on_enemy(false)
		return
	_check_elapsed += delta
	if _check_elapsed < 1.0 / maxf(config.aim_checks_per_second, 1.0):
		return
	_check_elapsed = 0.0
	_set_on_enemy(_aiming_at_enemy())


func is_on_enemy() -> bool:
	return _on_enemy


## Ray from the centre of the active camera; true when the first thing hit is a zombie.
func _aiming_at_enemy() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * config.aim_range)
	query.collide_with_areas = true
	if player != null:
		query.exclude = [player.get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var node := hit.get("collider") as Node
	while node != null:
		if node.is_in_group(&"zombies"):
			return not (node is Zombie and (node as Zombie).health.is_dead)
		node = node.get_parent()
	return false


func _set_on_enemy(value: bool) -> void:
	if value == _on_enemy:
		return
	_on_enemy = value
	queue_redraw()


func _refresh_visibility() -> void:
	visible = bool(SettingsManager.get_value("gameplay", "crosshair")) and not _carrying


func _draw() -> void:
	var center := (size * 0.5).round()
	var scale_factor := maxf(get_viewport_rect().size.y / 1080.0, 0.5)
	var gap := config.gap * scale_factor
	var arm := config.arm_length * scale_factor
	var width := maxf(config.thickness * scale_factor, 1.0)
	var color := config.enemy_color if _on_enemy else config.color
	var arms: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	# Outline first, then the coloured strokes on top.
	for direction in arms:
		draw_line(center + direction * (gap - 1.0), center + direction * (gap + arm + 1.0),
			config.outline_color, width + 2.0)
	draw_circle(center, config.dot_radius * scale_factor + 1.0, config.outline_color)
	for direction in arms:
		draw_line(center + direction * gap, center + direction * (gap + arm), color, width)
	draw_circle(center, config.dot_radius * scale_factor, color)
