extends Node

## Holds the list of things you're allowed to drag into the room and smash.
## Placeholder geometry is procedural (plain primitives, no imported meshes)
## so there is nothing to license or credit yet -- see CREDITS.md. Swap in
## real models later by giving them a mesh_type of your choosing or by
## extending Destructible.gd to load a PackedScene per item instead.

var base_items: Array[ItemDef] = []
var custom_items: Array[ItemDef] = []

var _custom_counter := 0

func _ready() -> void:
	_build_base_items()

func all_items() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	out.append_array(base_items)
	out.append_array(custom_items)
	return out

func register_custom_image_item(texture: Texture2D, display_name: String) -> ItemDef:
	_custom_counter += 1
	var def := ItemDef.create(
		"custom_%d" % _custom_counter,
		display_name,
		ItemDef.MeshType.PLANE,
		Vector3(0.8, 0.8, 0.05),
		Color(1, 1, 1),
		70.0,
		3.0,
		0.15,
		0.8,
		texture
	)
	custom_items.append(def)
	return def

func _build_base_items() -> void:
	base_items = [
		ItemDef.create("crate", "Wooden Crate", ItemDef.MeshType.BOX,
			Vector3(0.6, 0.6, 0.6), Color(0.55, 0.38, 0.22), 140.0, 8.0, 0.15, 0.9),
		ItemDef.create("cardboard_box", "Cardboard Box", ItemDef.MeshType.BOX,
			Vector3(0.5, 0.5, 0.5), Color(0.76, 0.64, 0.45), 60.0, 2.0, 0.05, 0.9),
		ItemDef.create("vase", "Ceramic Vase", ItemDef.MeshType.CYLINDER,
			Vector3(0.28, 0.5, 0.28), Color(0.85, 0.85, 0.9), 40.0, 3.0, 0.05, 0.4),
		ItemDef.create("wine_glass", "Wine Glass", ItemDef.MeshType.CYLINDER,
			Vector3(0.14, 0.28, 0.14), Color(0.8, 0.9, 0.95), 15.0, 0.4, 0.02, 0.3),
		ItemDef.create("plate_stack", "Stack of Plates", ItemDef.MeshType.CYLINDER,
			Vector3(0.3, 0.22, 0.3), Color(0.95, 0.95, 0.92), 30.0, 2.5, 0.05, 0.5),
		ItemDef.create("old_tv", "Old CRT TV", ItemDef.MeshType.BOX,
			Vector3(0.7, 0.6, 0.65), Color(0.15, 0.15, 0.17), 220.0, 22.0, 0.1, 0.7),
		ItemDef.create("monitor", "Computer Monitor", ItemDef.MeshType.BOX,
			Vector3(0.55, 0.4, 0.2), Color(0.1, 0.1, 0.12), 90.0, 6.0, 0.1, 0.6),
		ItemDef.create("chair", "Wooden Chair", ItemDef.MeshType.BOX,
			Vector3(0.5, 0.9, 0.5), Color(0.45, 0.3, 0.18), 180.0, 9.0, 0.1, 0.8),
		ItemDef.create("watermelon", "Watermelon", ItemDef.MeshType.SPHERE,
			Vector3(0.4, 0.4, 0.4), Color(0.2, 0.55, 0.25), 50.0, 4.0, 0.3, 0.5),
		ItemDef.create("pumpkin", "Pumpkin", ItemDef.MeshType.SPHERE,
			Vector3(0.42, 0.36, 0.42), Color(0.85, 0.45, 0.1), 70.0, 5.0, 0.25, 0.5),
		ItemDef.create("trophy", "Participation Trophy", ItemDef.MeshType.CYLINDER,
			Vector3(0.2, 0.5, 0.2), Color(0.85, 0.7, 0.2), 90.0, 3.0, 0.1, 0.6),
		ItemDef.create("guitar", "Acoustic Guitar", ItemDef.MeshType.BOX,
			Vector3(0.45, 1.0, 0.15), Color(0.6, 0.4, 0.15), 100.0, 4.0, 0.1, 0.7),
		ItemDef.create("pinata", "Piñata", ItemDef.MeshType.SPHERE,
			Vector3(0.45, 0.45, 0.45), Color(0.9, 0.2, 0.4), 45.0, 2.0, 0.2, 0.6),
		ItemDef.create("filing_cabinet", "Filing Cabinet", ItemDef.MeshType.BOX,
			Vector3(0.5, 1.2, 0.6), Color(0.5, 0.5, 0.55), 260.0, 35.0, 0.05, 0.9),
		ItemDef.create("traffic_cone", "Traffic Cone", ItemDef.MeshType.CYLINDER,
			Vector3(0.35, 0.6, 0.35), Color(0.95, 0.42, 0.05), 40.0, 2.5, 0.3, 0.7),
		ItemDef.create("bowling_pin", "Bowling Pin", ItemDef.MeshType.CYLINDER,
			Vector3(0.22, 0.55, 0.22), Color(0.96, 0.94, 0.88), 35.0, 1.5, 0.35, 0.6),
		ItemDef.create("book_stack", "Stack of Books", ItemDef.MeshType.BOX,
			Vector3(0.32, 0.32, 0.24), Color(0.55, 0.25, 0.2), 45.0, 3.0, 0.1, 0.85),
		ItemDef.create("desk_lamp", "Desk Lamp", ItemDef.MeshType.BOX,
			Vector3(0.3, 0.5, 0.28), Color(0.18, 0.18, 0.2), 30.0, 2.0, 0.2, 0.6),
		ItemDef.create("glass_bottle", "Glass Bottle", ItemDef.MeshType.CYLINDER,
			Vector3(0.14, 0.45, 0.14), Color(0.22, 0.42, 0.28), 14.0, 0.8, 0.15, 0.4),
		ItemDef.create("mug", "Ceramic Mug", ItemDef.MeshType.CYLINDER,
			Vector3(0.24, 0.24, 0.24), Color(0.92, 0.9, 0.85), 22.0, 1.0, 0.15, 0.6),
		ItemDef.create("piggy_bank", "Piggy Bank", ItemDef.MeshType.SPHERE,
			Vector3(0.4, 0.32, 0.42), Color(0.95, 0.6, 0.7), 55.0, 3.0, 0.25, 0.7),
		ItemDef.create("toaster", "Toaster", ItemDef.MeshType.BOX,
			Vector3(0.35, 0.28, 0.22), Color(0.76, 0.76, 0.8), 60.0, 3.0, 0.1, 0.6),
		ItemDef.create("boombox", "Boombox", ItemDef.MeshType.BOX,
			Vector3(0.55, 0.32, 0.2), Color(0.16, 0.16, 0.18), 70.0, 7.0, 0.15, 0.7),
		ItemDef.create("gumball_machine", "Gumball Machine", ItemDef.MeshType.CYLINDER,
			Vector3(0.3, 0.55, 0.3), Color(0.85, 0.2, 0.18), 25.0, 4.0, 0.1, 0.5),
	]
