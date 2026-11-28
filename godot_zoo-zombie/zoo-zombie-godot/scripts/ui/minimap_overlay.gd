class_name MinimapOverlay
extends Control
## Player marker, vision cone, north marker and circular outline.

var player: PlayerController
var config: MinimapConfig
var animals: Array[Animal] = []
var warehouses: Array[Marker3D] = []
var enclosures: EnclosureRegistry


func configure(
	source_player: PlayerController,
	minimap_config: MinimapConfig,
	warehouse_markers: Array[Marker3D]
) -> void:
	player = source_player
	config = minimap_config
	warehouses = warehouse_markers
	queue_redraw()


func register_animal(animal: Node3D) -> void:
	if animal is Animal and not animals.has(animal):
		animals.append(animal)
		queue_redraw()


func _draw() -> void:
	if player == null or config == null:
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	var yaw := player.global_rotation.y
	var heading := 0.0 if config.rotate_map_with_player else -yaw
	var half_cone := deg_to_rad(config.player_cone_degrees * 0.5)
	var cone_points := PackedVector2Array([
		center,
		center + _direction(heading - half_cone) * radius * 0.74,
		center + _direction(heading + half_cone) * radius * 0.74,
	])
	draw_colored_polygon(cone_points, config.cone_color)
	draw_arc(center, radius - 2.0, 0.0, TAU, 96, config.border_color, 2.0, true)
	_draw_player(center, heading)
	_draw_enclosures(center, radius)
	_draw_animals(center, radius)
	_draw_warehouses(center, radius)
	_draw_north(center, radius, -yaw if config.rotate_map_with_player else 0.0)


func _draw_animals(center: Vector2, radius: float) -> void:
	var visible_radius := _visible_radius()
	for animal in animals:
		if not is_instance_valid(animal):
			continue
		var point := _map_point(animal.global_position, center, radius, visible_radius)
		var edge := radius - config.animal_marker_radius - 3.0
		var pinned := point.distance_to(center) > edge
		if pinned:
			if not config.pin_animals_to_edge:
				continue
			point = center + (point - center).normalized() * edge
		var color := _animal_color(animal)
		if animal.state == Animal.State.DEAD:
			color = config.dead_animal_marker_color
		draw_circle(point, config.animal_marker_radius, Color(0.08, 0.08, 0.08, 0.9))
		draw_circle(point, config.animal_marker_radius - 1.5, color)
		if pinned:
			# Small tick outward marks it as "off the map, this way".
			var outward := (point - center).normalized()
			draw_line(point + outward * config.animal_marker_radius,
				point + outward * (config.animal_marker_radius + 4.0), color, 2.0)


func _animal_color(animal: Animal) -> Color:
	return config.giraffe_marker_color if animal.config.animal_id == &"giraffe" else config.elephant_marker_color


## Occupied enclosures as squares in their animal's colour, always visible (pinned to the
## edge when far); destroyed ones grey; free refuges hollow while an animal is loose.
func _draw_enclosures(center: Vector2, radius: float) -> void:
	if enclosures == null:
		return
	var any_escaped := false
	for animal in animals:
		if is_instance_valid(animal) and animal.is_escaped():
			any_escaped = true
	var visible_radius := _visible_radius()
	var half := config.enclosure_marker_size * 0.5
	var edge := radius - config.enclosure_marker_size - 3.0
	var free := enclosures.free_refuges()
	for enclosure in enclosures.get_all():
		var occupant := enclosure.occupant as Animal
		var has_animal := occupant != null and is_instance_valid(occupant) and not enclosure.is_destroyed
		var is_free_refuge := any_escaped and free.has(enclosure)
		if not has_animal and not enclosure.is_destroyed and not is_free_refuge:
			continue
		var point := _map_point(enclosure.global_position, center, radius, visible_radius)
		if point.distance_to(center) > edge:
			if not has_animal or not config.pin_animals_to_edge:
				continue
			point = center + (point - center).normalized() * edge
		var rect := Rect2(point - Vector2(half, half), Vector2(half, half) * 2.0)
		if is_free_refuge:
			draw_rect(rect, config.refuge_marker_color, false, 2.0)
		elif enclosure.is_destroyed:
			draw_rect(rect, config.destroyed_enclosure_color)
		else:
			draw_rect(rect.grow(1.5), Color(0.08, 0.08, 0.08, 0.9))
			draw_rect(rect, _animal_color(occupant))


func _draw_warehouses(center: Vector2, radius: float) -> void:
	var visible_radius := _visible_radius()
	for warehouse in warehouses:
		if not is_instance_valid(warehouse):
			continue
		var point := _map_point(warehouse.global_position, center, radius, visible_radius)
		if point.distance_to(center) > radius - config.warehouse_marker_radius:
			continue
		draw_circle(point, config.warehouse_marker_radius, Color(0.04, 0.1, 0.04, 0.95))
		draw_circle(point, config.warehouse_marker_radius - 1.5, config.warehouse_marker_color)


func _visible_radius() -> float:
	if get_parent() is Minimap and (get_parent() as Minimap).is_far_zoom():
		return config.far_radius
	return config.near_radius


func _map_point(
	world_position: Vector3,
	center: Vector2,
	radius: float,
	visible_radius: float
) -> Vector2:
	var offset := world_position - player.global_position
	offset.y = 0.0
	if config.rotate_map_with_player:
		offset = offset.rotated(Vector3.UP, -player.global_rotation.y)
	return center + Vector2(offset.x, offset.z) / visible_radius * radius


func _draw_player(center: Vector2, heading: float) -> void:
	var points := PackedVector2Array([
		Vector2(0.0, -12.0), Vector2(7.0, 7.0), Vector2(0.0, 4.0), Vector2(-7.0, 7.0),
	])
	for index in points.size():
		points[index] = center + points[index].rotated(heading)
	draw_colored_polygon(points, config.player_color)
	draw_circle(center, 2.0, Color(0.12, 0.12, 0.12, 1.0))


func _draw_north(center: Vector2, radius: float, angle: float) -> void:
	var label_position := center + _direction(angle) * (radius - 17.0)
	draw_string(ThemeDB.fallback_font, label_position + Vector2(0.0, 5.0), "N",
		HORIZONTAL_ALIGNMENT_CENTER, 24.0, 14, config.north_color)


func _direction(angle: float) -> Vector2:
	return Vector2(sin(angle), -cos(angle))
