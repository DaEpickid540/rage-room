class_name BatTool
extends ToolBase

## Melee weapon: swing on click, knock back + damage anything within reach.

const DAMAGE := 45.0
const FORCE := 10.0
const RANGE := 2.2
const HIT_RADIUS := 0.65
const HIT_STEPS := 3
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
	apply_idle_sway(delta)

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
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", 18.0, SWING_TIME * 0.15).set_trans(Tween.TRANS_SINE)
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", -78.0, SWING_TIME * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", 6.0, SWING_TIME * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(bat_mesh, "rotation_degrees:x", 0.0, SWING_TIME * 0.2)

## Samples several points along the swing range instead of one fixed spot --
## a single-point check made the bat feel like it never connected unless the
## target sat at exactly the right distance.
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
		var impulse := forward * FORCE + Vector3.UP * (FORCE * 0.15)
		body.apply_hit(DAMAGE, impulse, hit_point, true)
		hit_something = true
	if hit_something:
		Events.camera_kick_requested.emit(0.035)
