class_name ControlHintsConfig
extends Resource
## Control explanation messages (spec 001 RF-10E): shown when the match starts and the
## first time the player switches to another input device.

## Seconds after the tutorial closes before the first hint.
@export var start_delay: float = 1.0
## Seconds between consecutive hints, so they read one by one.
@export var interval: float = 2.5
@export var show_on_device_change: bool = true
