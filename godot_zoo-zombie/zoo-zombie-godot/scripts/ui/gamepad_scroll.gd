class_name GamepadScroll
extends Node
## Scrolls its parent ScrollContainer while a stick or the D-pad is held (spec 002
## RF-100), so long menu lists work with a gamepad, not only with the mouse wheel.
## The right stick always scrolls; the left stick / D-pad / arrow keys (ui_up/ui_down)
## only when `use_navigation_actions` is on, i.e. in lists with nothing to focus.

## Pixels per second at full stick deflection.
@export var speed: float = 900.0
@export var use_navigation_actions: bool = true

var _remainder := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var scroll := get_parent() as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		_remainder = 0.0
		return
	var strength := Input.get_action_strength(&"look_down") - Input.get_action_strength(&"look_up")
	if use_navigation_actions:
		strength += Input.get_action_strength(&"ui_down") - Input.get_action_strength(&"ui_up")
	strength = clampf(strength, -1.0, 1.0)
	if is_zero_approx(strength):
		_remainder = 0.0
		return
	_remainder += strength * speed * delta
	var step := int(_remainder)
	if step != 0:
		_remainder -= step
		scroll.scroll_vertical = maxi(scroll.scroll_vertical + step, 0)
