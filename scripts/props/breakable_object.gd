extends RigidBody3D

# Universal breakable prop — TV, monitor, printer, vase, bottle, box, chair, canvas

enum ObjectType { TV, MONITOR, PRINTER, VASE, BOTTLE, BOX, CHAIR, CANVAS }
const TYPE_MAP := {
	"tv": ObjectType.TV,
	"monitor": ObjectType.MONITOR,
	"printer": ObjectType.PRINTER,
	"vase": ObjectType.VASE,
	"bottle": ObjectType.BOTTLE,
	"box": ObjectType.BOX,
	"chair": ObjectType.CHAIR,
	"canvas": ObjectType.CANVAS,
}

const MAX_HP := {
	ObjectType.TV: 80.0,
	ObjectType.MONITOR: 60.0,
	ObjectType.PRINTER: 70.0,
	ObjectType.VASE: 30.0,
	ObjectType.BOTTLE: 20.0,
	ObjectType.BOX: 50.0,
	ObjectType.CHAIR: 90.0,
	ObjectType.CANVAS: 40.0,
}

const MASS_MAP := {
	ObjectType.TV: 12.0,
	ObjectType.MONITOR: 6.0,
	ObjectType.PRINTER: 8.0,
	ObjectType.VASE: 1.5,
	ObjectType.BOTTLE: 0.5,
	ObjectType.BOX: 5.0,
	ObjectType.CHAIR: 10.0,
	ObjectType.CANVAS: 2.0,
}

const FRAGILE := [ObjectType.TV, ObjectType.MONITOR, ObjectType.VASE, ObjectType.BOTTLE]
const BURNABLE := [ObjectType.BOX, ObjectType.CHAIR, ObjectType.CANVAS]

var obj_type: ObjectType = ObjectType.BOX
var hp: float = 50.0
var max_hp: float = 50.0
var is_on_fire := false
var fire_timer := 0.0
var fire_particles: GPUParticles3D = null
var mesh_instance: MeshInstance3D = null
var custom_texture: Texture2D = null
var is_broken := false
var fire_script := preload("res://scripts/props/fire_effect.gd")

signal broken(obj_type_name: String, position: Vector3)

func set_object_type(type_name: String) -> void:
	if TYPE_MAP.has(type_name):
		obj_type = TYPE_MAP[type_name]
	hp = MAX_HP.get(obj_type, 50.0)
	max_hp = hp
	mass = MASS_MAP.get(obj_type, 5.0)
	collision_layer = 4
	collision_mask = 3
	_build_mesh()

func get_mass_category() -> String:
	return "light" if mass < 3.0 else "heavy"

func _build_mesh() -> void:
	mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)

	var col := CollisionShape3D.new()
	add_child(col)

	match obj_type:
		ObjectType.TV:
			_build_tv(col)
		ObjectType.MONITOR:
			_build_monitor(col)
		ObjectType.PRINTER:
			_build_printer(col)
		ObjectType.VASE:
			_build_vase(col)
		ObjectType.BOTTLE:
			_build_bottle(col)
		ObjectType.BOX:
			_build_box(col)
		ObjectType.CHAIR:
			_build_chair(col)
		ObjectType.CANVAS:
			_build_canvas(col)

func _build_tv(col: CollisionShape3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.55, 0.2)
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.08, 0.1)
	mat.metallic = 0.3
	mat.roughness = 0.6
	mesh_instance.material_override = mat
	# Screen
	var screen := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.7, 0.44, 0.01)
	screen.mesh = sb
	screen.position = Vector3(0, 0, -0.1)
	mesh_instance.add_child(screen)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.05, 0.05, 0.08)
	smat.emission_enabled = true
	smat.emission = Color(0.1, 0.1, 0.3)
	smat.emission_energy_multiplier = 0.3
	screen.material_override = smat
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.8, 0.55, 0.2)
	col.shape = shape

func _build_monitor(col: CollisionShape3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.55, 0.4, 0.12)
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.12, 0.14)
	mat.metallic = 0.4
	mesh_instance.material_override = mat
	# Stand
	var stand := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.02; scyl.bottom_radius = 0.04; scyl.height = 0.2
	stand.mesh = scyl
	stand.position = Vector3(0, -0.3, 0.04)
	mesh_instance.add_child(stand)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.55, 0.4, 0.12)
	col.shape = shape

func _build_printer(col: CollisionShape3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.25, 0.38)
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.86, 0.84)
	mat.roughness = 0.7
	mesh_instance.material_override = mat
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.45, 0.25, 0.38)
	col.shape = shape

func _build_vase(col: CollisionShape3D) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.12
	cyl.height = 0.4
	mesh_instance.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.55, 0.75)
	mat.metallic = 0.1
	mat.roughness = 0.3
	mesh_instance.material_override = mat
	var shape := CylinderShape3D.new()
	shape.top_radius = 0.1; shape.bottom_radius = 0.12; shape.height = 0.4
	col.shape = shape

func _build_bottle(col: CollisionShape3D) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.025
	cyl.bottom_radius = 0.06
	cyl.height = 0.28
	mesh_instance.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.5, 0.2, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	mat.metallic = 0.05
	mesh_instance.material_override = mat
	var shape := CylinderShape3D.new()
	shape.top_radius = 0.03; shape.bottom_radius = 0.06; shape.height = 0.28
	col.shape = shape

func _build_box(col: CollisionShape3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.5, 0.5)
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.60, 0.40)
	mat.roughness = 0.95
	mesh_instance.material_override = mat
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 0.5, 0.5)
	col.shape = shape

func _build_chair(col: CollisionShape3D) -> void:
	var seat_box := BoxMesh.new()
	seat_box.size = Vector3(0.45, 0.08, 0.45)
	mesh_instance.mesh = seat_box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.15, 0.08)
	mat.roughness = 0.9
	mesh_instance.material_override = mat
	# Back
	var back := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.45, 0.5, 0.06)
	back.mesh = bb
	back.position = Vector3(0, 0.3, -0.2)
	mesh_instance.add_child(back)
	back.material_override = mat
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.45, 0.6, 0.45)
	col.shape = shape

func _build_canvas(col: CollisionShape3D) -> void:
	# Flat canvas/picture frame on the wall
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.75, 0.04)
	mesh_instance.mesh = box
	# Canvas material - shows custom image if loaded
	var mat := StandardMaterial3D.new()
	if custom_texture:
		mat.albedo_texture = custom_texture
	else:
		mat.albedo_color = Color(0.95, 0.93, 0.88)
	mat.roughness = 0.9
	mesh_instance.material_override = mat
	# Frame border
	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(1.06, 0.81, 0.06)
	frame.mesh = fb
	frame.position = Vector3(0, 0, 0.01)
	mesh_instance.add_child(frame)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.25, 0.18, 0.10)
	fmat.roughness = 0.8
	frame.material_override = fmat
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.06, 0.81, 0.08)
	col.shape = shape
	# Canvas leans against wall, so minimal mass
	mass = 2.0
	freeze = true  # pinned to wall until hit

func apply_custom_texture(tex: Texture2D) -> void:
	custom_texture = tex
	if mesh_instance and obj_type == ObjectType.CANVAS:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.roughness = 0.9
		mesh_instance.material_override = mat

func take_damage(amount: float, damage_type: String, hit_pos: Vector3) -> void:
	if is_broken:
		return

	if freeze:
		freeze = false  # unpin from wall on first hit

	hp -= amount
	_flash_damage()

	if hp <= 0:
		_break_apart(damage_type, hit_pos)
	elif is_on_fire and damage_type == "fire":
		pass  # already burning

func _flash_damage() -> void:
	if mesh_instance == null or mesh_instance.material_override == null:
		return
	var mat: StandardMaterial3D = mesh_instance.material_override as StandardMaterial3D
	if mat == null:
		return
	mat.emission_enabled = true
	mat.emission = Color(1, 0.2, 0.1)
	mat.emission_energy_multiplier = 2.0
	var t := get_tree().create_timer(0.08)
	t.timeout.connect(func():
		if is_instance_valid(self) and mesh_instance and mesh_instance.material_override:
			var m: StandardMaterial3D = mesh_instance.material_override
			if m: m.emission_enabled = false
	)

func _break_apart(damage_type: String, hit_pos: Vector3) -> void:
	is_broken = true
	emit_signal("broken", _type_name(), global_position)
	_spawn_shards(hit_pos)
	_play_break_sound()
	queue_free()

func _spawn_shards(origin: Vector3) -> void:
	var shard_count := 6 if obj_type in FRAGILE else 4
	for i in shard_count:
		var shard := RigidBody3D.new()
		get_tree().root.add_child(shard)
		shard.global_position = global_position + Vector3(
			randf_range(-0.2, 0.2),
			randf_range(0.0, 0.3),
			randf_range(-0.2, 0.2)
		)
		shard.mass = mass / float(shard_count)

		var mi := MeshInstance3D.new()
		var s := float(i) / shard_count
		var box := BoxMesh.new()
		box.size = Vector3(
			randf_range(0.04, 0.15),
			randf_range(0.04, 0.15),
			randf_range(0.04, 0.10)
		)
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _shard_color()
		mat.roughness = 0.7
		mi.material_override = mat
		shard.add_child(mi)

		var csh := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size
		csh.shape = bs
		shard.add_child(csh)

		shard.collision_layer = 4
		shard.collision_mask = 3

		var impulse := Vector3(
			randf_range(-6, 6),
			randf_range(3, 10),
			randf_range(-6, 6)
		)
		shard.apply_central_impulse(impulse)
		shard.apply_torque_impulse(Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)))

		# Auto-remove shards after 12 seconds
		get_tree().create_timer(12.0).timeout.connect(func():
			if is_instance_valid(shard): shard.queue_free()
		)

	# Debris particles
	var debris := GPUParticles3D.new()
	get_tree().root.add_child(debris)
	debris.global_position = global_position
	debris.one_shot = true
	debris.amount = 40
	debris.lifetime = 0.8
	debris.explosiveness = 0.95
	debris.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 110.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, -12, 0)
	pm.color = _shard_color()
	pm.scale_min = 0.02
	pm.scale_max = 0.08
	debris.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.04
	debris.draw_pass_1 = sm
	get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(debris): debris.queue_free())

func _shard_color() -> Color:
	match obj_type:
		ObjectType.TV, ObjectType.MONITOR: return Color(0.1, 0.1, 0.15)
		ObjectType.VASE: return Color(0.25, 0.5, 0.7)
		ObjectType.BOTTLE: return Color(0.15, 0.4, 0.15)
		ObjectType.BOX: return Color(0.65, 0.55, 0.38)
		_: return Color(0.5, 0.45, 0.4)

func ignite() -> void:
	if is_on_fire or is_broken:
		return
	if not (obj_type in BURNABLE):
		return
	is_on_fire = true
	fire_timer = 0.0
	_start_fire_particles()

func _start_fire_particles() -> void:
	var fire_node := Node3D.new()
	fire_node.set_script(fire_script)
	add_child(fire_node)
	fire_node.start_fire(self)

func _physics_process(delta: float) -> void:
	if is_on_fire and not is_broken:
		fire_timer += delta
		if fire_timer > 5.0:
			_break_apart("fire", global_position)

func _play_break_sound() -> void:
	var audio := AudioStreamPlayer3D.new()
	get_tree().root.add_child(audio)
	audio.global_position = global_position
	var gen := AudioStreamGenerator.new()
	gen.buffer_length = 0.2
	audio.stream = gen
	audio.volume_db = 12.0
	audio.play()
	var pb := audio.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb:
		var total := pb.get_frames_available()
		for i in total:
			var t := float(i) / 44100.0
			var decay := exp(-t * 18.0)
			var noise := randf_range(-1.0, 1.0)
			var sample := noise * decay * 0.9
			pb.push_frame(Vector2(sample, sample))
	get_tree().create_timer(0.5).timeout.connect(func(): if is_instance_valid(audio): audio.queue_free())

func _type_name() -> String:
	match obj_type:
		ObjectType.TV: return "TV"
		ObjectType.MONITOR: return "Monitor"
		ObjectType.PRINTER: return "Printer"
		ObjectType.VASE: return "Vase"
		ObjectType.BOTTLE: return "Bottle"
		ObjectType.BOX: return "Box"
		ObjectType.CHAIR: return "Chair"
		ObjectType.CANVAS: return "Canvas"
	return "Object"

func slice(_dir: Vector3, _hit_pos: Vector3) -> void:
	if is_broken:
		return
	take_damage(max_hp * 0.6, "blade", _hit_pos)
