class_name BatTool
extends ToolBase

## Melee weapon: swing on click, knock back + damage anything within reach.

const DAMAGE := 45.0
const FORCE := 7.0
const RANGE := 2.0
const HIT_RADIUS := 0.5
const COOLDOWN := 0.45
const SWING_TIME := 0.22

@onready var bat_mesh: MeshInstance3D = $BatMesh

var _cooldown_left := 0.0
var _swing_tween: Tween

func _ready() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.05
	mesh.height = 0.7
	bat_mesh.mesh = mesh
	bat_mesh.rotation_degrees = Vector3(0, 0, 80)
	bat_mesh.position = Vector3(0.1, -0.1, -0.2)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.52, 0.28)
	mat.roughness = 0.6
	bat_mesh.set_surface_override_material(0, mat)

func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta

func primary_use() -> void:
	if _cooldown_left > 0.0 or not camera:
		return
	_cooldown_left = COOLDOWN
	_swing()
	_apply_hit()

func _swing() -> void:
	if _swing_tween:
		_swing_tween.kill()
	bat_mesh.rotation_degrees.x = 0.0
	_swing_tween = create_tween()
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", -70.0, SWING_TIME * 0.4)
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", 0.0, SWING_TIME * 0.6)

func _apply_hit() -> void:
	var origin := camera.global_position
	var forward := -camera.global_transform.basis.z
	var hit_point := origin + forward * RANGE
	var bodies := _find_bodies_in_sphere(hit_point, HIT_RADIUS)
	for body in bodies:
		if body is Destructible:
			var impulse := forward * FORCE + Vector3.UP * (FORCE * 0.15)
			body.apply_hit(DAMAGE, impulse, hit_point, true)
