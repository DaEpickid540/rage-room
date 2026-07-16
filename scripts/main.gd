extends Node3D

# Main scene controller - procedurally builds the room and spawns all objects
const ROOM_WIDTH := 10.0
const ROOM_DEPTH := 12.0
const ROOM_HEIGHT := 4.0

var breakable_scene := preload("res://scenes/props/breakable_object.tscn")
var hud_script := preload("res://scripts/ui/hud.gd")
var pause_script := preload("res://scripts/ui/pause_menu.gd")

@onready var hud_layer: CanvasLayer = $HUD
@onready var pause_layer: CanvasLayer = $PauseMenu
@onready var player: CharacterBody3D = $Player

func _ready() -> void:
	_build_room()
	_spawn_props()
	_setup_ui()
	_setup_environment()

func _build_room() -> void:
	# Floor
	_make_panel(
		Vector3(ROOM_WIDTH, 0.2, ROOM_DEPTH),
		Vector3(0, -0.1, 0),
		Color(0.35, 0.32, 0.28),  # concrete grey-brown
		true
	)
	# Ceiling
	_make_panel(
		Vector3(ROOM_WIDTH, 0.2, ROOM_DEPTH),
		Vector3(0, ROOM_HEIGHT + 0.1, 0),
		Color(0.45, 0.45, 0.48),
		false
	)
	# Back wall (Z-)
	_make_panel(
		Vector3(ROOM_WIDTH, ROOM_HEIGHT, 0.3),
		Vector3(0, ROOM_HEIGHT / 2.0, -ROOM_DEPTH / 2.0),
		Color(0.52, 0.48, 0.44),
		false
	)
	# Front wall (Z+)
	_make_panel(
		Vector3(ROOM_WIDTH, ROOM_HEIGHT, 0.3),
		Vector3(0, ROOM_HEIGHT / 2.0, ROOM_DEPTH / 2.0),
		Color(0.50, 0.46, 0.42),
		false
	)
	# Left wall (X-)
	_make_panel(
		Vector3(0.3, ROOM_HEIGHT, ROOM_DEPTH),
		Vector3(-ROOM_WIDTH / 2.0, ROOM_HEIGHT / 2.0, 0),
		Color(0.48, 0.44, 0.40),
		false
	)
	# Right wall (X+) - has brick pattern via tiling
	_make_panel(
		Vector3(0.3, ROOM_HEIGHT, ROOM_DEPTH),
		Vector3(ROOM_WIDTH / 2.0, ROOM_HEIGHT / 2.0, 0),
		Color(0.55, 0.40, 0.35),  # brick red
		false
	)

func _make_panel(size: Vector3, pos: Vector3, col: Color, is_floor: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.global_position = pos
	body.collision_layer = 1

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	body.add_child(mesh_inst)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mat.metallic = 0.05
	if is_floor:
		mat.uv1_scale = Vector3(4, 4, 4)
	mesh_inst.material_override = mat

	var col_shape := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col_shape.shape = shape
	body.add_child(col_shape)
	return body

func _spawn_props() -> void:
	var props: Array = [
		# [type, pos, scale]
		{"type": "tv",       "pos": Vector3(-3.5, 0.55, -4.5), "scale": Vector3(1, 1, 1)},
		{"type": "monitor",  "pos": Vector3(1.5,  0.75, -4.5), "scale": Vector3(0.8, 0.8, 0.8)},
		{"type": "printer",  "pos": Vector3(-1.0, 0.45, -4.5), "scale": Vector3(0.9, 0.9, 0.9)},
		{"type": "vase",     "pos": Vector3(3.5,  0.4,  -3.0), "scale": Vector3(0.7, 0.7, 0.7)},
		{"type": "box",      "pos": Vector3(-3.0, 0.4,   1.0), "scale": Vector3(1, 1, 1)},
		{"type": "box",      "pos": Vector3(-3.0, 1.2,   1.0), "scale": Vector3(0.9, 0.9, 0.9)},
		{"type": "box",      "pos": Vector3( 3.0, 0.4,   2.0), "scale": Vector3(1.1, 1.1, 1.1)},
		{"type": "chair",    "pos": Vector3( 2.0, 0.5,   0.5), "scale": Vector3(1, 1, 1)},
		{"type": "bottle",   "pos": Vector3( 0.5, 0.25, -2.0), "scale": Vector3(0.5, 0.5, 0.5)},
		{"type": "bottle",   "pos": Vector3( 0.8, 0.25, -2.2), "scale": Vector3(0.5, 0.5, 0.5)},
		{"type": "bottle",   "pos": Vector3( 0.3, 0.25, -1.8), "scale": Vector3(0.5, 0.5, 0.5)},
		{"type": "canvas",   "pos": Vector3(-4.85, 1.8,  0.0), "scale": Vector3(1, 1, 1)},
	]
	for p in props:
		var obj: RigidBody3D = breakable_scene.instantiate()
		add_child(obj)
		obj.global_position = p["pos"]
		obj.scale = p["scale"]
		obj.set_object_type(p["type"])

func _setup_ui() -> void:
	# HUD
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_script(hud_script)
	hud_layer.add_child(hud)

	# Pause menu
	var pm := Control.new()
	pm.set_anchors_preset(Control.PRESET_FULL_RECT)
	pm.set_script(pause_script)
	pm.name = "PauseMenuControl"
	pause_layer.add_child(pm)

	# Connect player to pause layer
	if player.has_method("set_pause_layer"):
		player.set_pause_layer(pause_layer)

func _setup_environment() -> void:
	var world_env := $WorldEnvironment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.07, 0.07)
	env.ambient_light_color = Color(0.3, 0.28, 0.26)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_density = 0.02
	env.fog_light_color = Color(0.1, 0.09, 0.08)
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.1
	world_env.environment = env
