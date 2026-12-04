extends Node2D
class_name LevelMap

@export var cpu_position: Vector2 = Vector2(959, 169)

@onready var paths_container: Node2D = $Paths
@onready var slots_container: Node2D = $Slots
@onready var cpu: BaseCPU = get_node_or_null("BaseCPU")

func get_cpu() -> BaseCPU:
	if is_instance_valid(cpu):
		return cpu
	return get_node_or_null("BaseCPU") as BaseCPU

func get_cpu_position() -> Vector2:
	var c = get_cpu()
	if c:
		return c.position
	return cpu_position

func get_paths() -> Array[Path2D]:
	var result: Array[Path2D] = []
	var container = paths_container if paths_container else get_node_or_null("Paths")
	if container:
		for child in container.get_children():
			if child is Path2D:
				result.append(child)
	return result

func get_slots() -> Array[TowerSlot]:
	var result: Array[TowerSlot] = []
	var container = slots_container if slots_container else get_node_or_null("Slots")
	if container:
		for child in container.get_children():
			if child is TowerSlot:
				result.append(child)
	return result
