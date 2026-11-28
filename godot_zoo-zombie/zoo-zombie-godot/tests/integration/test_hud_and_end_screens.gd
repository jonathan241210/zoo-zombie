extends GutTest
## Phase 9 HUD in the real game scene (spec 001 RF-100, RF-101, RF-104 to RF-107,
## RF-109, CA-10, CA-25).

const GAME := preload("res://scenes/main/game.tscn")

var game: Node3D
var player: PlayerController
var _locale := ""


func before_each() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	game = GAME.instantiate()
	(game.get_node("WaveManager") as WaveManager).enabled = false
	add_child_autofree(game)
	await wait_physics_frames(2)
	# Dismiss the start tutorial so the match is PLAYING (victory/defeat need it).
	(game.get_node("HUD/TutorialPopup") as TutorialPopup)._continue_game()
	await wait_physics_frames(4)
	player = game.get_node("Player")
	player.input_enabled = false


func after_each() -> void:
	get_tree().paused = false
	TranslationServer.set_locale(_locale)


func _animal(id: StringName) -> Animal:
	for node in get_tree().get_nodes_in_group(&"animals"):
		if node is Animal and (node as Animal).config.animal_id == id:
			return node
	for node in game.find_children("*", "Animal", true, false):
		if (node as Animal).config.animal_id == id:
			return node
	return null


func _indicator_for(animal: Animal) -> AnimalHealthIndicator:
	var hud: AnimalHealthHud = game.get_node("HUD/AnimalHealthHud")
	return hud._indicators.get(animal)


func test_ammo_turns_red_when_magazine_is_empty_and_axe_shows_infinite() -> void:
	var hud: PlayerStatusHud = game.get_node("HUD/PlayerStatusHud")
	EventBus.ammo_changed.emit(0, 12)
	assert_eq(hud.get_ammo_color(), hud.config.ammo_empty_color)
	EventBus.ammo_changed.emit(3, hud.config.low_reserve_threshold)
	assert_eq(hud.get_ammo_color(), hud.config.ammo_warning_color)
	EventBus.weapon_changed.emit(WeaponManager.AXE)
	assert_string_contains((hud.get_node("%AmmoLabel") as Label).text, "∞")
	assert_eq((hud.get_node("%WeaponIcon") as TextureRect).texture, hud.config.axe_icon)


func test_carry_indicator_follows_signal() -> void:
	var label: Label = game.get_node("HUD/PlayerStatusHud").get_node("%CarryLabel")
	EventBus.player_carry_changed.emit(true)
	assert_true(label.visible)
	EventBus.player_carry_changed.emit(false)
	assert_false(label.visible)


func test_card_bars_update_independently() -> void:
	var giraffe := _animal(&"giraffe")
	assert_not_null(giraffe)
	var card := _indicator_for(giraffe)
	assert_not_null(card)
	card.refresh()
	assert_eq(card.get_integrity_ratio(), 1.0)
	assert_eq(card.get_health_ratio(), 1.0)
	giraffe.enclosure.health.take_damage(giraffe.enclosure.health.max_health * 0.5)
	assert_almost_eq(card.get_integrity_ratio(), 0.5, 0.01)
	assert_eq(card.get_health_ratio(), 1.0)
	giraffe.health.take_damage(giraffe.health.max_health * 0.25)
	assert_almost_eq(card.get_health_ratio(), 0.75, 0.01)
	assert_almost_eq(card.get_integrity_ratio(), 0.5, 0.01)
	assert_eq(card.get_status_text(), "En su recinto")


func test_escaped_animal_gets_marker_and_refuges_appear() -> void:
	var markers: ObjectiveMarkers = game.get_node("HUD/ObjectiveMarkers")
	assert_eq(markers.get_targets().size(), 0, "nothing to mark while animals are contained")
	var giraffe := _animal(&"giraffe")
	giraffe.enclosure.health.take_damage(giraffe.enclosure.health.max_health + 1.0)
	await wait_physics_frames(2)
	var keys := markers.get_targets().map(func(t: Dictionary) -> String: return t["label_key"])
	assert_has(keys, "ANIMAL_GIRAFFE")
	assert_has(keys, "HUD_REFUGE")


func test_victory_screen_shows_stats_and_pauses() -> void:
	EventBus.zombie_killed.emit(null)
	EventBus.animal_fed.emit(&"giraffe")
	GameManager.finish_victory()
	var screen: EndScreen = game.get_node("HUD/EndScreen")
	assert_true(screen.visible)
	assert_true(screen.won)
	assert_true(get_tree().paused)
	var text := (screen.get_node("%StatsLabel") as Label).text
	assert_string_contains(text, "Zombis eliminados: 1")
	assert_string_contains(text, "Comidas · Jirafa: 1")
	assert_string_contains(text, "Estado final · Elefante: En su recinto")
	assert_string_contains(text, "Tiempo de supervivencia")


func test_defeat_screen_after_both_animals_die() -> void:
	for id: StringName in [&"giraffe", &"elephant"]:
		var animal := _animal(id)
		animal.health.take_damage(animal.health.max_health + 1.0)
	await wait_physics_frames(2)
	var screen: EndScreen = game.get_node("HUD/EndScreen")
	assert_true(screen.visible)
	assert_false(screen.won)
	assert_eq((screen.get_node("%EndTitle") as Label).text, "Derrota")
	assert_string_contains((screen.get_node("%StatsLabel") as Label).text, "Estado final · Jirafa: Murió")


func test_animal_cards_are_always_visible_far_away() -> void:
	# RF-101: cards show regardless of distance.
	player.global_position = Vector3(500.0, 50.0, 500.0)
	await wait_seconds(0.3)
	for id: StringName in [&"giraffe", &"elephant"]:
		assert_true(_indicator_for(_animal(id)).visible, String(id))


func test_crosshair_hides_while_carrying() -> void:
	# RF-10C, CA-27.
	var crosshair: Crosshair = game.get_node("HUD/Crosshair")
	assert_true(crosshair.visible)
	EventBus.player_carry_changed.emit(true)
	assert_false(crosshair.visible)
	EventBus.player_carry_changed.emit(false)
	assert_true(crosshair.visible)


func test_crosshair_turns_red_when_aiming_at_a_zombie() -> void:
	# RF-10C, CA-27: red while aiming at an enemy, before firing.
	var crosshair: Crosshair = game.get_node("HUD/Crosshair")
	var camera := get_viewport().get_camera_3d()
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var spawner: ZombieSpawner = game.get_node("ZombieSpawner")
	spawner.spawn_jitter = 0.0
	var zombie := spawner.spawn_at(player.global_position + ahead * 5.0, false)
	zombie.set_physics_process(false)
	# Aim at the zombie's chest.
	var chest := zombie.global_position + Vector3.UP * 1.2
	camera.look_at(chest, Vector3.UP)
	await wait_physics_frames(4)
	assert_true(crosshair.is_on_enemy(), "red over a zombie")
	camera.look_at(chest + Vector3.UP * 30.0, Vector3.UP)
	await wait_physics_frames(4)
	assert_false(crosshair.is_on_enemy(), "back to normal when aiming at the sky")


func test_minimap_draws_each_enclosure_with_its_animal() -> void:
	# Spec 003 RF-11: occupied enclosures known to the overlay.
	var overlay: MinimapOverlay = game.get_node("HUD/Minimap").get_node("%Overlay")
	assert_not_null(overlay.enclosures)
	var occupied := 0
	for enclosure in overlay.enclosures.get_all():
		if enclosure.occupant is Animal:
			occupied += 1
	assert_eq(occupied, 2)


func test_reload_sound_starts_and_stops_with_the_reload() -> void:
	# RF-10D.
	var audio: GameAudio = game.get_node("GameAudio")
	var shotgun: Shotgun = player.get_node("Shotgun")
	shotgun.reload_started.emit()
	assert_true(audio._reload_player.playing)
	shotgun.reload_cancelled.emit()
	assert_false(audio._reload_player.playing)
