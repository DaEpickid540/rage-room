class_name Destructible
extends RigidBody3D

## A physics prop that can be hit, set on fire, or blown up. Geometry,
## collision shape and material are all built at runtime from an ItemDef so
## no imported meshes are required (see CREDITS.md).

signal destroyed(item_id: String)

const DEBRIS_SCENE := preload("res://scenes/objects/DebrisChunk.tscn")
const DEBRIS_COUNT_MIN := 4
const DEBRIS_COUNT_MAX := 7
const BURN_TICK_INTERVAL := 0.5
const BURN_DAMAGE_PER_TICK := 6.0
const BURN_CHAR_RATE := 0.18

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision
@onready var fire_particles: GPUParticles3D = $FireParticles

var item_id: String = ""
var max_health: float = 100.0
var health: float = 100.0
var is_burning: bool = false

var _material: StandardMaterial3D
var _burn_timer: Timer

func _ready() -> void:
	fire_particles.emitting = false
	fire_particles.amount = 20
	fire_particles.lifetime = 0.55
	fire_particles.one_shot = false
	fire_particles.draw_pass_1 = QuadMesh.new()
	(fire_particles.draw_pass_1 as QuadMesh).size = Vector2(0.15, 0.15)

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 30.0
	pm.gravity = Vector3(0, 0.6, 0)
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	pm.color = Color(1.0, 0.45, 0.1)
	fire_particles.process_material = pm

func setup(def: ItemDef) -> void:
	item_id = def.id
	max_health = def.health
	health = def.health
	mass = def.mass

	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = def.friction
	phys_mat.bounce = def.bounce
	physics_material_override = phys_mat

	_material = StandardMaterial3D.new()
	_material.roughness = 0.7
	if def.custom_texture:
		_material.albedo_texture = def.custom_texture
		_material.albedo_color = Color(1, 1, 1)
	else:
		_material.albedo_color = def.color

	var half := def.size * 0.5
	match def.mesh_type:
		ItemDef.MeshType.CYLINDER:
			var cyl := CylinderMesh.new()
			cyl.top_radius = half.x
			cyl.bottom_radius = half.x
			cyl.height = def.size.y
			mesh_instance.mesh = cyl
			var cshape := CylinderShape3D.new()
			cshape.radius = half.x
			cshape.height = def.size.y
			collision_shape.shape = cshape
		ItemDef.MeshType.SPHERE:
			var sph := SphereMesh.new()
			sph.radius = half.x
			sph.height = def.size.x
			mesh_instance.mesh = sph
			var sshape := SphereShape3D.new()
			sshape.radius = half.x
			collision_shape.shape = sshape
		_: # BOX and PLANE both use a box shape; PLANE is just a thin box
			var box := BoxMesh.new()
			box.size = def.size
			mesh_instance.mesh = box
			var bshape := BoxShape3D.new()
			bshape.size = def.size
			collision_shape.shape = bshape

	mesh_instance.set_surface_override_material(0, _material)

## impulse is applied at the object's center of mass unless world_point is given.
func apply_hit(damage: float, impulse: Vector3, world_point: Vector3 = Vector3.ZERO, has_point: bool = false) -> void:
	if not is_inside_tree() or health <= 0.0:
		return
	health -= damage
	if impulse.length_squared() > 0.0001:
		if has_point:
			apply_impulse(impulse, world_point - global_position)
		else:
			apply_central_impulse(impulse)
	if health <= 0.0:
		_destroy()

func ignite() -> void:
	if is_burning or health <= 0.0:
		return
	is_burning = true
	fire_particles.emitting = true
	_burn_timer = Timer.new()
	_burn_timer.wait_time = BURN_TICK_INTERVAL
	_burn_timer.autostart = true
	_burn_timer.timeout.connect(_on_burn_tick)
	add_child(_burn_timer)

func _on_burn_tick() -> void:
	if _material:
		_material.albedo_color = _material.albedo_color.lerp(Color(0.05, 0.05, 0.05), BURN_CHAR_RATE)
	apply_hit(BURN_DAMAGE_PER_TICK, Vector3.ZERO)

func _destroy() -> void:
	if _burn_timer:
		_burn_timer.stop()
	_spawn_debris()
	destroyed.emit(item_id)
	queue_free()

func _spawn_debris() -> void:
	var parent := get_parent()
	if not parent:
		return
	var debris_color := _material.albedo_color if _material else Color(0.6, 0.6, 0.6)
	var count := randi_range(DEBRIS_COUNT_MIN, DEBRIS_COUNT_MAX)
	for i in range(count):
		var chunk := DEBRIS_SCENE.instantiate()
		parent.add_child(chunk)
		chunk.global_position = global_position + Vector3(
			randf_range(-0.15, 0.15),
			randf_range(0.0, 0.2),
			randf_range(-0.15, 0.15)
		)
		chunk.setup(debris_color)
		chunk.apply_impulse(Vector3(
			randf_range(-1.5, 1.5),
			randf_range(1.5, 3.5),
			randf_range(-1.5, 1.5)
		) * (mass * 0.3 + 0.5))
