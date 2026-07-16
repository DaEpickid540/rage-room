extends Node3D

# Flamethrower - hold to spray fire, AoE push, sets objects on fire

const PUSH_FORCE := 8.0
const FIRE_DAMAGE_PER_SEC := 15.0
const FIRE_RANGE := 4.5

var cam: Camera3D = null
var attack_ray: RayCast3D = null
var is_firing := false
var fire_tick := 0.0
var viewmodel: MeshInstance3D = null
var nozzle: MeshInstance3D = null
var flame_particles: GPUParticles3D = null

func setup(c: Camera3D, ray: RayCast3D) -> void:
	cam = c
	attack_ray = ray
	_build_viewmodel()

func _build_viewmodel() -> void:
	# Tank body
	viewmodel = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 0.45
	viewmodel.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.55, 0.20)
	mat.metallic = 0.5
	mat.roughness = 0.5
	viewmodel.material_override = mat
	viewmodel.rotation_degrees = Vector3(85, 10, -8)
	add_child(viewmodel)

	# Nozzle tube
	nozzle = MeshInstance3D.new()
	var ntube := CylinderMesh.new()
	ntube.top_radius = 0.018
	ntube.bottom_radius = 0.025
	ntube.height = 0.5
	nozzle.mesh = ntube
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = Color(0.3, 0.3, 0.3)
	nmat.metallic = 0.8
	nmat.roughness = 0.3
	nozzle.material_override = nmat
	nozzle.position = Vector3(0, 0.45, 0)
	viewmodel.add_child(nozzle)

	# Flame particles (attached to nozzle tip)
	flame_particles = GPUParticles3D.new()
	nozzle.add_child(flame_particles)
	flame_particles.position = Vector3(0, 0.35, 0)
	flame_particles.amount = 80
	flame_particles.lifetime = 0.5
	flame_particles.emitting = false
	flame_particles.local_coords = false

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 12.0
	pm.gravity = Vector3(0, 1, 0)
	pm.color = Color(1.0, 0.45, 0.05, 0.9)
	pm.color_ramp = _make_fire_gradient()
	pm.scale_min = 0.08
	pm.scale_max = 0.22
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 2.0
	flame_particles.process_material = pm

	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	flame_particles.draw_pass_1 = sphere

func _make_fire_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.2, 1.0))
	g.add_point(0.3, Color(1.0, 0.4, 0.05, 0.8))
	g.add_point(0.7, Color(0.6, 0.1, 0.0, 0.5))
	g.add_point(1.0, Color(0.1, 0.1, 0.1, 0.0))
	return g

func on_equip() -> void:
	is_firing = false
	if flame_particles:
		flame_particles.emitting = false
	rotation_degrees = Vector3(0, 0, 0)

func try_attack() -> void:
	is_firing = true
	if flame_particles:
		flame_particles.emitting = true

func release_attack() -> void:
	is_firing = false
	if flame_particles:
		flame_particles.emitting = false

func _process(delta: float) -> void:
	if not is_firing:
		return

	fire_tick += delta
	if fire_tick < 0.08:
		return
	fire_tick = 0.0

	_apply_fire_effect()

func _apply_fire_effect() -> void:
	if cam == null:
		return

	# Spherecast equivalent - check objects in front
	var space_state := cam.get_world_3d().direct_space_state
	var origin := cam.global_position
	var forward := -cam.global_transform.basis.z

	var params := PhysicsRayQueryParameters3D.create(
		origin,
		origin + forward * FIRE_RANGE,
		6  # collision mask for props
	)
	params.exclude = [get_parent().get_parent()]  # exclude player

	for i in 5:
		var offset := Vector3(
			randf_range(-0.3, 0.3),
			randf_range(-0.2, 0.2),
			0
		)
		var spread_dir := (forward + cam.global_transform.basis.x * offset.x +
						   cam.global_transform.basis.y * offset.y).normalized()
		params.to = origin + spread_dir * FIRE_RANGE
		var result := space_state.intersect_ray(params)
		if result and result.collider is RigidBody3D:
			var rb: RigidBody3D = result.collider
			# Push
			rb.apply_central_impulse(spread_dir * PUSH_FORCE * 0.08)
			# Apply fire damage
			if rb.has_method("take_damage"):
				rb.take_damage(FIRE_DAMAGE_PER_SEC * 0.08, "fire", result.position)
			# Set on fire
			if rb.has_method("ignite"):
				rb.ignite()
