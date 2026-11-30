class_name SyringeInventoryHud
extends Control
## Compact syringe inventory below the minimap.

@export var effects: PlayerSyringeEffects
@export var minimap: Minimap

@onready var _health_count: Label = %HealthCount
@onready var _strength_count: Label = %StrengthCount
@onready var _adrenaline_count: Label = %AdrenalineCount

var _last_map_rect := Rect2()


func _ready() -> void:
	assert(effects != null and minimap != null, "SyringeInventoryHud needs effects and minimap")
	effects.inventory_changed.connect(_refresh)
	get_viewport().size_changed.connect(_update_position)
	_refresh()
	_update_position()


func _refresh() -> void:
	_health_count.text = "× %d" % effects.health_doses
	_strength_count.text = "× %d" % effects.strength_doses
	_adrenaline_count.text = "× %d" % effects.adrenaline_charges


func _process(_delta: float) -> void:
	if minimap.map_screen_rect() != _last_map_rect:
		_update_position()


func _update_position() -> void:
	var map_rect := minimap.map_screen_rect()
	_last_map_rect = map_rect
	var scale_factor := get_viewport_rect().size.y / 1080.0
	position = Vector2(map_rect.position.x, map_rect.end.y + 6.0 * scale_factor)
	size = Vector2(map_rect.size.x, maxf(70.0, 80.0 * scale_factor))
