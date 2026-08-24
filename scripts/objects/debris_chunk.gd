class_name DebrisChunk
extends RigidBody3D

## Small physics fragment spawned when a Destructible breaks. Fades out and
## frees itself after a few seconds so the room doesn't fill up with rubble.

enum Shape { BOX, CYLINDER, SPHERE }

const LIFETIME := 4.0
const FADE_TIME := 1.0

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision

var _material: StandardMaterial3D
var _age := 0.0

func _ready() -> void:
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

## Builds this chunk as a rough fragment of whatever broke: `size` is derived
## from the parent object's bounding box, `color` is sampled from one of its
## actual part materials, and `shape` varies so the rubble doesn't read as a
## pile of identical cubes.
func setup(size: Vector3, color: Color, shape: int = Shape.BOX) -> void:
	var s := Vector3(maxf(size.x, 0.03), maxf(size.y, 0.03), maxf(size.z, 0.03))
	match shape:
		Shape.CYLINDER:
			var cyl := CylinderMesh.new()
			cyl.top_radius = s.x * 0.5
			cyl.bottom_radius = s.x * 0.5
			cyl.height = s.y
			mesh_instance.mesh = cyl
			var cyl_shape := CylinderShape3D.new()
			cyl_shape.radius = s.x * 0.5
			cyl_shape.height = s.y
			collision_shape.shape = cyl_shape
		Shape.SPHERE:
			var sph := SphereMesh.new()
			sph.radius = s.x * 0.5
			sph.height = s.x
			mesh_instance.mesh = sph
			var sph_shape := SphereShape3D.new()
			sph_shape.radius = s.x * 0.5
			collision_shape.shape = sph_shape
		_:
			var box := BoxMesh.new()
			box.size = s
			mesh_instance.mesh = box
			var box_shape := BoxShape3D.new()
			box_shape.size = s
			collision_shape.shape = box_shape

	mass = clampf(s.x * s.y * s.z * 60.0, 0.05, 1.2)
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