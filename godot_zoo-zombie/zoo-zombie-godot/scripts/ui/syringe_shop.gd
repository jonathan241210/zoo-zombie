class_name SyringeShop
extends Control
## Pausing in-game shop for the three syringe upgrades (spec 007 RF-01 to RF-03).

@export var config: SyringeConfig
@export var player: PlayerController
@export var score_manager: ScoreManager

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _coins: Label = %Coins
@onready var _health_name: Label = %HealthCardName
@onready var _strength_name: Label = %StrengthCardName
@onready var _adrenaline_name: Label = %AdrenalineCardName
@onready var _health_desc: Label = %HealthDescription
@onready var _strength_desc: Label = %StrengthDescription
@onready var _adrenaline_desc: Label = %AdrenalineDescription
@onready var _health_price: Label = %HealthPrice
@onready var _strength_price: Label = %StrengthPrice
@onready var _adrenaline_price: Label = %AdrenalinePrice
@onready var _health_cooldown: Label = %HealthCooldown
@onready var _strength_cooldown: Label = %StrengthCooldown
@onready var _adrenaline_cooldown: Label = %AdrenalineCooldown
@onready var _health_button: Button = %HealthButton
@onready var _strength_button: Button = %StrengthButton
@onready var _adrenaline_button: Button = %AdrenalineButton
@onready var _close_button: Button = %CloseButton

var _cooldowns := {"health": 0.0, "strength": 0.0, "adrenaline": 0.0}
var _effects: PlayerSyringeEffects


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	assert(config != null and player != null and score_manager != null,
		"SyringeShop needs config, player, and score manager")
	_effects = player.syringe_effects
	visible = false
	_title.text = tr("SHOP_TITLE")
	_subtitle.text = tr("SHOP_SUBTITLE")
	_health_name.text = tr("SHOP_HEALTH")
	_strength_name.text = tr("SHOP_STRENGTH")
	_adrenaline_name.text = tr("SHOP_ADRENALINE")
	_health_button.pressed.connect(_purchase_health)
	_strength_button.pressed.connect(_purchase_strength)
	_adrenaline_button.pressed.connect(_purchase_adrenaline)
	_close_button.text = tr("SHOP_CLOSE")
	_close_button.pressed.connect(_close_shop)
	EventBus.score_changed.connect(func(_amount: int) -> void: _refresh())
	_refresh()


func _process(delta: float) -> void:
	var changed := false
	for key: String in _cooldowns:
		if float(_cooldowns[key]) > 0.0:
			_cooldowns[key] = maxf(float(_cooldowns[key]) - delta, 0.0)
			changed = true
	if changed:
		_refresh()


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") and visible:
		_close_shop()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(&"open_shop"):
		return
	if visible:
		_close_shop()
	elif GameManager.state == GameManager.GameState.PLAYING and not get_tree().paused \
		and player.input_enabled:
		_open_shop()
	get_viewport().set_input_as_handled()


func _open_shop() -> void:
	visible = true
	GameManager.set_paused(true)
	player.set_mouse_captured(false)
	_refresh()
	_health_button.grab_focus()


func _close_shop() -> void:
	if not visible:
		return
	visible = false
	if GameManager.state == GameManager.GameState.PAUSED:
		GameManager.set_paused(false)
	if player.input_enabled:
		player.set_mouse_captured(true)


func _purchase_health() -> void:
	if not _can_buy("health", config.health_cost):
		return
	if not score_manager.spend_coins(config.health_cost):
		return
	_effects.add_purchase("health", config.health_bundle_size)
	_finish_purchase("health")


func _purchase_strength() -> void:
	if not _can_buy("strength", config.strength_cost):
		return
	if not score_manager.spend_coins(config.strength_cost):
		return
	_effects.add_purchase("strength", config.strength_bundle_size)
	_finish_purchase("strength")


func _purchase_adrenaline() -> void:
	if _effects.adrenaline_charges + config.adrenaline_bundle_size > config.max_adrenaline_charges \
		or not _can_buy("adrenaline", config.adrenaline_cost):
		return
	if not score_manager.spend_coins(config.adrenaline_cost):
		return
	_effects.add_purchase("adrenaline", config.adrenaline_bundle_size)
	_finish_purchase("adrenaline")


func _finish_purchase(kind: String) -> void:
	_cooldowns[kind] = config.purchase_cooldown
	_close_shop()


func _can_buy(kind: String, cost: int) -> bool:
	return float(_cooldowns[kind]) <= 0.0 and score_manager.can_afford(cost)


func _refresh() -> void:
	if not is_node_ready():
		return
	_coins.text = "%s: %d" % [tr("HUD_COINS"), score_manager.coins]
	_health_desc.text = tr("SHOP_HEALTH_DESC").format({
		"count": config.health_bundle_size,
		"heal": int(config.health_heal),
		"bonus": int(config.critical_health_bonus),
		"threshold": int(config.critical_health_threshold),
	})
	_strength_desc.text = tr("SHOP_STRENGTH_DESC").format({"count": config.strength_bundle_size,
		"time": int(config.strength_duration)})
	_adrenaline_desc.text = tr("SHOP_ADRENALINE_DESC").format({"count": config.adrenaline_bundle_size,
		"time": int(config.adrenaline_duration)})
	_health_price.text = tr("SHOP_PRICE").format({"price": config.health_cost})
	_strength_price.text = tr("SHOP_PRICE").format({"price": config.strength_cost})
	_adrenaline_price.text = tr("SHOP_PRICE").format({"price": config.adrenaline_cost})
	_update_card("health", _health_button, _health_cooldown, config.health_cost,
		false)
	_update_card("strength", _strength_button, _strength_cooldown, config.strength_cost, false)
	_update_card("adrenaline", _adrenaline_button, _adrenaline_cooldown,
		config.adrenaline_cost, not _effects.can_store_adrenaline())
	_adrenaline_desc.text += "\n" + tr("SHOP_ADRENALINE_CHARGES").format({"count": _effects.adrenaline_charges})


func _update_card(kind: String, button: Button, cooldown_label: Label, cost: int,
		unavailable: bool) -> void:
	var remaining := float(_cooldowns[kind])
	var cooling_down := remaining > 0.0
	button.disabled = cooling_down or not score_manager.can_afford(cost) or unavailable
	if cooling_down:
		cooldown_label.text = tr("SHOP_COOLDOWN").format({"time": ceili(remaining)})
	elif not score_manager.can_afford(cost):
		cooldown_label.text = tr("SHOP_NOT_ENOUGH")
	elif unavailable:
		cooldown_label.text = tr("SHOP_ADRENALINE_FULL")
	else:
		cooldown_label.text = tr("SHOP_READY")
	button.text = tr("SHOP_BUY")
