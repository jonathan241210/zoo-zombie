class_name PlayerSyringeEffects
extends Node
## Applies purchased syringe effects to the player. Timers use pausable game time.

signal effects_changed
signal inventory_changed
signal radial_blur_requested(color: Color, duration: float, strength: float)

@export var config: SyringeConfig

var health_doses: int = 0
var strength_doses: int = 0
var adrenaline_charges: int = 0
var adrenaline_time_left: float = 0.0
var strength_time_left: float = 0.0

var player: PlayerController
var carry: PlayerCarry


func _ready() -> void:
	assert(config != null, "PlayerSyringeEffects needs a SyringeConfig")
	player = get_parent() as PlayerController
	carry = player.get_node_or_null("PlayerCarry") as PlayerCarry


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not player.input_enabled:
		return
	var used := false
	if event.is_action_pressed(&"inject_adrenaline"):
		used = inject_adrenaline()
	elif event.is_action_pressed(&"inject_health"):
		used = inject_health()
	elif event.is_action_pressed(&"inject_strength"):
		used = inject_strength()
	if used:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var changed := false
	if adrenaline_time_left > 0.0:
		adrenaline_time_left = maxf(adrenaline_time_left - delta, 0.0)
		changed = true
	if strength_time_left > 0.0:
		strength_time_left = maxf(strength_time_left - delta, 0.0)
		changed = true
	if changed:
		effects_changed.emit()


func is_adrenaline_active() -> bool:
	return adrenaline_time_left > 0.0


func is_strength_active() -> bool:
	return strength_time_left > 0.0


func is_invulnerable() -> bool:
	return is_adrenaline_active()


func speed_multiplier() -> float:
	var multiplier := 1.0
	if is_adrenaline_active():
		multiplier *= config.adrenaline_player_speed_multiplier
	if is_strength_active():
		multiplier *= config.strength_player_speed_multiplier
	return multiplier


func weapon_damage_multiplier() -> float:
	return config.strength_damage_multiplier if is_strength_active() else 1.0


func weapon_damage_multiplier_for(target_health: HealthComponent) -> float:
	if target_health.get_parent() != null and target_health.get_parent().is_in_group(&"zombies"):
		return weapon_damage_multiplier()
	return 1.0


func zombie_speed_multiplier() -> float:
	return config.adrenaline_zombie_speed_multiplier if is_adrenaline_active() else 1.0


func carry_capacity() -> int:
	return config.strength_carry_capacity if is_strength_active() else 1


func can_store_adrenaline() -> bool:
	return adrenaline_charges + config.adrenaline_bundle_size <= config.max_adrenaline_charges


func add_purchase(kind: String, quantity: int) -> void:
	match kind:
		"health":
			health_doses += quantity
		"strength":
			strength_doses += quantity
		"adrenaline":
			adrenaline_charges += quantity
	inventory_changed.emit()
	effects_changed.emit()


func inject_adrenaline() -> bool:
	if adrenaline_charges <= 0 or is_adrenaline_active():
		return false
	adrenaline_charges -= 1
	adrenaline_time_left = config.adrenaline_duration
	_emit_injection_visual(config.adrenaline_color)
	inventory_changed.emit()
	effects_changed.emit()
	return true


func inject_strength() -> bool:
	if strength_doses <= 0:
		return false
	strength_doses -= 1
	strength_time_left = config.strength_duration
	_emit_injection_visual(config.strength_color)
	inventory_changed.emit()
	effects_changed.emit()
	return true


func inject_health() -> bool:
	if health_doses <= 0 or player.health.current_health >= player.health.max_health:
		return false
	health_doses -= 1
	var amount := config.health_heal
	if player.health.current_health <= config.critical_health_threshold:
		amount += config.critical_health_bonus
	player.health.heal(amount)
	_emit_injection_visual(config.health_color)
	inventory_changed.emit()
	effects_changed.emit()
	return true


func _emit_injection_visual(color: Color) -> void:
	radial_blur_requested.emit(color, config.radial_blur_duration, config.radial_blur_strength)
