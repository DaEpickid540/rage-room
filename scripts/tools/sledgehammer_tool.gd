class_name SledgehammerTool
extends ToolBase

## Melee weapon: slow heavy overhead swing, massive knockback/damage --
## breaks most things in one hit. Trades a fast tap-tap rhythm for a big
## windup + follow-through so every swing feels like it costs something.

const DAMAGE := 130.0
const FORCE := 22.0
const RANGE := 2.4
const HIT_RADIUS := 0.75
const HIT_STEPS := 3
const COOLDOWN := 0.85
const SWING_TIME := 0.5

@onready var head_mesh: MeshInstance3D = $HeadMesh
@onready var handle_mesh: MeshInstance3D = $HandleMesh

var _cooldown_left := 0.0
var _swing_tween: Tween

func _ready() -> void:
	var handle := CylinderMesh.new()
	handle.top_radius = 0.03
	handle.bottom_radius = 0.03
	handle.height = 0.65
	handle_mesh.mesh = handle
	handle_mesh.position = Vector3(0.12, -0.15, -0.25)

	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.42, 0.28, 0.15)
	handle_mat.roughness = 0.7
	handle_mesh.set_surface_override_material(0, handle_mat)

	var head := BoxMesh.new()
	head.size = Vector3(0.14, 0.14, 0.32)
	head_mesh.mesh = head
	head_mesh.position = Vector3(0.12, 0.17, -0.25)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.32, 0.33, 0.35)
	head_mat.metallic = 0.5
	head_mat.roughness = 0.35
	head_mesh.set_surface_override_material(0, head_mat)

func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta
	apply_idle_sway(delta)

func primary_use() -> void:
	if _cooldown_left > 0.0 or not camera:
		return
	_cooldown_left = COOLDOWN
	_swing()
	# Impact lands partway through the downswing, not on the click itself --
	# matches the visual moment the head actually reaches the target.
	get_tree().create_timer(SWING_TIME * 0.4).timeout.connect(_apply_hit)

func _swing() -> void:
	if _swing_tween:
		_swing_tween.kill()
	rotation_degrees.x = 0.0
	_swing_tween = create_tween()
	# Big windup (raise overhead), then a hard fast slam down, then a slow recover --
	# the asymmetry (long windup, short slam) is what sells "heavy".
	_swing_tween.tween_property(self, "rotation_degrees:x", 55.0, SWING_TIME * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(self, "rotation_degrees:x", -95.0, SWING_TIME * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(self, "rotation_degrees:x", 0.0, SWING_TIME * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Samples several points along the swing range instead of one fixed spot --
## a single-point check made the hammer feel like it never connected unless
## the target sat at exactly the right distance.
func _apply_hit() -> void:
	if not camera:
		return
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
		var impulse := forward * FORCE + Vector3.UP * (FORCE * 0.2)
		body.apply_hit(DAMAGE, impulse, hit_point, true)
		hit_something = true
	if hit_something:
		Events.camera_kick_requested.emit(0.09)
