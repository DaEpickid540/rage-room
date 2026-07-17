class_name DynamiteProjectile
extends RigidBody3D

## Thrown dynamite stick: ticks down a fuse (pulsing emissive glow), then
## deals radial damage/impulse falloff to everything in range and cleans
## itself up.

const FUSE_TIME := 2.5
const EXPLOSION_RADIUS := 2.8
const EXPLOSION_DAMAGE := 150.0
const EXPLOSION_FORCE := 18.0

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision
@onready var light: OmniLight3D = $Light
@onready var explosion_particles: GPUParticles3D = $ExplosionParticles

var _fuse_left := FUSE_TIME
var _material: StandardMaterial3D
var _exploded := false

func _ready() -> void:
	mass = 1.0

	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.22, 0.08)
	mesh_instance.mesh = box
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.08, 0.22, 0.08)
	collision_shape.shape = shape

	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.75, 0.1, 0.1)
	_material.emission_enabled = true
	_material.emission = Color(0.6, 0.0, 0.0)
	_material.emission_energy_multiplier = 0.4
	mesh_instance.set_surface_override_material(0, _material)

	light.light_energy = 0.0
	light.omni_range = 4.0
	light.light_color = Color(1.0, 0.5, 0.15)

	explosion_particles.emitting = false
	explosion_particles.one_shot = true
	explosion_particles.amount = 64
	explosion_particles.lifetime = 0.6
	explosion_particles.explosiveness = 1.0
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.1
	particle_mesh.height = 0.2
	explosion_particles.draw_pass_1 = particle_mesh

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.gravity = Vector3(0, -2.0, 0)
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 7.0
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	pm.color = Color(1.0, 0.6, 0.2)
	explosion_particles.process_material = pm

func _process(delta: float) -> void:
	if _exploded:
		return
	_fuse_left -= delta
	var pulse := (sin(_fuse_left * 12.0) + 1.0) * 0.5
	_material.emission_energy_multiplier = 0.4 + pulse * 1.6
	if _fuse_left <= 0.0:
		_explode()

func _explode() -> void:
	_exploded = true
	mesh_instance.visible = false
	collision_shape.disabled = true
	freeze = true
	light.light_energy = 6.0
	explosion_particles.emitting = true
	Events.camera_kick_requested.emit(0.05)
	Sfx.play_explosion(global_position)

	var space_state := get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = EXPLOSION_RADIUS
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position)
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var results := space_state.intersect_shape(params, 32)
	for r in results:
		var collider = r.get("collider")
		if collider == self or not is_instance_valid(collider):
			continue
		var to_target: Vector3 = collider.global_position - global_position
		var dist := to_target.length()
		var falloff: float = clamp(1.0 - dist / EXPLOSION_RADIUS, 0.0, 1.0)
		# Impulse stays linear (still shoves distant items), but damage drops off
		# much faster with distance so a blast only breaks what's near its core
		# instead of gibbing everything in a big cluster.
		var damage_falloff := falloff * falloff
		var dir := to_target.normalized() if dist > 0.01 else Vector3.UP
		var impulse := dir * EXPLOSION_FORCE * falloff + Vector3.UP * (EXPLOSION_FORCE * 0.3 * falloff)
		if collider is Destructible:
			collider.apply_hit(EXPLOSION_DAMAGE * damage_falloff, impulse, collider.global_position, true)
		elif collider is RigidBody3D:
			collider.apply_central_impulse(impulse)

	get_tree().create_timer(1.0).timeout.connect(queue_free)
