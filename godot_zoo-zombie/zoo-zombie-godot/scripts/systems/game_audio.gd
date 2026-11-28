class_name GameAudio
extends Node
## Plays the sounds of game events (spec 001 RF-10D): shotgun reload, dry fire, weapon
## switch, food crates, feeding, enclosure hits and breaks, zombie attacks and deaths, player hurt, wave start and break, victory and defeat. Listens to EventBus and
## a few node signals, so the gameplay scripts stay free of audio code.

@export var config: GameAudioConfig
@export var player: PlayerController
@export var shotgun: Shotgun

var _reload_player: AudioStreamPlayer
var _last_weapon: StringName = WeaponManager.SHOTGUN
var _last_fence_hit: Dictionary = {}  # Enclosure -> msec
var _animals: Dictionary = {}  # animal_id -> Animal


func _ready() -> void:
	assert(config != null and player != null and shotgun != null)
	_reload_player = AudioStreamPlayer.new()
	_reload_player.bus = Sfx.BUS
	_reload_player.stream = config.reload
	_reload_player.volume_db = config.weapon_volume_db
	add_child(_reload_player)
	shotgun.reload_started.connect(_reload_player.play)
	shotgun.reload_cancelled.connect(_reload_player.stop)
	player.health.damaged.connect(func(_amount: float, _source: Node) -> void:
		Sfx.play(self, config.player_hurt, config.weapon_volume_db))
	EventBus.weapon_empty.connect(func(_has_reserve: bool) -> void:
		Sfx.play(self, config.dry_fire, config.weapon_volume_db))
	EventBus.weapon_changed.connect(_on_weapon_changed)
	EventBus.food_crate_picked_up.connect(func() -> void:
		Sfx.play(self, config.crate_pickup, config.weapon_volume_db))
	EventBus.food_crate_dropped.connect(func() -> void:
		Sfx.play(self, config.crate_drop, config.weapon_volume_db))
	EventBus.animal_registered.connect(func(node: Node3D) -> void:
		if node is Animal:
			_animals[(node as Animal).config.animal_id] = node)
	EventBus.animal_fed.connect(func(animal_id: StringName) -> void:
		_play_at_animal(animal_id, config.eating))
	EventBus.animal_escaped.connect(func(animal_id: StringName) -> void:
		_play_at_animal(animal_id, config.animal_cry))
	EventBus.animal_died.connect(func(_animal_id: StringName, at: Vector3) -> void:
		Sfx.play_at(self, config.animal_cry, at, config.world_volume_db))
	EventBus.enclosure_damaged.connect(_on_enclosure_damaged)
	EventBus.enclosure_destroyed.connect(func(enclosure: Node3D) -> void:
		Sfx.play_at(self, config.fence_break, enclosure.global_position, config.world_volume_db))
	EventBus.zombie_killed.connect(func(zombie: Node3D) -> void:
		if is_instance_valid(zombie):
			Sfx.play_at(self, config.zombie_death, zombie.global_position, config.zombie_volume_db))
	EventBus.wave_started.connect(func(_index: int) -> void:
		Sfx.play(self, config.wave_horn, config.announcement_volume_db))
	EventBus.wave_break_started.connect(func(_index: int) -> void:
		Sfx.play(self, config.break_chime, config.announcement_volume_db))
	EventBus.game_won.connect(func(_stats: Dictionary) -> void:
		Sfx.play(self, config.victory, config.announcement_volume_db))
	EventBus.game_lost.connect(func(_stats: Dictionary) -> void:
		Sfx.play(self, config.defeat, config.announcement_volume_db))
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is Zombie:
		var zombie := node as Zombie
		zombie.state_changed.connect(func(state: Zombie.State) -> void:
			if state == Zombie.State.ATTACK and is_instance_valid(zombie):
				Sfx.play_at(self, config.zombie_attack, zombie.global_position, config.zombie_volume_db))


func _on_weapon_changed(weapon_id: StringName) -> void:
	if weapon_id == _last_weapon:
		return
	_last_weapon = weapon_id
	Sfx.play(self, config.weapon_switch, config.weapon_volume_db)


func _on_enclosure_damaged(enclosure: Node3D) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_fence_hit.get(enclosure, -100000)) < int(config.fence_hit_interval * 1000.0):
		return
	_last_fence_hit[enclosure] = now
	Sfx.play_at(self, config.fence_hit, enclosure.global_position, config.world_volume_db)


func _play_at_animal(animal_id: StringName, stream: AudioStream) -> void:
	var animal: Node3D = _animals.get(animal_id)
	if animal != null and is_instance_valid(animal):
		Sfx.play_at(self, stream, animal.global_position, config.world_volume_db)
	else:
		Sfx.play(self, stream, config.world_volume_db)
