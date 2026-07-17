class_name BladeTool
extends ToolBase

## Melee weapon: fast alternating slices. Much lighter damage and knockback
## than the sledgehammer, but the short cooldown means rapid clicking chews
## through health quickly -- speed over power.

const DAMAGE := 22.0
const FORCE := 6.0
const RANGE := 1.9
const HIT_RADIUS := 0.55
const HIT_STEPS := 3
const COOLDOWN := 0.16
const SWING_TIME := 0.14

@onready var blade_mesh: MeshInstance3D = $BladeMesh
@onready var hilt_mesh: MeshInstance3D = $HiltMesh

var _cooldown_left := 0.0
var _swing_tween: Tween
var _slash_from_left := true

func _ready() -> void:
	var hilt := CylinderMesh.new()
	hilt.top_radius = 0.02
	hilt.bottom_radius = 0.02
	hilt.height = 0.16
	hilt_mesh.mesh = hilt
	hilt_mesh.position = Vector3(0.12, -0.14, -0.15)

	var hilt_mat := StandardMaterial3D.new()
	hilt_mat.albedo_color = Color(0.15, 0.14, 0.13)
	hilt_mat.roughness = 0.6
	hilt_mesh.set_surface_override_material(0, hilt_mat)

	var blade := BoxMesh.new()
	blade.size = Vector3(0.03, 0.55, 0.09)
	blade_mesh.mesh = blade
	blade_mesh.position = Vector3(0.12, 0.14, -0.15)

	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.82, 0.84, 0.87)
	blade_mat.metallic = 0.85
	blade_mat.roughness = 0.15
	blade_mesh.set_surface_override_material(0, blade_mat)

func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta
	apply_idle_sway(delta)

func primary_use() -> void:
	if _cooldown_left > 0.0 or not camera:
		return
	_cooldown_left = COOLDOWN
	_swing()
	_apply_hit()
	_slash_from_left = not _slash_from_left

func _swing() -> void:
	if _swing_tween:
		_swing_tween.kill()
	var start_z: float = 35.0 if _slash_from_left else -35.0
	var end_z: float = -35.0 if _slash_from_left else 35.0
	rotation_degrees = Vector3(0, 0, start_z)
	_swing_tween = create_tween()
	_swing_tween.tween_property(self, "rotation_degrees:z", end_z, SWING_TIME * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(self, "rotation_degrees:z", 0.0, SWING_TIME * 0.45).set_trans(Tween.TRANS_SINE)

## Same multi-sample-along-range approach as the sledgehammer, just with a
## narrower radius/range to match a blade's shorter, thinner reach.
func _apply_hit() -> void:
	var origin := camera.global_position
	var forward := -camera.global_transform.basis.z
	var hit_point := origin + forward * RANGE
	var hit_bodies := {}
	for step in range(1, HIT_STEPS + 1):
		var t := float(step) / float(HIT_STEPS)
		var point := origin + forward * (RANGE * t)
		for body in _find_bodies_in_sphere(point, HIT_RADIUS):
			if body is Destructible:
				hit_bodies[body] = true

	var hit_something := false
	for body in hit_bodies:
		var impulse := forward * FORCE + Vector3.UP * (FORCE * 0.1)
		body.apply_hit(DAMAGE, impulse, hit_point, true)
		hit_something = true
	if hit_something:
		Events.camera_kick_requested.emit(0.02)
