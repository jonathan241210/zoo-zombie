extends GutTest
## Default gamepad bindings (spec 002 §7, RF-100): A accepts in menus and jumps, B goes
## back in menus and reloads, X switches weapon, Y interacts, RT fires. With a Nintendo
## controller the same LETTERS keep those roles (positions swapped).

var _was_nintendo := false


func before_each() -> void:
	# A Nintendo pad connected to the dev machine must not change the expectations.
	_was_nintendo = InputGlyphs.is_nintendo_layout()
	InputGlyphs.set_nintendo_layout(false)


func after_each() -> void:
	InputGlyphs.set_nintendo_layout(_was_nintendo)


func _has_joy_button(action: StringName, button: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button:
			return true
	return false


func test_menus_accept_with_a_and_go_back_with_b() -> void:
	assert_true(_has_joy_button(&"ui_accept", JOY_BUTTON_A))
	assert_true(_has_joy_button(&"ui_cancel", JOY_BUTTON_B))


func test_gameplay_buttons() -> void:
	assert_true(_has_joy_button(&"reload", JOY_BUTTON_B), "B reloads")
	assert_true(_has_joy_button(&"interact", JOY_BUTTON_Y), "Y interacts")
	assert_true(_has_joy_button(&"switch_weapon", JOY_BUTTON_X), "X switches weapon")
	assert_true(_has_joy_button(&"jump", JOY_BUTTON_A), "A jumps")


func test_no_two_gameplay_actions_share_a_button() -> void:
	var used := {}
	for action: StringName in [&"jump", &"reload", &"interact", &"switch_weapon", &"sprint", &"pause", &"minimap_zoom"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				var button := (event as InputEventJoypadButton).button_index
				assert_false(used.has(button), "%s and %s share a button" % [action, used.get(button, "")])
				used[button] = action


func test_control_hints_name_the_gamepad_buttons() -> void:
	TranslationServer.set_locale("es")
	var previous := InputGlyphs.current_device
	InputGlyphs.current_device = InputGlyphs.DEVICE_XBOX
	var hints := ControlHints.new()
	var texts := hints.hint_texts()
	hints.free()
	InputGlyphs.current_device = previous
	assert_eq(texts[0], "Dispara con RT · Recarga con B")
	assert_string_contains(texts[1], "con Y")
	assert_string_contains(texts[2], "Salta con A")


func test_control_hints_name_the_keys() -> void:
	TranslationServer.set_locale("es")
	var previous := InputGlyphs.current_device
	InputGlyphs.current_device = InputGlyphs.DEVICE_KEYBOARD_MOUSE
	var hints := ControlHints.new()
	var texts := hints.hint_texts()
	hints.free()
	InputGlyphs.current_device = previous
	assert_eq(texts[0], "Dispara con clic izquierdo · Recarga con R")


func test_nintendo_layout_keeps_the_letters() -> void:
	# Switch Pro: A is the right button, B the bottom one, X top, Y left.
	assert_eq(InputGlyphs.device_for_joy_name("Nintendo Switch Pro Controller"), InputGlyphs.DEVICE_NINTENDO)
	InputGlyphs.set_nintendo_layout(true)
	assert_true(_has_joy_button(&"ui_accept", JOY_BUTTON_B), "letter A (right) accepts")
	assert_true(_has_joy_button(&"ui_cancel", JOY_BUTTON_A), "letter B (bottom) goes back")
	assert_true(_has_joy_button(&"reload", JOY_BUTTON_A), "letter B reloads")
	assert_true(_has_joy_button(&"interact", JOY_BUTTON_X), "letter Y (left) interacts")
	var previous := InputGlyphs.current_device
	InputGlyphs.current_device = InputGlyphs.DEVICE_NINTENDO
	assert_eq(InputGlyphs.get_label(&"reload"), "B")
	assert_eq(InputGlyphs.get_label(&"interact"), "Y")
	assert_eq(InputGlyphs.get_label(&"switch_weapon"), "X")
	assert_eq(InputGlyphs.get_label(&"jump"), "A")
	assert_eq(InputGlyphs.get_label(&"fire"), "ZR")
	assert_null(InputGlyphs.get_glyph(&"reload"), "text only, no Xbox icon")
	InputGlyphs.current_device = previous
	InputGlyphs.set_nintendo_layout(false)
	assert_true(_has_joy_button(&"ui_accept", JOY_BUTTON_A), "swap is undone")
