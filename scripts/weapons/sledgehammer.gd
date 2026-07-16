extends Node3D

# Sledgehammer - heavy melee weapon with wind-up swing

const HIT_FORCE := 25.0
const HIT_DAMAGE := 60.0
const SWING_COOLDOWN := 0.9
const WINDUP_TIME := 0.3

var cam: Camera3D = null
var attack_ray: RayCast3D = null
var cooldown_timer := 0.0
var is_swinging := false
var swing_phase := 0.0  # 0=idle, 1=windup, 2=swing
var viewmodel: MeshInstance3D = null
var hammer_head: MeshInstance3D = null
var has_hit_this_swing := false

func setup(c: Camera3D, ray: RayCast3D) -> void:
	cam = c
	attack_ray = ray
	_build_viewmodel()

func _build_viewmodel() -> void:
	# Handle (cylinder)
	viewmodel = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.035
	cyl.height = 0.7
	viewmodel.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.22, 0.12)
	mat.roughness = 0.9
	viewmodel.material_override = mat
	viewmodel.rotation_degrees = Vector3(80, 15, -10)
	viewmodel.position = Vector3(0, 0, 0)
	add_child(viewmodel)

	# Hammer head
	hammer_head = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.14, 0.14)
	hammer_head.mesh = box
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.45, 0.45, 0.48)
	hmat.metallic = 0.7
	hmat.roughness = 0.4
	hammer_head.material_override = hmat
	hammer_head.position = Vector3(0, 0.42, 0)
	viewmodel.add_child(hammer_head)

func on_equip() -> void:
	swing_phase = 0.0
	is_swinging = false
	rotation_degrees = Vector3(0, 0, 0)

func try_attack() -> void:
	if cooldown_timer > 0 or is_swinging:
		return
	is_swinging = true
	swing_phase = 0.0
	has_hit_this_swing = false

func release_attack() -> void:
	pass

func _process(delta: float) -> void:
	cooldown_timer = max(0.0, cooldown_timer - delta)

	if is_swinging:
		swing_phase += delta / WINDUP_TIME
		if swing_phase < 1.0:
			# Wind-up: pull back
			var t := swing_phase
			rotation_degrees = Vector3(lerp(0.0, -60.0, t), lerp(0.0, 20.0, t), 0)
		elif swing_phase < 2.0:
			# Swing forward
			var t := swing_phase - 1.0
			rotation_degrees = Vector3(lerp(-60.0, 40.0, t), lerp(20.0, -5.0, t), 0)
			if t > 0.4 and not has_hit_this_swing:
				_do_hit()
				has_hit_this_swing = true
		else:
			# Return
			var t := clamp(swing_phase - 2.0, 0.0, 1.0)
			rotation_degrees = Vector3(lerp(40.0, 0.0, t), lerp(-5.0, 0.0, t), 0)
			if t >= 1.0:
				is_swinging = false
				swing_phase = 0.0
				cooldown_timer = SWING_COOLDOWN

func _do_hit() -> void:
	if attack_ray == null:
		return
	attack_ray.force_raycast_update()
	if attack_ray.is_colliding():
		var col := attack_ray.get_collider()
		var hit_pos := attack_ray.get_collision_point()
		var hit_norm := attack_ray.get_collision_normal()

		# Spawn sparks
		_spawn_impact_sparks(hit_pos)

		if col is RigidBody3D:
			var dir := (hit_pos - cam.global_position).normalized()
			col.apply_central_impulse(dir * HIT_FORCE + Vector3(0, HIT_FORCE * 0.3, 0))
			col.apply_torque_impulse(Vector3(
				randf_range(-8, 8),
				randf_range(-8, 8),
				randf_range(-8, 8)
			))
			if col.has_method("take_damage"):
				col.take_damage(HIT_DAMAGE, "blunt", hit_pos)
		_play_hit_sound()

func _spawn_impact_sparks(pos: Vector3) -> void:
	var particles := GPUParticles3D.new()
	get_tree().root.add_child(particles)
	particles.global_position = pos
	particles.one_shot = true
	particles.amount = 30
	particles.lifetime = 0.4
	particles.explosiveness = 0.95
	particles.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 80.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(0, -12, 0)
	pm.color = Color(1.0, 0.7, 0.2, 1.0)
	pm.scale_min = 0.04
	pm.scale_max = 0.12
	particles.process_material = pm

	var mesh := SphereMesh.new()
	mesh.radius = 0.03
	mesh.height = 0.06
	particles.draw_pass_1 = mesh

	var t := get_tree().create_timer(1.0)
	t.timeout.connect(particles.queue_free)

func _play_hit_sound() -> void:
	# Procedural beep - placeholder for real audio
	var audio := AudioStreamPlayer3D.new()
	get_tree().root.add_child(audio)
	audio.global_position = cam.global_position if cam else global_position
	# AudioStreamGenerator for a procedural thud sound
	var gen := AudioStreamGenerator.new()
	gen.buffer_length = 0.15
	audio.stream = gen
	audio.volume_db = 8.0
	audio.play()
	# Fill buffer with a short thud waveform
	var playback := audio.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback:
		var frames := playback.get_frames_available()
		for i in frames:
			var t := float(i) / 44100.0
			var amp := exp(-t * 25.0)
			var sample := sin(t * TAU * 80.0) * amp * 0.8
			playback.push_frame(Vector2(sample, sample))
	var timer := get_tree().create_timer(0.3)
	timer.timeout.connect(audio.queue_free)
