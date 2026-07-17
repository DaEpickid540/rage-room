class_name DebrisChunk
extends RigidBody3D

## Small physics fragment spawned when a Destructible breaks. Fades out and
## frees itself after a few seconds so the room doesn't fill up with rubble.

const LIFETIME := 4.0
const FADE_TIME := 1.0

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision

var _material: StandardMaterial3D
var _age := 0.0

func _ready() -> void:
	var size := randf_range(0.05, 0.12)
	var box := BoxMesh.new()
	box.size = Vector3(size, size, size)
	mesh_instance.mesh = box

	var shape := BoxShape3D.new()
	shape.size = Vector3(size, size, size)
	collision_shape.shape = shape

	mass = 0.2
	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = 0.9
	phys_mat.bounce = 0.1
	physics_material_override = phys_mat

	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.6, 0.6, 0.6)
	mesh_instance.set_surface_override_material(0, _material)

	mesh_instance.scale = Vector3.ZERO
	var pop_tween := create_tween()
	pop_tween.tween_property(mesh_instance, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func setup(color: Color) -> void:
	_material.albedo_color = color

func _process(delta: float) -> void:
	_age += delta
	if _age <= LIFETIME:
		return
	var t: float = clamp((_age - LIFETIME) / FADE_TIME, 0.0, 1.0)
	if _material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var c := _material.albedo_color
	c.a = 1.0 - t
	_material.albedo_color = c
	if _age > LIFETIME + FADE_TIME:
		queue_free()
