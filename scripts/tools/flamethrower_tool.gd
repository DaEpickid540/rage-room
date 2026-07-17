class_name FlamethrowerTool
extends ToolBase

## Continuous stream while held. Ignites anything within a rough cone in
## front of the player; once lit, an object keeps burning on its own
## (see Destructible.ignite()) even if the flame moves away.

const RANGE := 5.0
const RADIUS_AT_RANGE := 1.2
const CONE_STEPS := 4
const CHECK_INTERVAL := 0.08

@onready var nozzle_mesh: MeshInstance3D = $NozzleMesh
@onready var flame_particles: GPUParticles3D = $FlameParticles

var _flame_light: OmniLight3D
var _stream_audio: AudioStreamPlayer3D
var _check_timer := 0.0

func _ready() -> void:
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.12, 0.16, 0.4)
	nozzle_mesh.mesh = body_mesh
	nozzle_mesh.position = Vector3(0.1, -0.12, -0.15)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.2, 0.22)
	mat.metallic = 0.6
	mat.roughness = 0.4
	nozzle_mesh.set_surface_override_material(0, mat)

	flame_particles.position = Vector3(0.1, -0.12, -0.4)
	flame_particles.amount = 90
	flame_particles.lifetime = 0.4
	flame_particles.one_shot = false
	flame_particles.emitting = false

	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flame_mat.vertex_color_use_as_albedo = true
	quad.material = flame_mat
	flame_particles.draw_pass_1 = quad

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 14.0
	pm.gravity = Vector3(0, 0.2, 0)
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.5
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color_ramp = _make_flame_gradient()
	flame_particles.process_material = pm

	_flame_light = OmniLight3D.new()
	_flame_light.light_color = Color(1.0, 0.55, 0.15)
	_flame_light.light_energy = 0.0
	_flame_light.omni_range = 4.0
	_flame_light.position = flame_particles.position
	add_child(_flame_light)

	_stream_audio = AudioStreamPlayer3D.new()
	_stream_audio.stream = Sfx.get_flamethrower_loop_stream()
	_stream_audio.volume_db = -6.0
	_stream_audio.max_distance = 14.0
	_stream_audio.autoplay = false
	add_child(_stream_audio)

func _make_flame_gradient() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 0.75, 1.0),
		Color(1.0, 0.6, 0.1, 1.0),
		Color(0.85, 0.2, 0.05, 0.6),
		Color(0.3, 0.05, 0.05, 0.0),
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	return tex

func _process(delta: float) -> void:
	apply_idle_sway(delta, 1.0 if not flame_particles.emitting else 1.6)
	if flame_particles.emitting:
		var t := Time.get_ticks_msec() / 1000.0
		_flame_light.light_energy = 1.8 + sin(t * 30.0) * 0.4 + randf_range(-0.15, 0.15)
	else:
		_flame_light.light_energy = 0.0

func unequip() -> void:
	flame_particles.emitting = false
	_stream_audio.stop()

func held_use(delta: float, is_pressed: bool) -> void:
	flame_particles.emitting = is_pressed
	if is_pressed and not _stream_audio.playing:
		_stream_audio.play()
	elif not is_pressed and _stream_audio.playing:
		_stream_audio.stop()
	if not is_pressed or not camera:
		return
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = CHECK_INTERVAL
	_ignite_targets()

func _ignite_targets() -> void:
	var origin := camera.global_position
	var forward := -camera.global_transform.basis.z
	for step in range(1, CONE_STEPS + 1):
		var t := float(step) / float(CONE_STEPS)
		var point := origin + forward * (RANGE * t)
		var radius: float = lerp(0.3, RADIUS_AT_RANGE, t)
		var bodies := _find_bodies_in_sphere(point, radius)
		for body in bodies:
			if body is Destructible:
				body.ignite()
