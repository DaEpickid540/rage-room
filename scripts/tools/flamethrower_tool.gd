class_name FlamethrowerTool
extends ToolBase

## Continuous stream while held. Ignites anything within a rough cone in
## front of the player; once lit, an object keeps burning on its own
## (see Destructible.ignite()) even if the flame moves away.

const RANGE := 5.0
const RADIUS_AT_RANGE := 1.0
const CONE_STEPS := 3
const CHECK_INTERVAL := 0.1

@onready var nozzle_mesh: MeshInstance3D = $NozzleMesh
@onready var flame_particles: GPUParticles3D = $FlameParticles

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
	flame_particles.amount = 60
	flame_particles.lifetime = 0.4
	flame_particles.one_shot = false
	flame_particles.emitting = false
	flame_particles.draw_pass_1 = QuadMesh.new()
	(flame_particles.draw_pass_1 as QuadMesh).size = Vector2(0.25, 0.25)

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 12.0
	pm.gravity = Vector3(0, 0.2, 0)
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color = Color(1.0, 0.5, 0.1)
	flame_particles.process_material = pm

func unequip() -> void:
	flame_particles.emitting = false

func held_use(delta: float, is_pressed: bool) -> void:
	flame_particles.emitting = is_pressed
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
