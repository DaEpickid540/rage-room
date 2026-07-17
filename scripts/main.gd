extends Node3D

## Wires the HUD's spawn/reset requests to the actual scene tree. Kept
## deliberately thin -- Room owns the physical space, Player owns movement
## and tools, HUD owns the UI, this just connects the signal bus between them.

const DESTRUCTIBLE_SCENE := preload("res://scenes/objects/Destructible.tscn")

@onready var room: Node3D = $Room

func _ready() -> void:
	Events.spawn_item_requested.connect(_on_spawn_item_requested)
	Events.reset_room_requested.connect(_on_reset_room_requested)

func _on_spawn_item_requested(def: ItemDef) -> void:
	var obj: Destructible = DESTRUCTIBLE_SCENE.instantiate()
	room.spawned_objects.add_child(obj)
	obj.global_position = room.room_center_above_floor()
	obj.setup(def)
	obj.destroyed.connect(_on_object_destroyed)
	Sfx.play_spawn(obj.global_position)

func _on_object_destroyed(item_id: String) -> void:
	Events.item_destroyed.emit(item_id)

func _on_reset_room_requested() -> void:
	room.clear_spawned()
