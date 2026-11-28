extends GutTest
## Graphics settings screen (spec 002 RF-70, RF-76) opened from the main menu.

const MAIN_MENU := preload("res://scenes/ui/menus/main_menu.tscn")

var menu: Control
var _saved_preset: String
var _saved_path: String


func before_each() -> void:
	_saved_path = SettingsManager.config_path
	SettingsManager.config_path = "user://test_settings_menu.cfg"
	_saved_preset = str(SettingsManager.get_value("graphics", "quality_preset"))
	menu = MAIN_MENU.instantiate()
	add_child_autofree(menu)
	await wait_process_frames(2)


func after_each() -> void:
	SettingsManager.set_value("graphics", "quality_preset", _saved_preset)
	DirAccess.remove_absolute(SettingsManager.config_path)
	SettingsManager.config_path = _saved_path


func test_settings_button_opens_graphics_screen() -> void:
	var settings: SettingsMenu = menu.get_node("%SettingsMenu")
	(menu.get_node("%SettingsButton") as Button).pressed.emit()
	assert_true(settings.visible)
	settings.back_requested.emit()
	assert_false(settings.visible)


func test_preset_choice_updates_the_other_widgets() -> void:
	var settings: SettingsMenu = menu.get_node("%SettingsMenu")
	settings.open()
	var preset := settings._controls["quality_preset"] as OptionButton
	preset.item_selected.emit(1)  # low
	assert_eq(SettingsManager.get_value("graphics", "quality_preset"), "low")
	assert_eq(settings.get_option_value("shadow_quality"), "low")
	assert_eq(settings.get_option_value("effects_quality"), "low")
	var shadows := settings._controls["shadow_quality"] as OptionButton
	shadows.item_selected.emit(2)  # high
	assert_eq(settings.get_option_value("quality_preset"), "custom")


func test_saving_shows_a_confirmation() -> void:
	var settings: SettingsMenu = menu.get_node("%SettingsMenu")
	settings.open()
	assert_false(settings.is_saved_notice_visible())
	(settings._controls["vsync"] as CheckButton).toggled.emit(false)
	assert_true(settings.is_saved_notice_visible())
	SettingsManager.set_value("graphics", "vsync", true)


func _press_joy(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		# A device id with no real pad behind it reads as a generic (Xbox-layout) pad.
		event.device = 7
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_process_frames(2)


func test_gamepad_a_presses_the_focused_button_and_b_goes_back() -> void:
	# Spec 002 RF-100: menus work with the gamepad, not only navigation.
	var settings: SettingsMenu = menu.get_node("%SettingsMenu")
	(menu.get_node("%SettingsButton") as Button).grab_focus()
	await _press_joy(JOY_BUTTON_A)
	assert_true(settings.visible, "A opened Settings")
	await _press_joy(JOY_BUTTON_B)
	assert_false(settings.visible, "B went back")


func _press_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(1)
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await wait_process_frames(2)


func test_down_walks_every_setting_and_scrolls_to_it() -> void:
	# RF-100: with the gamepad, down goes row by row (not straight to Restore/Back)
	# and the list scrolls to keep the focused row visible.
	var settings: SettingsMenu = menu.get_node("%SettingsMenu")
	settings.open()
	await wait_process_frames(2)
	var keys: Array = settings._controls.keys()
	for i in range(1, keys.size()):
		await _press_action(&"ui_down")
		assert_eq(get_viewport().gui_get_focus_owner(), settings._controls[keys[i]], "row %d: %s" % [i, keys[i]])
	assert_gt(settings._scroll.scroll_vertical, 0, "the list scrolled down to the last rows")
	await _press_action(&"ui_down")
	assert_eq(get_viewport().gui_get_focus_owner(), settings._restore_button, "then the buttons")


func test_holding_the_stick_scrolls_the_controls_table() -> void:
	# RF-100: the controls table only has a Back button; the stick scrolls it.
	var controls: ControlsMenu = menu.get_node("%ControlsMenu")
	controls.open()
	await wait_process_frames(2)
	var scroll: ScrollContainer = controls._scroll
	Input.action_press(&"ui_down", 1.0)
	await wait_seconds(0.4)
	Input.action_release(&"ui_down")
	assert_gt(scroll.scroll_vertical, 0, "holding down scrolls")
	var bottom := scroll.scroll_vertical
	Input.action_press(&"look_up", 1.0)
	await wait_seconds(0.2)
	Input.action_release(&"look_up")
	assert_lt(scroll.scroll_vertical, bottom, "right stick up scrolls back")
