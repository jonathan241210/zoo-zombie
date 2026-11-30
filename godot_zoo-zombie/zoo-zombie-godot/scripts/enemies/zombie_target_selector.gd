class_name ZombieTargetSelector
extends RefCounted
## Chooses a zombie target and coordinates one enclosure siege per wave.

enum Kind { NONE, PLAYER, ANIMAL, ENCLOSURE }

var player: PlayerController
var registry: EnclosureRegistry
var _siege_targets: Dictionary = {}  # wave index -> one active Enclosure


func _init(target_player: PlayerController, enclosure_registry: EnclosureRegistry) -> void:
	player = target_player
	registry = enclosure_registry


## Returns {"kind": Kind, "node": Node3D or null}. May set zombie.aggro_player.
func choose(zombie: Zombie) -> Dictionary:
	var position := zombie.global_position
	var player_alive := is_instance_valid(player) and not player.health.is_dead
	if zombie.target_player_only:
		if player_alive:
			return {"kind": Kind.PLAYER, "node": player}
		return {"kind": Kind.NONE, "node": null}
	var animal := _nearest_escaped_animal(zombie, position, zombie.config.detection_radius)
	if animal != null and not zombie.single_enclosure_siege:
		return {"kind": Kind.ANIMAL, "node": animal}
	if zombie.role == Zombie.Role.BREAKER and not zombie.aggro_player:
		if player_alive and _flat_distance(position, player.global_position) <= zombie.config.breaker_aggro_radius:
			zombie.aggro_player = true
		elif registry != null:
			var enclosure: Enclosure
			if zombie.single_enclosure_siege:
				enclosure = _single_siege_target(position, zombie.wave_index)
			else:
				enclosure = registry.nearest_attackable(position)
			if enclosure != null:
				return {"kind": Kind.ENCLOSURE, "node": enclosure}
	if animal != null:
		return {"kind": Kind.ANIMAL, "node": animal}
	if player_alive:
		return {"kind": Kind.PLAYER, "node": player}
	return {"kind": Kind.NONE, "node": null}


func _single_siege_target(from: Vector3, wave_index: int) -> Enclosure:
	var focused := _siege_targets.get(wave_index) as Enclosure
	if is_instance_valid(focused) and focused.can_be_attacked():
		return focused
	focused = registry.nearest_attackable(from)
	_siege_targets[wave_index] = focused
	return focused


func _nearest_escaped_animal(zombie: Zombie, position: Vector3, radius: float) -> Animal:
	var best: Animal = null
	var best_distance := radius
	for node in zombie.get_tree().get_nodes_in_group(&"animals"):
		var animal := node as Animal
		if animal == null or not animal.is_escaped():
			continue
		var distance := _flat_distance(position, animal.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = animal
	return best


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
