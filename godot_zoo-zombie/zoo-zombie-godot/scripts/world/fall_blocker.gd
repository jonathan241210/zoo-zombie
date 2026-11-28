class_name FallBlocker
extends Marker3D
## Closes an opening in the map edge where the player could walk or jump into the void
## (spec 001 RF-114). Builds a row of trees along the local X axis plus an invisible
## wall, centred on this marker, that is taller than the player can jump. Placed by
## hand in zoo_level.tscn from the openings found by tools/find_fall_gaps.gd.

const WORLD_LAYER := 1

## Length of the opening to close, along the local X axis (metres).
@export var width: float = 5.0
@export var wall_height: float = 4.0
@export var wall_thickness: float = 0.8
@export var tree_spacing: float = 2.2
## Small bushes instead of trees (for raised walkways, where trees would look odd).
@export var use_bushes: bool = false


## Called by ZooLevel with meshes taken from the map vegetation.
func build(tree_meshes: Array[Mesh], bush_meshes: Array[Mesh], visual_layers: int) -> void:
	var body := StaticBody3D.new()
	body.name = "Wall"
	body.collision_layer = 1 << (WORLD_LAYER - 1)
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, wall_height, wall_thickness)
	shape.shape = box
	shape.position = Vector3(0.0, wall_height * 0.5, 0.0)
	body.add_child(shape)
	add_child(body)

	var meshes := bush_meshes if use_bushes else tree_meshes
	if meshes.is_empty():
		return
	# Deterministic variety: the same blocker always looks the same.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var count := maxi(ceili(width / tree_spacing) + 1, 2)
	for i in count:
		var tree := MeshInstance3D.new()
		tree.mesh = meshes[rng.randi() % meshes.size()]
		tree.layers = visual_layers
		var along := lerpf(-width * 0.5, width * 0.5, float(i) / float(count - 1))
		tree.position = Vector3(along, 0.0, rng.randf_range(-0.3, 0.3))
		tree.rotation.y = rng.randf() * TAU
		tree.scale = Vector3.ONE * rng.randf_range(0.8, 1.0)
		add_child(tree)
