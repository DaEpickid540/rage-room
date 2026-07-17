extends Node3D

## Wires the HUD's spawn/reset requests to the actual scene tree. Kept
## deliberately thin -- Room owns the physical space, Player owns movement
## and tools, HUD owns the UI, this just connects the signal bus between them.

const DESTRUCTIBLE_SCENE := preload("res://scenes/objects/Destructible.tscn")

## Curated rather than "every item in the database" -- enough variety to
## cover the spec's TV/vase/chair/box/bottle/computer sweep without packing
## the floor so tight that walking (or swinging a sledgehammer) is awkward.
const INITIAL_SCATTER_IDS := [
	"old_tv", "vase", "chair", "crate", "cardboard_box", "glass_bottle",
	"monitor", "wine_glass", "plate_stack", "trophy", "guitar", "mug",
	"toaster", "watermelon",
]

@onready var room: Node3D = $Room

func _ready() -> void:
	Events.spawn_item_requested.connect(_on_spawn_item_requested)
	Events.reset_room_requested.connect(_on_reset_room_requested)
	_scatter_initial_objects()

func _scatter_initial_objects() -> void:
	var defs_by_id: Dictionary = {}
	for def in Items.all_items():
		defs_by_id[def.id] = def
	for item_id in INITIAL_SCATTER_IDS:
		var def: ItemDef = defs_by_id.get(item_id)
		if def:
			_spawn_object(def, room.scatter_position(randf_range(0.4, 1.1)))

func _on_spawn_item_requested(def: ItemDef) -> void:
	_spawn_object(def, room.room_center_above_floor())

func _spawn_object(def: ItemDef, spawn_position: Vector3) -> void:
	var obj: Destructible = DESTRUCTIBLE_SCENE.instantiate()
	room.spawned_objects.add_child(obj)
	obj.global_position = spawn_position
	obj.setup(def)
	obj.destroyed.connect(_on_object_destroyed)
	Sfx.play_spawn(obj.global_position)

func _on_object_destroyed(item_id: String) -> void:
	Events.item_destroyed.emit(item_id)

func _on_reset_room_requested() -> void:
	room.clear_spawned()
