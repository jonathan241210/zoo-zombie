class_name ZooLevel
extends Node3D
## Level root: exposes spawn markers and map nodes to gameplay systems so they never
## hardcode positions. Marker positions were derived from the Blender map
## (Blender (x, y, z) -> Godot (x, z, -y)), see plan 001 §1.3.

@onready var player_spawn: Marker3D = $Markers/PlayerSpawn
@onready var map: Node3D = $NavigationRegion3D/ZooMap
@onready var _environment: Environment = ($WorldEnvironment as WorldEnvironment).environment
@onready var _sun: DirectionalLight3D = $Sun

## Per effects level (spec 002 RF-76): sun shadow distance (m), ambient occlusion,
## glow and grass tufts.
const EFFECTS := {
	"low": {"shadow_distance": 50.0, "ssao": false, "glow": false, "grass": false},
	"medium": {"shadow_distance": 80.0, "ssao": false, "glow": true, "grass": true},
	"high": {"shadow_distance": 120.0, "ssao": true, "glow": true, "grass": true},
}


func get_food_crate_spawns() -> Array[Marker3D]:
	var result: Array[Marker3D] = []
	var root := get_node_or_null("Markers/FoodCrateSpawns")
	if root != null:
		_collect_markers(root, result)
	return result


func get_food_warehouse_markers() -> Array[Marker3D]:
	return _markers_in("Markers/FoodWarehouses")


func get_food_pile_markers() -> Array[Marker3D]:
	return _markers_in("Markers/FoodCrateSpawns")


## Candidate points for map ammo crates, in non-obvious spots (RF-58, RF-59).
func get_ammo_spawns() -> Array[Marker3D]:
	return _markers_in("Markers/AmmoSpawns")


func get_zombie_spawns() -> Array[Marker3D]:
	return _markers_in("Markers/ZombieSpawns")


## Feeder position authored for an enclosure (Markers/Enclosures/<name>/FeederAnchor).
func get_feeder_anchor(enclosure_name: String) -> Marker3D:
	return get_node_or_null("Markers/Enclosures/%s/FeederAnchor" % enclosure_name) as Marker3D


## Returns the map mesh node for an enclosure (e.g. "REC_ESTANQUE_1"), or null.
func find_map_node(node_name: String) -> Node3D:
	return map.find_child(node_name, true, false) as Node3D


func _markers_in(path: String) -> Array[Marker3D]:
	var result: Array[Marker3D] = []
	var parent := get_node_or_null(path)
	if parent == null:
		return result
	for child in parent.get_children():
		if child is Marker3D:
			result.append(child)
	return result


func _collect_markers(parent: Node, result: Array[Marker3D]) -> void:
	for child in parent.get_children():
		if child is Marker3D and child.get_child_count() == 0:
			result.append(child as Marker3D)
		_collect_markers(child, result)


func _ready() -> void:
	_restore_vegetation()
	_build_fall_blockers()
	_apply_graphics_settings()
	SettingsManager.setting_changed.connect(func(section: String, key: String, _value: Variant) -> void:
		if section == "graphics" and key in ["effects_quality", "brightness"]:
			_apply_graphics_settings())
	# Visual layer 2 is reserved for the static zoo map so the minimap viewport can
	# render the environment without drawing moving actors a second time.
	for visual: VisualInstance3D in map.find_children("*", "VisualInstance3D", true, false):
		visual.layers = 1 << 1
	if map is VisualInstance3D:
		(map as VisualInstance3D).layers = 1 << 1


func _apply_graphics_settings() -> void:
	var level: String = str(SettingsManager.get_value("graphics", "effects_quality"))
	var effects: Dictionary = EFFECTS.get(level, EFFECTS["medium"])
	_sun.directional_shadow_max_distance = effects["shadow_distance"]
	_environment.ssao_enabled = effects["ssao"]
	_environment.glow_enabled = effects["glow"]
	_environment.glow_intensity = 0.4
	_environment.glow_bloom = 0.0
	for grass: MultiMeshInstance3D in map.find_children("MM_PASTO*", "MultiMeshInstance3D", true, false):
		grass.visible = effects["grass"]
	_environment.adjustment_enabled = true
	_environment.adjustment_brightness = clampf(float(SettingsManager.get_value("graphics", "brightness")), 0.5, 1.5)


## Closes the map-edge openings with trees and invisible walls (RF-114).
func _build_fall_blockers() -> void:
	var trees: Array[Mesh] = _vegetation_meshes("MM_ARBOL_Conifera")
	var bushes: Array[Mesh] = _vegetation_meshes("MM_ARBUSTO")
	for blocker: FallBlocker in find_children("*", "FallBlocker", true, false):
		blocker.build(trees, bushes, 1 << 1)


func _vegetation_meshes(prefix: String) -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	for node: MultiMeshInstance3D in map.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
		if node.multimesh != null and node.multimesh.mesh != null:
			meshes.append(node.multimesh.mesh)
	return meshes


## Re-applies vegetation instance transforms saved as metadata by the map post-import
## script; a headless import leaves the MultiMesh buffers empty (all trees invisible).
func _restore_vegetation() -> void:
	for node: MultiMeshInstance3D in map.find_children("*", "MultiMeshInstance3D", true, false):
		if node.multimesh == null or not node.has_meta(&"instance_transforms"):
			continue
		var transforms: Array = node.get_meta(&"instance_transforms")
		var multimesh := node.multimesh
		if multimesh.instance_count != transforms.size():
			multimesh.instance_count = transforms.size()
		for i in transforms.size():
			multimesh.set_instance_transform(i, transforms[i])
