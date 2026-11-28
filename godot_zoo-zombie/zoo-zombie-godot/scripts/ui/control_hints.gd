class_name ControlHints
extends Node
## Explains the main controls with the buttons of the device in use (spec 001 RF-10E):
## "Fire with RT · Reload with B", "Interact with Y …", "Jump with A …". Shown through the
## ActionFeed when the match starts and the first time each other device is used.

## Translation key -> actions whose labels fill {a} and {b}.
const HINTS: Array[Dictionary] = [
	{"key": "HINT_FIRE_RELOAD", "a": &"fire", "b": &"reload"},
	{"key": "HINT_INTERACT_SWITCH", "a": &"interact", "b": &"switch_weapon"},
	{"key": "HINT_JUMP_SPRINT", "a": &"jump", "b": &"sprint"},
]

@export var config: ControlHintsConfig
@export var feed: ActionFeed
@export var tutorial: TutorialPopup

var _shown_devices: Dictionary = {}  # device -> true
var _started := false
var _generation := 0


func _ready() -> void:
	assert(config != null and feed != null)
	if tutorial != null:
		tutorial.continued.connect(_on_match_started)
	InputGlyphs.device_changed.connect(_on_device_changed)


## Plain text of every hint for the current device (also used by the tests).
func hint_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for hint in HINTS:
		texts.append(tr(hint["key"]).format({"a": label_for(hint["a"]), "b": label_for(hint["b"])}))
	return texts


static func label_for(action: StringName) -> String:
	var label := InputGlyphs.get_label(action)
	match label:
		"LMB":
			return TranslationServer.translate("INPUT_LEFT_CLICK")
		"RMB":
			return TranslationServer.translate("INPUT_RIGHT_CLICK")
	return label


func _on_match_started() -> void:
	_started = true
	_show_all(config.start_delay)


func _on_device_changed(device: StringName) -> void:
	if not _started or not config.show_on_device_change:
		return
	var family := &"gamepad" if InputGlyphs.is_gamepad() else &"keyboard"
	if _shown_devices.has(family):
		return
	_show_all(0.3)


func _show_all(delay: float) -> void:
	_shown_devices[&"gamepad" if InputGlyphs.is_gamepad() else &"keyboard"] = true
	_generation += 1
	var generation := _generation
	await get_tree().create_timer(delay, false).timeout
	for hint in HINTS:
		# A newer device switch restarts the sequence with the new buttons.
		if generation != _generation or not is_inside_tree():
			return
		feed.show_message(hint["key"], ActionFeed.Kind.INFO,
			{"a": label_for(hint["a"]), "b": label_for(hint["b"])}, 0.0)
		await get_tree().create_timer(config.interval, false).timeout
