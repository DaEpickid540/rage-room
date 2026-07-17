extends Node3D

## Builds the whole playable space in code: a tiled floor, four white tiled
## walls, a ceiling, basic lighting, and the container node that spawned
## destructibles/debris get parked under. Nothing here needs imported art.

const ROOM_WIDTH := 12.0
const ROOM_DEPTH := 12.0
const WALL_HEIGHT := 4.0
const WALL_THICKNESS := 0.25

const FLOOR_TILE_COLOR := Color(0.62, 0.60, 0.56)
const FLOOR_GROUT_COLOR := Color(0.3, 0.29, 0.27)
const WALL_TILE_COLOR := Color(0.93, 0.93, 0.91)
const WALL_GROUT_COLOR := Color(0.72, 0.72, 0.7)

const DARK_TRANSITION_TIME := 0.6

var spawned_objects: Node3D
var spawned_debris: Node3D

var _environment: Environment
var _sun_light: DirectionalLight3D
var _fill_light: OmniLight3D
var _is_dark_mode := false
var _light_tween: Tween

func _ready() -> void:
	_build_lighting()
	_build_floor()
	_build_walls()
	_build_ceiling()
	_build_containers()
	Events.dark_mode_toggle_requested.connect(_on_dark_mode_toggle_requested)

func _on_dark_mode_toggle_requested() -> void:
	_is_dark_mode = not _is_dark_mode
	_apply_lighting_mode()
	Events.dark_mode_changed.emit(_is_dark_mode)

## Dims the room lights (rather than repainting the tiles) so fire, muzzle
## glow and explosions become the main light sources -- fits a "rage room at
## night" mood without needing a second set of materials.
func _apply_lighting_mode() -> void:
	if _light_tween:
		_light_tween.kill()
	_light_tween = create_tween()
	_light_tween.set_parallel(true)

	var bg_color := Color(0.008, 0.008, 0.012) if _is_dark_mode else Color(0.05, 0.05, 0.06)
	var ambient_color := Color(0.12, 0.12, 0.16) if _is_dark_mode else Color(0.75, 0.75, 0.8)
	var ambient_energy := 0.12 if _is_dark_mode else 0.9
	var sun_energy := 0.12 if _is_dark_mode else 1.1
	var fill_energy := 0.15 if _is_dark_mode else 2.0

	_light_tween.tween_property(_environment, "background_color", bg_color, DARK_TRANSITION_TIME)
	_light_tween.tween_property(_environment, "ambient_light_color", ambient_color, DARK_TRANSITION_TIME)
	_light_tween.tween_property(_environment, "ambient_light_energy", ambient_energy, DARK_TRANSITION_TIME)
	_light_tween.tween_property(_sun_light, "light_energy", sun_energy, DARK_TRANSITION_TIME)
	_light_tween.tween_property(_fill_light, "light_energy", fill_energy, DARK_TRANSITION_TIME)

func room_center_above_floor(height: float = 1.5) -> Vector3:
	var x := randf_range(-ROOM_WIDTH * 0.3, ROOM_WIDTH * 0.3)
	var z := randf_range(-ROOM_DEPTH * 0.3, ROOM_DEPTH * 0.3)
	return Vector3(x, height, z)

## Wider spread than room_center_above_floor(), for scattering furniture
## across the whole floor at level start rather than dropping everything
## near the middle. Keeps a wall margin so nothing spawns clipped into a wall.
func scatter_position(height: float = 0.6) -> Vector3:
	var margin := 1.3
	var x := randf_range(-ROOM_WIDTH * 0.5 + margin, ROOM_WIDTH * 0.5 - margin)
	var z := randf_range(-ROOM_DEPTH * 0.5 + margin, ROOM_DEPTH * 0.5 - margin)
	return Vector3(x, height, z)

func clear_spawned() -> void:
	for child in spawned_objects.get_children():
		child.queue_free()
	for child in spawned_debris.get_children():
		child.queue_free()

func _build_containers() -> void:
	spawned_objects = Node3D.new()
	spawned_objects.name = "SpawnedObjects"
	add_child(spawned_objects)

	spawned_debris = Node3D.new()
	spawned_debris.name = "SpawnedDebris"
	add_child(spawned_debris)

func _build_lighting() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color(0.05, 0.05, 0.06)
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	_environment.ambient_light_energy = 0.9
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var world_env := WorldEnvironment.new()
	world_env.environment = _environment
	add_child(world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-55, -35, 0)
	_sun_light.light_energy = 1.1
	_sun_light.shadow_enabled = true
	add_child(_sun_light)

	_fill_light = OmniLight3D.new()
	_fill_light.position = Vector3(0, WALL_HEIGHT - 0.3, 0)
	_fill_light.light_energy = 2.0
	_fill_light.omni_range = ROOM_WIDTH
	add_child(_fill_light)

func _make_tile_material(surface_size: Vector2, tile_size: float, tile_color: Color, grout_color: Color, grout_width: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tile.gdshader")
	mat.set_shader_parameter("surface_size", surface_size)
	mat.set_shader_parameter("tile_size", tile_size)
	mat.set_shader_parameter("tile_color", tile_color)
	mat.set_shader_parameter("grout_color", grout_color)
	mat.set_shader_parameter("grout_width", grout_width)
	return mat

func _build_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "Floor"
	add_child(body)

	var mesh := PlaneMesh.new()
	mesh.size = Vector2(ROOM_WIDTH, ROOM_DEPTH)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _make_tile_material(Vector2(ROOM_WIDTH, ROOM_DEPTH), 0.6, FLOOR_TILE_COLOR, FLOOR_GROUT_COLOR, 0.035)
	body.add_child(mi)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ROOM_WIDTH, 0.2, ROOM_DEPTH)
	shape.shape = box
	shape.position = Vector3(0, -0.1, 0)
	body.add_child(shape)

	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = 0.9
	phys_mat.bounce = 0.05
	body.physics_material_override = phys_mat

func _build_walls() -> void:
	var half_w := ROOM_WIDTH * 0.5
	var half_d := ROOM_DEPTH * 0.5
	var wall_center_y := WALL_HEIGHT * 0.5

	_build_wall("WallNorth", Vector3(0, wall_center_y, -half_d), Vector3(ROOM_WIDTH, WALL_HEIGHT, WALL_THICKNESS))
	_build_wall("WallSouth", Vector3(0, wall_center_y, half_d), Vector3(ROOM_WIDTH, WALL_HEIGHT, WALL_THICKNESS))
	_build_wall("WallEast", Vector3(half_w, wall_center_y, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, ROOM_DEPTH))
	_build_wall("WallWest", Vector3(-half_w, wall_center_y, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, ROOM_DEPTH))

func _build_wall(node_name: String, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	add_child(body)

	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var surface_size := Vector2(size.x, size.y) if size.z <= size.x else Vector2(size.z, size.y)
	mi.material_override = _make_tile_material(surface_size, 0.4, WALL_TILE_COLOR, WALL_GROUT_COLOR, 0.05)
	body.add_child(mi)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)

func _build_ceiling() -> void:
	var body := StaticBody3D.new()
	body.name = "Ceiling"
	body.position = Vector3(0, WALL_HEIGHT + 0.1, 0)
	add_child(body)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(ROOM_WIDTH, 0.2, ROOM_DEPTH)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _make_tile_material(Vector2(ROOM_WIDTH, ROOM_DEPTH), 0.6, WALL_TILE_COLOR, WALL_GROUT_COLOR, 0.05)
	body.add_child(mi)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ROOM_WIDTH, 0.2, ROOM_DEPTH)
	shape.shape = box
	body.add_child(shape)
