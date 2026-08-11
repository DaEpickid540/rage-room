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
	obj.debris_parent = room.spawned_debris
	room.spawned_objects.add_child(obj)
	# Drop height comes from the prop's own bounds -- a 1.6m bookshelf and a
	# wine glass can't share one fixed spawn height.
	obj.global_position = room.room_center_above_floor(def.spawn_height())
	obj.setup(def)

func _on_reset_room_requested() -> void:
	room.clear_spawned()
