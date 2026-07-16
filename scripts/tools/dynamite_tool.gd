class_name DynamiteTool
extends ToolBase

## Throws a lit dynamite stick that explodes after a short fuse
## (see DynamiteProjectile.gd for the actual blast).

const THROW_FORCE := 9.0
const COOLDOWN := 1.2
const DYNAMITE_SCENE := preload("res://scenes/tools/DynamiteProjectile.tscn")

@onready var stick_mesh: MeshInstance3D = $StickMesh

var _cooldown_left := 0.0

func _ready() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.035
	mesh.height = 0.22
	stick_mesh.mesh = mesh
	stick_mesh.position = Vector3(0.1, -0.15, -0.25)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.1, 0.1)
	stick_mesh.set_surface_override_material(0, mat)

func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta

func primary_use() -> void:
	if _cooldown_left > 0.0 or not camera:
		return
	_cooldown_left = COOLDOWN
	_throw()

func _throw() -> void:
	var stick := DYNAMITE_SCENE.instantiate()
	get_tree().current_scene.add_child(stick)
	stick.global_transform = Transform3D(camera.global_transform.basis, camera.global_position + (-camera.global_transform.basis.z) * 0.6)
	var forward := -camera.global_transform.basis.z
	stick.apply_central_impulse(forward * THROW_FORCE + Vector3.UP * 2.0)
