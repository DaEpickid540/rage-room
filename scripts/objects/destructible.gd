class_name Destructible
extends RigidBody3D

## A physics prop that can be hit, set on fire, or blown up.
##
## The body is assembled at runtime from the ItemDef's list of PartDefs -- one
## MeshInstance3D per visible part, one CollisionShape3D per colliding part --
## so props have actual silhouettes without any imported meshes (see
## CREDITS.md). When it dies it comes apart into irregular fragments generated
## by DebrisMesh, coloured from the parts it was actually built out of.

signal destroyed(item_id: String)

const DEBRIS_SCENE := preload("res://scenes/objects/DebrisChunk.tscn")
const DEBRIS_MIN := 5
const DEBRIS_MAX := 28
## Share of the prop's mass that ends up as fragments. The rest is hand-waved
## as dust; the point is that debris never outweighs what it came from.
const DEBRIS_MASS_FRACTION := 0.45
const BURN_TICK_INTERVAL := 0.5
const BURN_DAMAGE_PER_TICK := 6.0
const BURN_CHAR_RATE := 0.18
## How many colour samples the debris palette holds. More parts than this and
## the small ones start sharing a slot.
const PALETTE_SLOTS := 20

var parts_root: Node3D
var fire_particles: GPUParticles3D

var item_id: String = ""
var max_health: float = 100.0
var health: float = 100.0
var is_burning: bool = false
## Where fragments are parented. Set by whoever spawns this; falls back to
## this node's own parent.
var debris_parent: Node3D = null

var _materials: Array[StandardMaterial3D] = []
var _debris_kinds: Array[int] = []
var _debris_palette: Array[Color] = []
var _bounds := AABB(Vector3(-0.25, -0.25, -0.25), Vector3.ONE * 0.5)
var _fire_process_material: ParticleProcessMaterial
var _burn_timer: Timer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_ensure_initialised()

## Node lookups and the fire effect are set up here rather than in _ready so
## that setup() works whichever runs first -- _ready doesn't fire until the
## first frame for nodes added before the tree starts, and a caller that spawns
## and configures a prop in one go would otherwise get a null Parts node (or,
## worse, have _ready quietly overwrite the fire sizing afterwards).
func _ensure_initialised() -> void:
	if parts_root:
		return
	parts_root = $Parts
	fire_particles = $FireParticles
	_rng.randomize()
	fire_particles.emitting = false
	fire_particles.lifetime = 0.55
	fire_particles.one_shot = false
	fire_particles.draw_pass_1 = QuadMesh.new()
	(fire_particles.draw_pass_1 as QuadMesh).size = Vector2(0.15, 0.15)

	_fire_process_material = ParticleProcessMaterial.new()
	_fire_process_material.direction = Vector3(0, 1, 0)
	_fire_process_material.spread = 30.0
	_fire_process_material.gravity = Vector3(0, 0.6, 0)
	_fire_process_material.initial_velocity_min = 0.6
	_fire_process_material.initial_velocity_max = 1.4
	_fire_process_material.scale_min = 0.5
	_fire_process_material.scale_max = 1.1
	_fire_process_material.color = Color(1.0, 0.45, 0.1)
	fire_particles.process_material = _fire_process_material

func setup(def: ItemDef) -> void:
	_ensure_initialised()
	item_id = def.id
	max_health = def.health
	health = def.health
	mass = def.mass
	_debris_kinds = def.debris_kind_pool()
	_bounds = def.bounds()

	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = def.friction
	phys_mat.bounce = def.bounce
	physics_material_override = phys_mat

	_clear_body()
	for part in def.parts:
		_add_part(part, def.custom_texture)
	_build_debris_palette(def)
	_fit_fire_to_body()

func _clear_body() -> void:
	for child in parts_root.get_children():
		child.queue_free()
	for child in get_children():
		if child is CollisionShape3D:
			child.queue_free()
	_materials.clear()

func _add_part(part: PartDef, texture: Texture2D) -> void:
	if part.visible:
		var mi := MeshInstance3D.new()
		mi.mesh = PartBuilder.mesh_for(part)
		mi.transform = PartBuilder.transform_for(part)
		var mat := PartBuilder.material_for(part, texture)
		mi.set_surface_override_material(0, mat)
		_materials.append(mat)
		parts_root.add_child(mi)
	if part.collides:
		var cs := CollisionShape3D.new()
		cs.shape = PartBuilder.shape_for(part)
		cs.transform = PartBuilder.collision_transform_for(part)
		add_child(cs)

## Debris takes its colour from the parts the prop was made of, weighted by how
## much of the prop each part actually was -- so a mostly-white toilet throws
## mostly-white shards with the odd bit of chrome mixed in.
func _build_debris_palette(def: ItemDef) -> void:
	_debris_palette.clear()
	var total := 0.0
	for part in def.parts:
		if part.visible:
			total += part.volume()
	if total <= 0.0:
		_debris_palette.append(Color(0.6, 0.6, 0.6))
		return
	for part in def.parts:
		if not part.visible:
			continue
		var slots := int(round(part.volume() / total * PALETTE_SLOTS))
		for i in range(maxi(slots, 1)):
			_debris_palette.append(part.color)

## The fire fills the prop's whole volume instead of puffing out of its origin,
## which matters a lot once props are 1.6m bookshelves rather than 0.5m cubes.
func _fit_fire_to_body() -> void:
	fire_particles.position = _bounds.get_center()
	fire_particles.amount = clampi(int(_bounds.size.length() * 26.0), 12, 64)
	fire_particles.visibility_aabb = AABB(
		_bounds.position - _bounds.get_center() - Vector3.ONE,
		_bounds.size + Vector3.ONE * 2.0)
	_fire_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_fire_process_material.emission_box_extents = _bounds.size * 0.5

## impulse is applied at the object's center of mass unless world_point is given.
func apply_hit(damage: float, impulse: Vector3, world_point: Vector3 = Vector3.ZERO, has_point: bool = false) -> void:
	if not is_inside_tree() or health <= 0.0:
		return
	health -= damage
	if impulse.length_squared() > 0.0001:
		if has_point:
			apply_impulse(impulse, world_point - global_position)
		else:
			apply_central_impulse(impulse)
	if health <= 0.0:
		_destroy()

func ignite() -> void:
	if is_burning or health <= 0.0:
		return
	is_burning = true
	fire_particles.emitting = true
	_burn_timer = Timer.new()
	_burn_timer.wait_time = BURN_TICK_INTERVAL
	_burn_timer.autostart = true
	_burn_timer.timeout.connect(_on_burn_tick)
	add_child(_burn_timer)

func _on_burn_tick() -> void:
	for mat in _materials:
		mat.albedo_color = mat.albedo_color.lerp(Color(0.05, 0.05, 0.05, mat.albedo_color.a), BURN_CHAR_RATE)
	for i in range(_debris_palette.size()):
		_debris_palette[i] = _debris_palette[i].lerp(Color(0.08, 0.07, 0.07), BURN_CHAR_RATE)
	apply_hit(BURN_DAMAGE_PER_TICK, Vector3.ZERO)

func _destroy() -> void:
	if _burn_timer:
		_burn_timer.stop()
	var parent: Node = debris_parent if debris_parent and is_instance_valid(debris_parent) else get_parent()
	if parent:
		_spawn_debris(parent)
		_spawn_dust(parent)
	destroyed.emit(item_id)
	queue_free()

func _spawn_debris(parent: Node) -> void:
	var profile := MaterialProfile.of(_debris_kinds[0])
	var volume: float = maxf(_bounds.size.x * _bounds.size.y * _bounds.size.z, 0.0001)

	var count := int(round((5.0 + volume * 95.0) * profile["count_scale"]))
	count = clampi(count, DEBRIS_MIN, DEBRIS_MAX)
	# Stay under the global fragment budget rather than tanking the framerate
	# when someone dynamites a room full of furniture.
	count = clampi(count, 0, maxi(DebrisChunk.MAX_ACTIVE - DebrisChunk.active_count(), 0))
	if count == 0:
		return

	var chunk_size: float = clampf(pow(volume, 1.0 / 3.0) * 0.3, 0.05, 0.2) * profile["chunk_scale"]
	# Fragments are pieces *of* the prop, so they share out a fraction of its
	# mass. Deriving mass from size and density instead let a steel drum throw
	# 76kg of shrapnel.
	var per_chunk_mass: float = mass * DEBRIS_MASS_FRACTION / float(count)
	# Normalise against the *mean* density of the mix, not the primary kind's:
	# a plastic TV that also throws glass and steel would otherwise come apart
	# into more mass than it started with.
	var mean_density := 0.0
	for k in _debris_kinds:
		mean_density += MaterialProfile.of(k)["density"]
	mean_density /= float(_debris_kinds.size())
	var center := global_position + global_transform.basis * _bounds.get_center()
	var spread := _bounds.size * 0.5

	for i in range(count):
		var chunk: DebrisChunk = DEBRIS_SCENE.instantiate()
		parent.add_child(chunk)
		var local_offset := Vector3(
			_rng.randf_range(-spread.x, spread.x),
			_rng.randf_range(-spread.y, spread.y),
			_rng.randf_range(-spread.z, spread.z))
		chunk.global_position = center + global_transform.basis * local_offset

		var chunk_kind: int = _debris_kinds[_rng.randi() % _debris_kinds.size()]
		var color: Color = _debris_palette[_rng.randi() % _debris_palette.size()]
		var size_ratio := _rng.randf_range(0.6, 1.2)
		# Bigger fragments weigh more, and within a mixed break the glass bits
		# still outweigh the plastic ones.
		var chunk_mass: float = (per_chunk_mass * pow(size_ratio, 3.0)
			* MaterialProfile.of(chunk_kind)["density"] / mean_density)
		chunk.setup(chunk_kind, color, chunk_size * size_ratio, chunk_mass, _rng)

		# Velocity rather than impulse: the old code scaled the impulse by the
		# *source* mass, so a 260kg cabinet fired 0.2kg chunks off at absurd
		# speeds. Fragments should carry the prop's momentum plus a shove
		# outwards from where it broke.
		var outward := (chunk.global_position - center)
		outward = outward.normalized() if outward.length_squared() > 0.0001 else Vector3.UP
		chunk.linear_velocity = (
			linear_velocity * 0.5
			+ outward * _rng.randf_range(1.5, 4.5)
			+ Vector3.UP * _rng.randf_range(0.4, 2.0))
		chunk.angular_velocity = Vector3(
			_rng.randf_range(-1.0, 1.0),
			_rng.randf_range(-1.0, 1.0),
			_rng.randf_range(-1.0, 1.0)).normalized() * _rng.randf_range(3.0, 14.0)

## A soft radial dot, built once and shared. Untextured particle quads read as
## hard-edged coloured squares, which looks worse than no dust at all.
static var _dust_tex: Texture2D

static func _dust_texture() -> Texture2D:
	if _dust_tex:
		return _dust_tex
	const SIZE := 32
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var center := (SIZE - 1) * 0.5
	for y in range(SIZE):
		for x in range(SIZE):
			var d := Vector2(x - center, y - center).length() / center
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_dust_tex = ImageTexture.create_from_image(img)
	return _dust_tex

func _spawn_dust(parent: Node) -> void:
	var puff := GPUParticles3D.new()
	puff.amount = 24
	puff.lifetime = 0.9
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.position = global_position + global_transform.basis * _bounds.get_center()
	puff.visibility_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * maxf(_bounds.size.length() * 0.12, 0.08)
	puff.draw_pass_1 = quad

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 90.0
	pm.gravity = Vector3(0, -1.2, 0)
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 2.2
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = _debris_palette[0] if not _debris_palette.is_empty() else Color(0.6, 0.6, 0.6)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = maxf(_bounds.size.length() * 0.25, 0.05)
	puff.process_material = pm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1, 1, 1, 0.35)
	mat.albedo_texture = _dust_texture()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	puff.material_override = mat

	parent.add_child(puff)
	puff.finished.connect(puff.queue_free)
	puff.emitting = true
