extends Node3D

# Fire particle effect attached to burning objects

var particles: GPUParticles3D = null
var parent_obj: Node3D = null

func start_fire(obj: Node3D) -> void:
	parent_obj = obj
	particles = GPUParticles3D.new()
	add_child(particles)
	particles.amount = 50
	particles.lifetime = 0.6
	particles.emitting = true
	particles.local_coords = false
	particles.position = Vector3(0, 0.2, 0)

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.5
	pm.gravity = Vector3(0, 1.5, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.color = Color(1.0, 0.5, 0.05, 0.9)
	pm.color_ramp = _fire_gradient()
	pm.scale_min = 0.08
	pm.scale_max = 0.20
	particles.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	particles.draw_pass_1 = sm

	# Smoke
	var smoke := GPUParticles3D.new()
	add_child(smoke)
	smoke.amount = 20
	smoke.lifetime = 1.5
	smoke.emitting = true
	smoke.local_coords = false
	smoke.position = Vector3(0, 0.5, 0)

	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0, 1, 0)
	spm.spread = 15.0
	spm.initial_velocity_min = 0.5
	spm.initial_velocity_max = 1.5
	spm.gravity = Vector3(0.3, 2.0, 0)
	spm.color = Color(0.15, 0.14, 0.13, 0.5)
	spm.scale_min = 0.15
	spm.scale_max = 0.45
	smoke.process_material = spm

	var ss := SphereMesh.new()
	ss.radius = 0.15
	smoke.draw_pass_1 = ss

func _fire_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.3, 1.0))
	g.add_point(0.3, Color(1.0, 0.4, 0.05, 0.8))
	g.add_point(0.65, Color(0.5, 0.1, 0.0, 0.5))
	g.add_point(1.0, Color(0.15, 0.12, 0.10, 0.0))
	return g
