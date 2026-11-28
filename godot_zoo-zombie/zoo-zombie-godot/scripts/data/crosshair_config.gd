class_name CrosshairConfig
extends Resource
## Centre-screen aiming reticle (spec 001 RF-10C).

@export var color: Color = Color(1.0, 1.0, 1.0, 0.9)
## Colour while the reticle is over an enemy (zombie) within aim_range.
@export var enemy_color: Color = Color(1.0, 0.2, 0.15, 1.0)
## Distance (m) at which aiming at a zombie turns the reticle red (shotgun range).
@export var aim_range: float = 30.0
## Aim checks per second.
@export var aim_checks_per_second: float = 30.0
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.75)
## Length of each of the four arms, in pixels at 1080p.
@export var arm_length: float = 9.0
## Empty space between the centre and each arm.
@export var gap: float = 6.0
@export var thickness: float = 2.0
@export var dot_radius: float = 1.6
