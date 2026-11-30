class_name SyringeConfig
extends Resource
## Balance values for the shop syringes; tuned in the matching .tres resource.

@export var health_cost: int = 15
@export var strength_cost: int = 25
@export var adrenaline_cost: int = 30
@export var purchase_cooldown: float = 5.0
@export_range(1, 20) var health_bundle_size: int = 3
@export_range(1, 20) var strength_bundle_size: int = 2
@export_range(1, 10) var adrenaline_bundle_size: int = 1

@export var health_heal: float = 20.0
@export var critical_health_threshold: float = 10.0
@export var critical_health_bonus: float = 15.0
@export var radial_blur_duration: float = 1.1
@export_range(0.0, 0.2) var radial_blur_strength: float = 0.09

@export var adrenaline_duration: float = 10.0
@export var adrenaline_player_speed_multiplier: float = 1.3
@export var adrenaline_zombie_speed_multiplier: float = 0.7
@export_range(1, 10) var max_adrenaline_charges: int = 3

@export var strength_duration: float = 15.0
@export var strength_player_speed_multiplier: float = 1.2
@export var strength_damage_multiplier: float = 1.5
@export_range(1, 5) var strength_carry_capacity: int = 2

@export var health_color := Color("39a8f4")
@export var strength_color := Color("e44747")
@export var adrenaline_color := Color("45d46a")
