extends SceneTree
## Finds the walkable edges where the player can fall off the map. Flood-fills the
## ground from PlayerSpawn on a grid; a step is walkable when the floor height changes
## little and nothing blocks a chest-height ray. Reachable cells next to a drop (no
## floor, or floor far below) are reported, grouped into gaps.
##   godot --headless --path . -s tools/find_fall_gaps.gd

const LEVEL_PATH := "res://scenes/levels/zoo_level.tscn"
const CELL := 1.0
const MAX_STEP := 0.6
const DROP := 3.0
const EXTENT := 160.0

var _space: PhysicsDirectSpaceState3D
var _floor := {}  # Vector2i -> float (NAN = no floor)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	root.add_child(level)
	await physics_frame
	await physics_frame
	_space = level.get_world_3d().direct_space_state
	var spawn: Vector3 = (level.get_node("Markers/PlayerSpawn") as Marker3D).global_position
	var start := Vector2i(roundi(spawn.x / CELL), roundi(spawn.z / CELL))
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var edges: Array[Vector3] = []
	var voids: Array[bool] = []
	var void_dirs: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var y := _floor_at(cell, NAN)
		var is_edge := false
		var is_void := false
		var void_dir := Vector2i.ZERO
		for d in dirs:
			var next := cell + d
			if absf(next.x * CELL) > EXTENT or absf(next.y * CELL) > EXTENT:
				continue
			if _blocked(cell, next, y):
				continue
			var ny := _floor_at(next, y)
			if is_nan(ny) or ny < y - DROP:
				is_edge = true
				if is_nan(ny) or ny < -5.0:
					is_void = true
					void_dir = d
				continue
			if absf(ny - y) > MAX_STEP:
				continue
			if not visited.has(next):
				visited[next] = true
				queue.append(next)
		if is_edge:
			edges.append(Vector3(cell.x * CELL, y, cell.y * CELL))
			voids.append(is_void)
			void_dirs.append(void_dir)
	print("[gaps] reachable cells: %d, edge cells: %d" % [visited.size(), edges.size()])
	var image := Image.create(int(EXTENT * 2 / CELL) + 1, int(EXTENT * 2 / CELL) + 1, false, Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	for cell: Vector2i in visited.keys():
		var shade := clampf(0.25 + _floor_at(cell, NAN) / 12.0, 0.2, 0.9)
		image.set_pixel(cell.x + int(EXTENT / CELL), cell.y + int(EXTENT / CELL), Color(shade, shade, shade))
	for i in edges.size():
		var e := edges[i]
		print("%s %.1f %.2f %.1f %s" % ["VOID" if voids[i] else "DROP", e.x, e.y, e.z, void_dirs[i]])
		image.set_pixel(int(e.x / CELL + EXTENT / CELL), int(e.z / CELL + EXTENT / CELL),
			Color.RED if voids[i] else Color.YELLOW)
	var spawn_px := start + Vector2i(int(EXTENT / CELL), int(EXTENT / CELL))
	image.set_pixel(spawn_px.x, spawn_px.y, Color.GREEN)
	image.resize(image.get_width() * 3, image.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var out := OS.get_environment("GAPS_PNG")
	if out != "":
		image.save_png(out)
	quit()


## Highest floor at `cell` that is not above `ref` + 2 m (ignores roofs and canopies).
func _floor_at(cell: Vector2i, ref: float) -> float:
	var key := cell
	if _floor.has(key) and is_nan(ref):
		return _floor[key]
	var top := 40.0 if is_nan(ref) else ref + 2.0
	var p := Vector3(cell.x * CELL, top, cell.y * CELL)
	var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * (top + 60.0)))
	var y: float = NAN if hit.is_empty() else (hit.position as Vector3).y
	if is_nan(ref):
		_floor[key] = y
	return y


## A step is blocked when a player-sized sphere can neither walk through (knee and
## chest height) nor jump over it (body lifted by the jump height).
func _blocked(a: Vector2i, b: Vector2i, y: float) -> bool:
	return _sweep_hits(a, b, y, [0.7, 1.3]) and _sweep_hits(a, b, y, [1.4, 2.0, 2.6])


func _sweep_hits(a: Vector2i, b: Vector2i, y: float, heights: Array) -> bool:
	var sphere := SphereShape3D.new()
	sphere.radius = 0.35
	for h: float in heights:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = sphere
		query.transform = Transform3D(Basis(), Vector3(a.x * CELL, y + h, a.y * CELL))
		query.motion = Vector3((b.x - a.x) * CELL, 0.0, (b.y - a.y) * CELL)
		if _space.cast_motion(query)[0] < 1.0:
			return true
	return false
