class_name SettingsMenu
extends Control
## Graphics settings screen (spec 002 RF-70, RF-75, RF-76): quality preset (automatic
## from the detected hardware, low, medium, high or custom) plus every individual value.
## Changes apply immediately and are saved. Opened from the main menu and the pause menu.

signal back_requested

const SECTION := "graphics"

var _rows: GridContainer
var _scroll: ScrollContainer
var _restore_button: Button
var _back_button: Button
var _preset: OptionButton
var _hardware_label: Label
var _controls: Dictionary = {}  # key -> Control
var _value_labels: Dictionary = {}  # key -> Label (sliders)
var _refreshing := false
var _saved_label: Label
var _saved_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	SettingsManager.setting_changed.connect(func(section: String, _key: String, _value: Variant) -> void:
		if section == SECTION and visible:
			_refresh())


func open() -> void:
	visible = true
	_scroll.scroll_vertical = 0
	_refresh()
	_preset.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		back_requested.emit()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.75)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(760, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	title.text = "%s · %s" % [tr("MENU_SETTINGS"), tr("SETTINGS_TAB_GRAPHICS")]
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	_hardware_label = Label.new()
	_hardware_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hardware_label.add_theme_font_size_override("font_size", 16)
	_hardware_label.modulate = Color(1, 1, 1, 0.75)
	content.add_child(_hardware_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Moving the focus row by row with the gamepad keeps the focused row in view.
	scroll.follow_focus = true
	content.add_child(scroll)
	_scroll = scroll
	var gamepad_scroll := GamepadScroll.new()
	gamepad_scroll.name = "GamepadScroll"
	gamepad_scroll.use_navigation_actions = false  # Up/down move the focus instead.
	scroll.add_child(gamepad_scroll)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("h_separation", 24)
	_rows.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_rows)

	_preset = _add_option("quality_preset", "SETTINGS_QUALITY", [
		["auto", "SETTINGS_QUALITY_AUTO"], ["low", "SETTINGS_QUALITY_LOW"],
		["medium", "SETTINGS_QUALITY_MEDIUM"], ["high", "SETTINGS_QUALITY_HIGH"],
		["custom", "SETTINGS_QUALITY_CUSTOM"]])
	_preset.set_item_disabled(4, true)
	_add_option("window_mode", "SETTINGS_WINDOW_MODE", [
		["windowed", "SETTINGS_WINDOW_MODE_WINDOWED"], ["fullscreen", "SETTINGS_WINDOW_MODE_FULLSCREEN"],
		["borderless", "SETTINGS_WINDOW_MODE_BORDERLESS"]])
	var resolutions: Array = []
	for r: Vector2i in SettingsManager.RESOLUTIONS:
		resolutions.append([r, "%d × %d" % [r.x, r.y]])
	_add_option("resolution", "SETTINGS_RESOLUTION", resolutions, false)
	_add_toggle("vsync", "SETTINGS_VSYNC")
	var fps: Array = []
	for f: int in SettingsManager.MAX_FPS_OPTIONS:
		fps.append([f, str(f) if f > 0 else tr("SETTINGS_MAX_FPS_UNLIMITED")])
	_add_option("max_fps", "SETTINGS_MAX_FPS", fps, false)
	var quality_levels := [["low", "SETTINGS_QUALITY_LOW"], ["medium", "SETTINGS_QUALITY_MEDIUM"],
		["high", "SETTINGS_QUALITY_HIGH"]]
	_add_option("shadow_quality", "SETTINGS_SHADOW_QUALITY", quality_levels)
	_add_option("effects_quality", "SETTINGS_EFFECTS_QUALITY", quality_levels)
	_add_slider("render_scale", "SETTINGS_RENDER_SCALE", 0.5, 1.0, 0.05, true)
	_add_option("antialiasing", "SETTINGS_ANTIALIASING", [
		["off", "SETTINGS_AA_OFF"], ["fxaa", "SETTINGS_AA_FXAA"], ["msaa2x", "SETTINGS_AA_MSAA2X"]])
	_add_slider("brightness", "SETTINGS_BRIGHTNESS", 0.5, 1.5, 0.05, true)

	_saved_label = Label.new()
	_saved_label.text = tr("SETTINGS_SAVED")
	_saved_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.45))
	_saved_label.modulate.a = 0.0
	content.add_child(_saved_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)
	var restore := Button.new()
	_restore_button = restore
	restore.text = tr("SETTINGS_RESTORE_DEFAULTS")
	restore.custom_minimum_size = Vector2(300, 52)
	restore.pressed.connect(func() -> void:
		SettingsManager.restore_defaults(SECTION)
		SettingsManager.apply_quality_preset(str(SettingsManager.get_value(SECTION, "quality_preset")))
		_save())
	buttons.add_child(restore)
	_back_button = Button.new()
	_back_button.text = tr("DIALOG_BACK")
	_back_button.custom_minimum_size = Vector2(200, 52)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	buttons.add_child(_back_button)
	_link_focus()


## Up/down walk the settings one by one (the scroll follows), then reach the buttons.
## Without explicit neighbours, Godot jumps to the nearest control on screen, which skips
## the rows hidden below the fold and lands on Restore/Back.
func _link_focus() -> void:
	var chain: Array[Control] = []
	for key: String in _controls:
		chain.append(_controls[key])
	chain.append(_restore_button)
	for i in chain.size():
		var control := chain[i]
		control.focus_mode = Control.FOCUS_ALL
		if i > 0:
			control.focus_neighbor_top = control.get_path_to(chain[i - 1])
		if i < chain.size() - 1:
			control.focus_neighbor_bottom = control.get_path_to(chain[i + 1])
	_back_button.focus_neighbor_top = _back_button.get_path_to(chain[chain.size() - 2])
	_back_button.focus_neighbor_left = _back_button.get_path_to(_restore_button)
	_restore_button.focus_neighbor_right = _restore_button.get_path_to(_back_button)


func _add_label(key: String) -> void:
	var label := Label.new()
	label.text = tr(key)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(label)


## `items` is [[value, label], ...]; labels are translation keys unless `translate` is false.
func _add_option(key: String, label_key: String, items: Array, translate: bool = true) -> OptionButton:
	_add_label(label_key)
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(320, 44)
	for item: Array in items:
		option.add_item(tr(item[1]) if translate else str(item[1]))
		option.set_item_metadata(option.item_count - 1, item[0])
	option.item_selected.connect(func(index: int) -> void:
		if not _refreshing:
			_store(key, option.get_item_metadata(index)))
	_rows.add_child(option)
	_controls[key] = option
	return option


func _add_toggle(key: String, label_key: String) -> void:
	_add_label(label_key)
	var toggle := CheckButton.new()
	toggle.toggled.connect(func(on: bool) -> void:
		if not _refreshing:
			_store(key, on))
	_rows.add_child(toggle)
	_controls[key] = toggle


func _add_slider(key: String, label_key: String, low: float, high: float, step: float, percent: bool) -> void:
	_add_label(label_key)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(320, 44)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(64, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d %%" % roundi(value * 100.0) if percent else str(value)
		if not _refreshing:
			_store(key, value))
	row.add_child(slider)
	row.add_child(value_label)
	_rows.add_child(row)
	_controls[key] = slider
	_value_labels[key] = value_label


func _store(key: String, value: Variant) -> void:
	SettingsManager.set_value(SECTION, key, value)
	_save()


## Saves to disk and briefly confirms it on screen (spec 002 RF-75).
func _save() -> void:
	var ok := SettingsManager.save() == OK
	_refresh()
	_saved_label.text = tr("SETTINGS_SAVED") if ok else tr("SETTINGS_SAVE_FAILED")
	_saved_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.45) if ok else Color(0.95, 0.35, 0.3))
	if _saved_tween != null and _saved_tween.is_valid():
		_saved_tween.kill()
	_saved_label.modulate.a = 1.0
	_saved_tween = create_tween()
	_saved_tween.tween_interval(1.6)
	_saved_tween.tween_property(_saved_label, "modulate:a", 0.0, 0.5)


func is_saved_notice_visible() -> bool:
	return _saved_label.modulate.a > 0.0


## Mirrors the stored values into the widgets without re-triggering changes.
func _refresh() -> void:
	_refreshing = true
	var detected := SettingsManager.detect_quality_preset()
	_hardware_label.text = tr("SETTINGS_DETECTED").format({
		"hardware": SettingsManager.get_hardware_summary(),
		"preset": tr("SETTINGS_QUALITY_" + detected.to_upper())})
	_preset.set_item_text(0, "%s (%s)" % [tr("SETTINGS_QUALITY_AUTO"), tr("SETTINGS_QUALITY_" + detected.to_upper())])
	for key: String in _controls:
		var value: Variant = SettingsManager.get_value(SECTION, key)
		var control: Control = _controls[key]
		if control is OptionButton:
			var option := control as OptionButton
			for i in option.item_count:
				if option.get_item_metadata(i) == value:
					option.select(i)
		elif control is CheckButton:
			(control as CheckButton).button_pressed = bool(value)
		elif control is HSlider:
			(control as HSlider).value = float(value)
			(_value_labels[key] as Label).text = "%d %%" % roundi(float(value) * 100.0)
	(_controls["resolution"] as OptionButton).disabled = \
		str(SettingsManager.get_value(SECTION, "window_mode")) != "windowed"
	_refreshing = false


func get_option_value(key: String) -> Variant:
	var option := _controls[key] as OptionButton
	return option.get_item_metadata(option.selected)
