extends Node3D
## Квартира: комната стримера + прихожая + санузел. Собирает общие списки пыли и мусора.

const StreamerRoomScript = preload("res://scripts/world/room_builder.gd")
const HallwayScript = preload("res://scripts/world/hallway_builder.gd")
const BathroomScript = preload("res://scripts/world/bathroom_builder.gd")

var sr
var hall
var bath
var dust_surfaces: Array = []
var trash_total: int = 0


func build(seed_value: int, trash_seed: int, density: float) -> void:
	sr = StreamerRoomScript.new()
	sr.name = "StreamerRoom"
	add_child(sr)
	sr.build(seed_value, trash_seed, density)
	hall = HallwayScript.new()
	hall.name = "Hallway"
	add_child(hall)
	hall.build(seed_value + 1, trash_seed + 11, density)
	bath = BathroomScript.new()
	bath.name = "Bathroom"
	add_child(bath)
	bath.build(seed_value + 2, trash_seed + 23, density)
	for b in [sr, hall, bath]:
		dust_surfaces.append_array(b.dust_surfaces)
		trash_total += b.trash_total


func apply_quality(q: int) -> void:
	for b in [sr, hall, bath]:
		b.apply_quality(q)
