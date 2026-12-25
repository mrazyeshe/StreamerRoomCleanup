extends StaticBody3D
## Один предмет мусора, который можно подобрать.

var type_id: String = ""
var item_name: String = ""
var value: int = 1
var slots: int = 1
var xp_reward: int = 1
var secret: bool = false
var laundry: bool = false
var collected: bool = false


func setup(mesh_instance: MeshInstance3D, extent: Vector3, center: Vector3) -> void:
	add_child(mesh_instance)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = extent
	cs.shape = sh
	cs.position = center
	add_child(cs)
	collision_layer = 2
	collision_mask = 0
	set_meta("kind", "trash")
	add_to_group("trash")


func collect(target_pos: Vector3) -> void:
	collected = true
	collision_layer = 0
	remove_from_group("trash")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", target_pos, 0.18)
	tw.tween_property(self, "scale", Vector3.ONE * 0.1, 0.18)
	tw.chain().tween_callback(queue_free)
