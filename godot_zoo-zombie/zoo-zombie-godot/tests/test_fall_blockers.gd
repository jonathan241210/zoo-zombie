extends GutTest
## Map-edge openings are closed with trees and a wall (spec 001 RF-114, CA-28).
## tools/find_fall_gaps.gd is the full check (flood fill of the walkable ground).

const LEVEL := preload("res://scenes/levels/zoo_level.tscn")


func test_every_blocker_has_a_solid_wall_and_trees() -> void:
	var level: ZooLevel = LEVEL.instantiate()
	add_child_autofree(level)
	await wait_physics_frames(2)
	var blockers := level.find_children("*", "FallBlocker", true, false)
	assert_eq(blockers.size(), 4, "one per opening found by find_fall_gaps")
	for blocker: FallBlocker in blockers:
		var wall := blocker.get_node_or_null("Wall") as StaticBody3D
		assert_not_null(wall, blocker.name)
		var box := (wall.get_child(0) as CollisionShape3D).shape as BoxShape3D
		assert_gt(box.size.y, 3.0, "taller than the player can jump")
		var trees := blocker.find_children("*", "MeshInstance3D", false, false)
		assert_gte(trees.size(), 2, blocker.name)
		for tree: MeshInstance3D in trees:
			assert_not_null(tree.mesh)
