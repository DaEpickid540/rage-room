extends Node3D

# Katana - fast swing, slices objects, deals high damage to fragile things

const SLASH_FORCE := 15.0
const SLASH_DAMAGE := 45.0
const SLASH_COOLDOWN := 0.4

var cam: Camera3D = null
var attack_ray: RayCast3D = null
var cooldown_timer := 0.0
var is_slashing := false
var slash_phase := 0.0
var has_hit := false
var blade: MeshInstance3D = null
var handle: MeshInstance3D = null
var slash_particles: GPUParticles3D = null

func setup(c: Camera3D, ray: RayCast3D) -> void:
	cam = c
	attack_ray = ray
	_build_viewmodel()

func _build_viewmodel() -> void:
	# Handle
	handle = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.022
	cyl.bottom_radius = 0.026
	cyl.height = 0.28
	handle.mesh = cyl
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.12, 0.08, 0.05)
	hmat.roughness = 0.95
	handle.material_override = hmat
	handle.rotation_degrees = Vector3(80, 10, -5)
	add_child(handle)

	# Blade (flattened box)
	blade = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.025, 0.75, 0.008)
	blade.mesh = box
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 0.88, 0.92)
	bmat.metallic = 0.95
	bmat.roughness = 0.08
	blade.material_override = bmat
	blade.position = Vector3(0, 0.5, 0)
	handle.add_child(blade)

	# Guard
	var guard := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.12, 0.02, 0.04)
	guard.mesh = gbox
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.7, 0.6, 0.2)
	gmat.metallic = 0.6
	guard.material_override = gmat
	guard.position = Vector3(0, 0.15, 0)
	handle.add_child(guard)

	# Slash trail particles
	slash_particles = GPUParticles3D.new()
	blade.add_child(slash_particles)
	slash_particles.position = Vector3(0, 0.3, 0)
	slash_particles.amount = 20
	slash_particles.lifetime = 0.15
	slash_particles.emitting = false
	slash_particles.one_shot = true
	slash_particles.explosiveness = 0.9

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(1, 0, 0)
	pm.spread = 30.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -2, 0)
	pm.color = Color(0.85, 0.92, 1.0, 0.7)
	pm.scale_min = 0.03
	pm.scale_max = 0.08
	slash_particles.process_material = pm

	var sph := SphereMesh.new()
	sph.radius = 0.04
	slash_particles.draw_pass_1 = sph

func on_equip() -> void:
	is_slashing = false
	slash_phase = 0.0
	rotation_degrees = Vector3(0, 0, 0)

func try_attack() -> void:
	if cooldown_timer > 0 or is_slashing:
		return
	is_slashing = true
	slash_phase = 0.0
	has_hit = false
	if slash_particles:
		slash_particles.emitting = true

func release_attack() -> void:
	pass

func _process(delta: float) -> void:
	cooldown_timer = max(0.0, cooldown_timer - delta)

	if is_slashing:
		slash_phase += delta * 5.5  # fast slash
		# Horizontal slash motion
		var t := clamp(slash_phase, 0.0, 1.0)
		rotation_degrees = Vector3(
			lerp(0.0, 20.0, t),
			lerp(40.0, -50.0, t),
			lerp(-30.0, 30.0, t)
		)
		if t > 0.35 and not has_hit:
			_do_slash()
			has_hit = true
		if slash_phase >= 1.0:
			# Return
			var r := clamp((slash_phase - 1.0) * 3.0, 0.0, 1.0)
			rotation_degrees = Vector3(
				lerp(20.0, 0.0, r),
				lerp(-50.0, 0.0, r),
				lerp(30.0, 0.0, r)
			)
			if r >= 1.0:
				is_slashing = false
				slash_phase = 0.0
				cooldown_timer = SLASH_COOLDOWN

func _do_slash() -> void:
	if attack_ray == null:
		return
	attack_ray.force_raycast_update()
	if attack_ray.is_colliding():
		var col := attack_ray.get_collider()
		var hit_pos := attack_ray.get_collision_point()

		_spawn_slash_impact(hit_pos)

		if col is RigidBody3D:
			var dir := (hit_pos - cam.global_position).normalized()
			col.apply_central_impulse(dir * SLASH_FORCE)
			col.apply_torque_impulse(Vector3(
				randf_range(-10, 10),
				randf_range(-10, 10),
				randf_range(-10, 10)
			))
			if col.has_method("take_damage"):
				col.take_damage(SLASH_DAMAGE, "blade", hit_pos)
			# Slice effect
			if col.has_method("slice"):
				col.slice(dir, hit_pos)

func _spawn_slash_impact(pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	get_tree().root.add_child(p)
	p.global_position = pos
	p.one_shot = true
	p.amount = 25
	p.lifetime = 0.3
	p.explosiveness = 1.0
	p.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 90.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0, -8, 0)
	pm.color = Color(1, 1, 0.9, 0.9)
	pm.scale_min = 0.02
	pm.scale_max = 0.07
	p.process_material = pm

	var s := SphereMesh.new()
	s.radius = 0.03
	p.draw_pass_1 = s

	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
