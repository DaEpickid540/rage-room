class_name DebrisChunk
extends RigidBody3D

## One physics fragment spawned when a Destructible breaks. Its geometry is
## generated per chunk by DebrisMesh, so no two are alike. Fades out and frees
## itself after a few seconds so the room doesn't silt up with rubble.

const LIFETIME := 7.0
const FADE_TIME := 1.5
## Hard ceiling on simultaneous fragments; Destructible checks this before it
## decides how finely to shatter something.
const MAX_ACTIVE := 240

static var _active := 0

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision

var _material: StandardMaterial3D
var _base_alpha := 1.0
var _age := 0.0

static func active_count() -> int:
	return _active

func _enter_tree() -> void:
	_active += 1

func _exit_tree() -> void:
	_active -= 1

## base_size is roughly the chunk's cross-section in metres; chunk_mass is its
## share of the mass of the prop it broke off (see Destructible._spawn_debris).
func setup(kind: int, color: Color, base_size: float, chunk_mass: float, rng: RandomNumberGenerator) -> void:
	var profile := MaterialProfile.of(kind)
	var shard := DebrisMesh.make_shard(kind, base_size, rng)

	mesh_instance.mesh = shard["mesh"]
	var hull := ConvexPolygonShape3D.new()
	hull.points = shard["points"]
	collision_shape.shape = hull

	mass = clampf(chunk_mass, 0.01, 8.0)

	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = profile["friction"]
	phys_mat.bounce = profile["bounce"]
	physics_material_override = phys_mat

	_material = StandardMaterial3D.new()
	# Winding order doesn't matter with culling off, and it keeps paper-thin
	# glass slivers from vanishing when seen edge-on from behind.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.roughness = profile["roughness"]
	_material.metallic = profile["metallic"]
	var alpha: float = profile["alpha"]
	_base_alpha = color.a * alpha
	_material.albedo_color = Color(color.r, color.g, color.b, _base_alpha)
	if _base_alpha < 0.99:
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.set_surface_override_material(0, _material)

	rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)

func _process(delta: float) -> void:
	_age += delta
	if _age <= LIFETIME:
		return
	var t: float = clampf((_age - LIFETIME) / FADE_TIME, 0.0, 1.0)
	if _material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var c := _material.albedo_color
	c.a = _base_alpha * (1.0 - t)
	_material.albedo_color = c
	if _age > LIFETIME + FADE_TIME:
		queue_free()
