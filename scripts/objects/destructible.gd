class_name Destructible
extends RigidBody3D

## A physics prop that can be hit, set on fire, or blown up. Geometry,
## collision shape and material are all built at runtime from an ItemDef so
## no imported meshes are required (see CREDITS.md).

signal destroyed(item_id: String)

const DEBRIS_SCENE := preload("res://scenes/objects/DebrisChunk.tscn")
const DEBRIS_COUNT_MIN := 4
const DEBRIS_COUNT_MAX := 7
const BURN_TICK_INTERVAL := 0.5
const BURN_DAMAGE_PER_TICK := 6.0
const FIRE_SPREAD_RADIUS := 0.7

const TORQUE_FACTOR := 0.55
const DENT_TARGET_SCALE := Vector3(0.9, 0.82, 0.9)
const HEALTH_BAR_WIDTH := 0.5
const HEALTH_BAR_HEIGHT := 0.08

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $Collision
@onready var fire_particles: GPUParticles3D = $FireParticles

var item_id: String = ""
var max_health: float = 100.0
var health: float = 100.0
var is_burning: bool = false

var _item_def: ItemDef
var _last_hit_dir := Vector3.ZERO

var _material: StandardMaterial3D
var _burn_timer: Timer

var _permanent_scale := Vector3.ONE
var _deform_tween: Tween

## Visual-only container so deform squashing never touches the collision
## shape. mesh_instance (the plain single-primitive mesh) gets reparented
## under this in _ready(); composite items add their extra parts here too.
var visual_root: Node3D

var smoke_particles: GPUParticles3D
var fire_light: OmniLight3D
var _fire_audio: AudioStreamPlayer3D

var health_bar_root: Node3D
var health_bar_fg_pivot: Node3D
var _health_bar_fg_material: StandardMaterial3D
var _health_bar_offset_y := 0.6

func _ready() -> void:
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)
	remove_child(mesh_instance)
	visual_root.add_child(mesh_instance)

	_setup_fire_particles()
	_setup_smoke_particles()
	_setup_fire_light()
	_setup_fire_audio()
	_build_health_bar()

func _process(_delta: float) -> void:
	if health_bar_root:
		health_bar_root.global_position = global_position + Vector3(0, _health_bar_offset_y, 0)
	if is_burning and fire_light:
		var t := Time.get_ticks_msec() / 1000.0
		fire_light.light_energy = 1.1 + sin(t * 18.0 + float(get_instance_id() % 100)) * 0.35 + randf_range(-0.1, 0.1)

func setup(def: ItemDef) -> void:
	item_id = def.id
	max_health = def.health
	health = def.health
	mass = def.mass
	_item_def = def
	_last_hit_dir = Vector3.ZERO

	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = def.friction
	phys_mat.bounce = def.bounce
	physics_material_override = phys_mat

	_material = StandardMaterial3D.new()
	_material.roughness = 0.7
	if def.custom_texture:
		_material.albedo_texture = def.custom_texture
		_material.albedo_color = Color(1, 1, 1)
	else:
		_material.albedo_color = def.color

	_build_collision_shape(def)
	_build_visual(def)

	_health_bar_offset_y = def.size.y * 0.5 + 0.22
	if health_bar_root:
		health_bar_root.global_position = global_position + Vector3(0, _health_bar_offset_y, 0)

func _build_collision_shape(def: ItemDef) -> void:
	var half := def.size * 0.5
	match def.mesh_type:
		ItemDef.MeshType.CYLINDER:
			var cshape := CylinderShape3D.new()
			cshape.radius = half.x
			cshape.height = def.size.y
			collision_shape.shape = cshape
		ItemDef.MeshType.SPHERE:
			var sshape := SphereShape3D.new()
			sshape.radius = half.x
			collision_shape.shape = sshape
		_: # BOX and PLANE both use a box shape; PLANE is just a thin box
			var bshape := BoxShape3D.new()
			bshape.size = def.size
			collision_shape.shape = bshape

## Dispatches to a bespoke multi-part composite for the item ids that need a
## silhouette a single primitive can't give (a monitor needs a screen, a
## plate stack needs actual plates...). Everything else falls back to the
## original single-primitive mesh. All composite parts stay within the
## item's def.size bounding box so they never poke outside the (unchanged,
## simple-shape) collision volume above.
func _build_visual(def: ItemDef) -> void:
	mesh_instance.hide()
	mesh_instance.mesh = null
	if def.mesh_type == ItemDef.MeshType.PLANE and def.custom_texture:
		_build_picture_frame(def)
		return
	match def.id:
		"monitor":
			_build_monitor(def)
		"old_tv":
			_build_old_tv(def)
		"plate_stack":
			_build_plate_stack(def)
		"chair":
			_build_chair(def)
		"guitar":
			_build_guitar(def)
		"trophy":
			_build_trophy(def)
		"filing_cabinet":
			_build_filing_cabinet(def)
		"vase":
			_build_vase(def)
		"wine_glass":
			_build_wine_glass(def)
		"traffic_cone":
			_build_traffic_cone(def)
		"bowling_pin":
			_build_bowling_pin(def)
		"book_stack":
			_build_book_stack(def)
		"desk_lamp":
			_build_desk_lamp(def)
		"glass_bottle":
			_build_glass_bottle(def)
		"mug":
			_build_mug(def)
		"piggy_bank":
			_build_piggy_bank(def)
		"toaster":
			_build_toaster(def)
		"crate":
			_build_crate(def)
		"cardboard_box":
			_build_cardboard_box(def)
		"watermelon":
			_build_watermelon(def)
		"pumpkin":
			_build_pumpkin(def)
		"pinata":
			_build_pinata(def)
		"boombox":
			_build_boombox(def)
		"gumball_machine":
			_build_gumball_machine(def)
		_:
			_build_generic_primitive(def)

func _build_generic_primitive(def: ItemDef) -> void:
	mesh_instance.show()
	var half := def.size * 0.5
	match def.mesh_type:
		ItemDef.MeshType.CYLINDER:
			var cyl := CylinderMesh.new()
			cyl.top_radius = half.x
			cyl.bottom_radius = half.x
			cyl.height = def.size.y
			mesh_instance.mesh = cyl
		ItemDef.MeshType.SPHERE:
			var sph := SphereMesh.new()
			sph.radius = half.x
			sph.height = def.size.x
			mesh_instance.mesh = sph
		_:
			var box := BoxMesh.new()
			box.size = def.size
			mesh_instance.mesh = box
	mesh_instance.set_surface_override_material(0, _material)

## A custom-image item ("poster") gets a wooden frame border around its
## canvas instead of a bare textured quad, so it reads as an actual picture
## frame hanging in the room rather than a floating photo.
func _build_picture_frame(def: ItemDef) -> void:
	var half := def.size * 0.5
	var frame_thickness: float = def.size.x * 0.08
	var frame_depth: float = def.size.z

	var canvas := _make_part(BoxMesh.new())
	(canvas.mesh as BoxMesh).size = Vector3(def.size.x - frame_thickness * 2.0, def.size.y - frame_thickness * 2.0, frame_depth * 0.4)
	canvas.set_surface_override_material(0, _material)

	var frame_mat := _make_accent_material(Color(0.35, 0.24, 0.14))
	var top := _make_part(BoxMesh.new())
	(top.mesh as BoxMesh).size = Vector3(def.size.x, frame_thickness, frame_depth)
	top.position = Vector3(0, half.y - frame_thickness * 0.5, 0)
	top.set_surface_override_material(0, frame_mat)

	var bottom := _make_part(BoxMesh.new())
	(bottom.mesh as BoxMesh).size = Vector3(def.size.x, frame_thickness, frame_depth)
	bottom.position = Vector3(0, -half.y + frame_thickness * 0.5, 0)
	bottom.set_surface_override_material(0, frame_mat)

	var left := _make_part(BoxMesh.new())
	(left.mesh as BoxMesh).size = Vector3(frame_thickness, def.size.y - frame_thickness * 2.0, frame_depth)
	left.position = Vector3(-half.x + frame_thickness * 0.5, 0, 0)
	left.set_surface_override_material(0, frame_mat)

	var right := _make_part(BoxMesh.new())
	(right.mesh as BoxMesh).size = Vector3(frame_thickness, def.size.y - frame_thickness * 2.0, frame_depth)
	right.position = Vector3(half.x - frame_thickness * 0.5, 0, 0)
	right.set_surface_override_material(0, frame_mat)

func _make_part(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	visual_root.add_child(mi)
	return mi

func _make_accent_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	return mat

func _build_monitor(def: ItemDef) -> void:
	var half := def.size * 0.5
	var bezel := _make_part(BoxMesh.new())
	(bezel.mesh as BoxMesh).size = Vector3(def.size.x, def.size.y, def.size.z * 0.7)
	bezel.set_surface_override_material(0, _material)

	var screen := _make_part(BoxMesh.new())
	(screen.mesh as BoxMesh).size = Vector3(def.size.x * 0.85, def.size.y * 0.78, def.size.z * 0.15)
	screen.position = Vector3(0, def.size.y * 0.04, -half.z * 0.65)
	screen.set_surface_override_material(0, _make_accent_material(Color(0.06, 0.09, 0.11)))

func _build_old_tv(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	var screen := _make_part(BoxMesh.new())
	(screen.mesh as BoxMesh).size = Vector3(def.size.x * 0.7, def.size.y * 0.6, 0.02)
	screen.position = Vector3(0, half.y * 0.15, -half.z + 0.03)
	screen.set_surface_override_material(0, _make_accent_material(Color(0.08, 0.1, 0.12)))

	var panel := _make_part(BoxMesh.new())
	(panel.mesh as BoxMesh).size = Vector3(def.size.x * 0.7, def.size.y * 0.12, 0.02)
	panel.position = Vector3(0, -half.y * 0.6, -half.z + 0.03)
	panel.set_surface_override_material(0, _make_accent_material(Color(0.3, 0.3, 0.32)))

func _build_plate_stack(def: ItemDef) -> void:
	var half := def.size * 0.5
	var plate_count := 6
	var plate_h: float = def.size.y / float(plate_count) * 0.7
	var gap: float = def.size.y / float(plate_count)
	var start_y := -half.y + plate_h * 0.5
	for i in range(plate_count):
		var plate := _make_part(CylinderMesh.new())
		var cyl := plate.mesh as CylinderMesh
		cyl.top_radius = half.x * 0.95
		cyl.bottom_radius = half.x * 0.95
		cyl.height = plate_h
		plate.position = Vector3(randf_range(-0.012, 0.012), start_y + gap * i, randf_range(-0.012, 0.012))
		plate.rotation.y = randf_range(0.0, TAU)
		plate.set_surface_override_material(0, _material)

func _build_chair(def: ItemDef) -> void:
	var half := def.size * 0.5
	var seat_h: float = def.size.y * 0.1
	var seat_y := 0.0

	var seat := _make_part(BoxMesh.new())
	(seat.mesh as BoxMesh).size = Vector3(def.size.x, seat_h, def.size.z)
	seat.position = Vector3(0, seat_y, 0)
	seat.set_surface_override_material(0, _material)

	var back_h: float = half.y - seat_y
	var back := _make_part(BoxMesh.new())
	(back.mesh as BoxMesh).size = Vector3(def.size.x, back_h, def.size.z * 0.15)
	back.position = Vector3(0, seat_y + back_h * 0.5 + seat_h * 0.5, -half.z + def.size.z * 0.075)
	back.set_surface_override_material(0, _material)

	var leg_h: float = half.y - seat_h * 0.5
	var accent := _make_accent_material(def.color.darkened(0.25))
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var leg := _make_part(CylinderMesh.new())
			var cyl := leg.mesh as CylinderMesh
			cyl.top_radius = def.size.x * 0.06
			cyl.bottom_radius = def.size.x * 0.05
			cyl.height = leg_h
			leg.position = Vector3(x_sign * half.x * 0.75, -half.y + leg_h * 0.5, z_sign * half.z * 0.75)
			leg.set_surface_override_material(0, accent)

func _build_guitar(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body_h: float = def.size.y * 0.42
	var body := _make_part(CylinderMesh.new())
	var body_cyl := body.mesh as CylinderMesh
	body_cyl.top_radius = half.x
	body_cyl.bottom_radius = half.x
	body_cyl.height = def.size.z
	body.rotation.x = deg_to_rad(90.0)
	body.position = Vector3(0, -half.y + body_h * 0.5, 0)
	body.set_surface_override_material(0, _material)

	var neck_h: float = def.size.y - body_h
	var accent := _make_accent_material(def.color.darkened(0.35))

	var neck := _make_part(BoxMesh.new())
	(neck.mesh as BoxMesh).size = Vector3(def.size.x * 0.22, neck_h, def.size.z * 0.5)
	neck.position = Vector3(0, -half.y + body_h + neck_h * 0.5, 0)
	neck.set_surface_override_material(0, accent)

	var head := _make_part(BoxMesh.new())
	(head.mesh as BoxMesh).size = Vector3(def.size.x * 0.4, neck_h * 0.12, def.size.z * 0.6)
	head.position = Vector3(0, half.y - neck_h * 0.06, 0)
	head.set_surface_override_material(0, accent)

func _build_trophy(def: ItemDef) -> void:
	var half := def.size * 0.5
	var cup_h: float = def.size.y * 0.4
	var stem_h: float = def.size.y * 0.35
	var base_h: float = def.size.y - cup_h - stem_h
	var accent := _make_accent_material(def.color.darkened(0.3))

	var base := _make_part(CylinderMesh.new())
	var base_cyl := base.mesh as CylinderMesh
	base_cyl.top_radius = half.x * 0.85
	base_cyl.bottom_radius = half.x * 0.85
	base_cyl.height = base_h
	base.position = Vector3(0, -half.y + base_h * 0.5, 0)
	base.set_surface_override_material(0, accent)

	var stem := _make_part(CylinderMesh.new())
	var stem_cyl := stem.mesh as CylinderMesh
	stem_cyl.top_radius = half.x * 0.18
	stem_cyl.bottom_radius = half.x * 0.18
	stem_cyl.height = stem_h
	stem.position = Vector3(0, -half.y + base_h + stem_h * 0.5, 0)
	stem.set_surface_override_material(0, accent)

	var cup := _make_part(CylinderMesh.new())
	var cup_cyl := cup.mesh as CylinderMesh
	cup_cyl.top_radius = half.x
	cup_cyl.bottom_radius = half.x * 0.3
	cup_cyl.height = cup_h
	cup.position = Vector3(0, half.y - cup_h * 0.5, 0)
	cup.set_surface_override_material(0, _material)

func _build_filing_cabinet(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	var accent := _make_accent_material(def.color.darkened(0.45))
	var handle_count := 3
	for i in range(handle_count):
		var t := (float(i) + 0.5) / float(handle_count)
		var handle := _make_part(BoxMesh.new())
		(handle.mesh as BoxMesh).size = Vector3(def.size.x * 0.55, def.size.y * 0.03, 0.02)
		handle.position = Vector3(0, half.y - def.size.y * t, -half.z + 0.005)
		handle.set_surface_override_material(0, accent)

## Approximates a curved vase profile with a handful of stacked cone
## segments (narrow base -> wide belly -> narrower neck) instead of one
## straight tube.
func _build_vase(def: ItemDef) -> void:
	var half := def.size * 0.5
	var ratios := [0.45, 1.0, 0.7, 0.5]
	var heights := [0.16, 0.4, 0.28, 0.16]
	var y := -half.y
	for i in range(ratios.size()):
		var seg_h: float = def.size.y * heights[i]
		var next_ratio: float = ratios[i + 1] if i + 1 < ratios.size() else ratios[i] * 0.85
		var part := _make_part(CylinderMesh.new())
		var cyl := part.mesh as CylinderMesh
		cyl.bottom_radius = half.x * ratios[i]
		cyl.top_radius = half.x * next_ratio
		cyl.height = seg_h
		part.position = Vector3(0, y + seg_h * 0.5, 0)
		part.set_surface_override_material(0, _material)
		y += seg_h

func _build_wine_glass(def: ItemDef) -> void:
	var half := def.size * 0.5
	var base_h: float = def.size.y * 0.12
	var stem_h: float = def.size.y * 0.38
	var bowl_h: float = def.size.y - base_h - stem_h

	var base := _make_part(CylinderMesh.new())
	var base_cyl := base.mesh as CylinderMesh
	base_cyl.top_radius = half.x * 0.75
	base_cyl.bottom_radius = half.x * 0.8
	base_cyl.height = base_h
	base.position = Vector3(0, -half.y + base_h * 0.5, 0)
	base.set_surface_override_material(0, _material)

	var stem := _make_part(CylinderMesh.new())
	var stem_cyl := stem.mesh as CylinderMesh
	stem_cyl.top_radius = half.x * 0.12
	stem_cyl.bottom_radius = half.x * 0.12
	stem_cyl.height = stem_h
	stem.position = Vector3(0, -half.y + base_h + stem_h * 0.5, 0)
	stem.set_surface_override_material(0, _material)

	var bowl := _make_part(CylinderMesh.new())
	var bowl_cyl := bowl.mesh as CylinderMesh
	bowl_cyl.bottom_radius = half.x * 0.25
	bowl_cyl.top_radius = half.x
	bowl_cyl.height = bowl_h
	bowl.position = Vector3(0, half.y - bowl_h * 0.5, 0)
	bowl.set_surface_override_material(0, _material)

func _build_traffic_cone(def: ItemDef) -> void:
	var half := def.size * 0.5
	var base_h: float = def.size.y * 0.12
	var cone_h: float = def.size.y - base_h

	var base := _make_part(BoxMesh.new())
	(base.mesh as BoxMesh).size = Vector3(def.size.x * 1.05, base_h, def.size.z * 1.05)
	base.position = Vector3(0, -half.y + base_h * 0.5, 0)
	base.set_surface_override_material(0, _material)

	var cone := _make_part(CylinderMesh.new())
	var cone_cyl := cone.mesh as CylinderMesh
	cone_cyl.bottom_radius = half.x * 0.85
	cone_cyl.top_radius = half.x * 0.12
	cone_cyl.height = cone_h
	cone.position = Vector3(0, -half.y + base_h + cone_h * 0.5, 0)
	cone.set_surface_override_material(0, _material)

	var stripe_mat := _make_accent_material(Color(0.95, 0.95, 0.92))
	for t in [0.42, 0.68]:
		var stripe := _make_part(CylinderMesh.new())
		var stripe_cyl := stripe.mesh as CylinderMesh
		var ring_radius: float = lerp(cone_cyl.bottom_radius, cone_cyl.top_radius, t) * 1.03
		stripe_cyl.top_radius = ring_radius
		stripe_cyl.bottom_radius = ring_radius
		stripe_cyl.height = cone_h * 0.08
		stripe.position = Vector3(0, -half.y + base_h + cone_h * t, 0)
		stripe.set_surface_override_material(0, stripe_mat)

func _build_bowling_pin(def: ItemDef) -> void:
	var half := def.size * 0.5
	var ratios := [0.4, 0.55, 0.95, 0.45, 0.55]
	var heights := [0.14, 0.18, 0.26, 0.18, 0.24]
	var y := -half.y
	var stripe_y := y
	for i in range(ratios.size()):
		var seg_h: float = def.size.y * heights[i]
		var next_ratio: float = ratios[i + 1] if i + 1 < ratios.size() else ratios[i] * 0.6
		var part := _make_part(CylinderMesh.new())
		var cyl := part.mesh as CylinderMesh
		cyl.bottom_radius = half.x * ratios[i]
		cyl.top_radius = half.x * next_ratio
		cyl.height = seg_h
		part.position = Vector3(0, y + seg_h * 0.5, 0)
		part.set_surface_override_material(0, _material)
		y += seg_h
		if i == 3:
			stripe_y = y

	var stripe := _make_part(CylinderMesh.new())
	var stripe_cyl := stripe.mesh as CylinderMesh
	stripe_cyl.top_radius = half.x * 0.5
	stripe_cyl.bottom_radius = half.x * 0.5
	stripe_cyl.height = def.size.y * 0.05
	stripe.position = Vector3(0, stripe_y, 0)
	stripe.set_surface_override_material(0, _make_accent_material(Color(0.75, 0.1, 0.1)))

func _build_book_stack(def: ItemDef) -> void:
	var half := def.size * 0.5
	var book_count := 5
	var palette := [Color(0.55, 0.25, 0.2), Color(0.2, 0.35, 0.5), Color(0.25, 0.45, 0.25), Color(0.6, 0.5, 0.15), Color(0.4, 0.25, 0.5)]
	var book_h: float = def.size.y / float(book_count) * 0.85
	var gap: float = def.size.y / float(book_count)
	var y := -half.y + book_h * 0.5
	for i in range(book_count):
		var book := _make_part(BoxMesh.new())
		var w: float = def.size.x * randf_range(0.85, 1.0)
		var d: float = def.size.z * randf_range(0.85, 1.0)
		(book.mesh as BoxMesh).size = Vector3(w, book_h, d)
		book.position = Vector3(randf_range(-0.01, 0.01), y, randf_range(-0.01, 0.01))
		book.rotation.y = randf_range(-0.08, 0.08)
		var mat: StandardMaterial3D = _material if i == 0 else _make_accent_material(palette[i % palette.size()])
		book.set_surface_override_material(0, mat)
		y += gap

func _build_desk_lamp(def: ItemDef) -> void:
	var half := def.size * 0.5
	var base_h: float = def.size.y * 0.08
	var base := _make_part(CylinderMesh.new())
	var base_cyl := base.mesh as CylinderMesh
	base_cyl.top_radius = half.x * 0.9
	base_cyl.bottom_radius = half.x * 0.9
	base_cyl.height = base_h
	base.position = Vector3(0, -half.y + base_h * 0.5, 0)
	base.set_surface_override_material(0, _material)

	var arm_h: float = def.size.y * 0.62
	var arm := _make_part(CylinderMesh.new())
	var arm_cyl := arm.mesh as CylinderMesh
	arm_cyl.top_radius = def.size.x * 0.05
	arm_cyl.bottom_radius = def.size.x * 0.05
	arm_cyl.height = arm_h
	arm.position = Vector3(0, -half.y + base_h + arm_h * 0.5, 0)
	arm.set_surface_override_material(0, _material)

	var shade_h: float = def.size.y - base_h - arm_h
	var shade := _make_part(CylinderMesh.new())
	var shade_cyl := shade.mesh as CylinderMesh
	shade_cyl.top_radius = half.x * 0.22
	shade_cyl.bottom_radius = half.x * 0.65
	shade_cyl.height = shade_h
	shade.position = Vector3(0, half.y - shade_h * 0.5, 0)
	shade.set_surface_override_material(0, _make_accent_material(Color(0.9, 0.85, 0.68)))

func _build_glass_bottle(def: ItemDef) -> void:
	var half := def.size * 0.5
	var ratios := [0.85, 1.0, 0.3, 0.3]
	var heights := [0.15, 0.5, 0.25, 0.1]
	var y := -half.y
	for i in range(ratios.size()):
		var seg_h: float = def.size.y * heights[i]
		var next_ratio: float = ratios[i + 1] if i + 1 < ratios.size() else ratios[i]
		var part := _make_part(CylinderMesh.new())
		var cyl := part.mesh as CylinderMesh
		cyl.bottom_radius = half.x * ratios[i]
		cyl.top_radius = half.x * next_ratio
		cyl.height = seg_h
		part.position = Vector3(0, y + seg_h * 0.5, 0)
		part.set_surface_override_material(0, _material)
		y += seg_h

func _build_mug(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(CylinderMesh.new())
	var body_cyl := body.mesh as CylinderMesh
	body_cyl.top_radius = half.x * 0.92
	body_cyl.bottom_radius = half.x * 0.85
	body_cyl.height = def.size.y * 0.85
	body.position = Vector3(0, -def.size.y * 0.075, 0)
	body.set_surface_override_material(0, _material)

	var rim := _make_part(CylinderMesh.new())
	var rim_cyl := rim.mesh as CylinderMesh
	rim_cyl.top_radius = half.x * 0.95
	rim_cyl.bottom_radius = half.x * 0.95
	rim_cyl.height = def.size.y * 0.06
	rim.position = Vector3(0, half.y - rim_cyl.height * 0.5, 0)
	rim.set_surface_override_material(0, _material)

	# Handle: three thin box segments forming a squared-off loop on one side.
	# These deliberately poke past the collision cylinder -- a mug handle has
	# to stick out to read as a handle, and it's purely decorative geometry.
	var handle_x := half.x * 0.95
	var handle_h := def.size.y * 0.5
	var handle_top := _make_part(BoxMesh.new())
	(handle_top.mesh as BoxMesh).size = Vector3(def.size.x * 0.18, def.size.y * 0.08, def.size.x * 0.18)
	handle_top.position = Vector3(handle_x, handle_h * 0.5, 0)
	handle_top.set_surface_override_material(0, _material)

	var handle_bottom := _make_part(BoxMesh.new())
	(handle_bottom.mesh as BoxMesh).size = Vector3(def.size.x * 0.18, def.size.y * 0.08, def.size.x * 0.18)
	handle_bottom.position = Vector3(handle_x, -handle_h * 0.5, 0)
	handle_bottom.set_surface_override_material(0, _material)

	var handle_side := _make_part(BoxMesh.new())
	(handle_side.mesh as BoxMesh).size = Vector3(def.size.x * 0.1, handle_h, def.size.x * 0.12)
	handle_side.position = Vector3(handle_x + def.size.x * 0.14, 0, 0)
	handle_side.set_surface_override_material(0, _material)

func _build_piggy_bank(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(SphereMesh.new())
	var body_sph := body.mesh as SphereMesh
	body_sph.radius = half.y
	body_sph.height = half.y * 2.0
	body.scale = Vector3(half.x / half.y, 1.0, half.z / half.y)
	body.set_surface_override_material(0, _material)

	var snout := _make_part(CylinderMesh.new())
	var snout_cyl := snout.mesh as CylinderMesh
	snout_cyl.top_radius = half.y * 0.28
	snout_cyl.bottom_radius = half.y * 0.28
	snout_cyl.height = half.z * 0.35
	snout.rotation.x = deg_to_rad(90.0)
	snout.position = Vector3(0, -half.y * 0.05, -half.z - half.z * 0.1)
	snout.set_surface_override_material(0, _make_accent_material(def.color.darkened(0.1)))

	# Collision uses a uniform sphere of radius half.x (see
	# _build_collision_shape), but the visual body above is squashed to
	# half.y vertically -- legs need to span down to half.x, not half.y, or
	# the whole thing floats above the floor it's actually resting on.
	var leg_mat := _make_accent_material(def.color.darkened(0.15))
	var body_bottom := -half.y
	var ground_y := -half.x
	var leg_h: float = max(body_bottom - ground_y, 0.01)
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var leg := _make_part(CylinderMesh.new())
			var leg_cyl := leg.mesh as CylinderMesh
			leg_cyl.top_radius = half.y * 0.14
			leg_cyl.bottom_radius = half.y * 0.12
			leg_cyl.height = leg_h
			leg.position = Vector3(x_sign * half.x * 0.55, body_bottom - leg_h * 0.5, z_sign * half.z * 0.5)
			leg.set_surface_override_material(0, leg_mat)

	var slot := _make_part(BoxMesh.new())
	(slot.mesh as BoxMesh).size = Vector3(def.size.x * 0.3, def.size.y * 0.03, 0.01)
	slot.position = Vector3(0, half.y * 0.85, 0)
	slot.set_surface_override_material(0, _make_accent_material(Color(0.1, 0.1, 0.1)))

func _build_toaster(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	var slot_mat := _make_accent_material(Color(0.08, 0.08, 0.09))
	for x_sign in [-1.0, 1.0]:
		var slot := _make_part(BoxMesh.new())
		(slot.mesh as BoxMesh).size = Vector3(def.size.x * 0.28, 0.015, def.size.z * 0.5)
		slot.position = Vector3(x_sign * def.size.x * 0.2, half.y + 0.005, 0)
		slot.set_surface_override_material(0, slot_mat)

	var lever := _make_part(BoxMesh.new())
	(lever.mesh as BoxMesh).size = Vector3(0.02, def.size.y * 0.25, 0.03)
	lever.position = Vector3(half.x + 0.005, -half.y * 0.3, 0)
	lever.set_surface_override_material(0, _make_accent_material(Color(0.15, 0.15, 0.16)))

func _build_crate(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	var edge_mat := _make_accent_material(def.color.darkened(0.35))
	var edge_t: float = def.size.x * 0.12
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var post := _make_part(BoxMesh.new())
			(post.mesh as BoxMesh).size = Vector3(edge_t, def.size.y, edge_t)
			post.position = Vector3(x_sign * (half.x - edge_t * 0.5), 0, z_sign * (half.z - edge_t * 0.5))
			post.set_surface_override_material(0, edge_mat)

	for y_sign in [-1.0, 1.0]:
		var rail_y := y_sign * (half.y - edge_t * 0.5)
		for z_sign in [-1.0, 1.0]:
			var rail_x := _make_part(BoxMesh.new())
			(rail_x.mesh as BoxMesh).size = Vector3(def.size.x - edge_t * 2.0, edge_t, edge_t)
			rail_x.position = Vector3(0, rail_y, z_sign * (half.z - edge_t * 0.5))
			rail_x.set_surface_override_material(0, edge_mat)
		for x_sign in [-1.0, 1.0]:
			var rail_z := _make_part(BoxMesh.new())
			(rail_z.mesh as BoxMesh).size = Vector3(edge_t, edge_t, def.size.z - edge_t * 2.0)
			rail_z.position = Vector3(x_sign * (half.x - edge_t * 0.5), rail_y, 0)
			rail_z.set_surface_override_material(0, edge_mat)

	# Diagonal cross planks on the front and back faces
	var plank_len: float = Vector2(def.size.x, def.size.y).length() * 0.92
	for z_sign in [-1.0, 1.0]:
		for tilt in [-1.0, 1.0]:
			var plank := _make_part(BoxMesh.new())
			(plank.mesh as BoxMesh).size = Vector3(plank_len, edge_t * 0.7, 0.02)
			plank.position = Vector3(0, 0, z_sign * (half.z + 0.005))
			plank.rotation.z = tilt * deg_to_rad(38.0)
			plank.set_surface_override_material(0, edge_mat)

func _build_cardboard_box(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	# Top flaps splayed slightly open instead of a sealed flat lid
	var flap_mat := _make_accent_material(def.color.darkened(0.08))
	for x_sign in [-1.0, 1.0]:
		var flap := _make_part(BoxMesh.new())
		(flap.mesh as BoxMesh).size = Vector3(def.size.x * 0.52, 0.02, def.size.z)
		flap.position = Vector3(x_sign * half.x * 0.5, half.y + 0.01, 0)
		flap.rotation.z = x_sign * deg_to_rad(14.0)
		flap.set_surface_override_material(0, flap_mat)

	# Packing tape running over the top and down the front and back faces
	var tape_mat := _make_accent_material(Color(0.82, 0.78, 0.6))
	var tape_top := _make_part(BoxMesh.new())
	(tape_top.mesh as BoxMesh).size = Vector3(def.size.x * 0.16, 0.02, def.size.z * 1.02)
	tape_top.position = Vector3(0, half.y + 0.015, 0)
	tape_top.set_surface_override_material(0, tape_mat)
	for z_sign in [-1.0, 1.0]:
		var tape_side := _make_part(BoxMesh.new())
		(tape_side.mesh as BoxMesh).size = Vector3(def.size.x * 0.16, def.size.y, 0.01)
		tape_side.position = Vector3(0, 0, z_sign * (half.z + 0.005))
		tape_side.set_surface_override_material(0, tape_mat)

func _build_watermelon(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(SphereMesh.new())
	var body_sph := body.mesh as SphereMesh
	body_sph.radius = half.x
	body_sph.height = def.size.y
	body.set_surface_override_material(0, _material)

	# Dark stripes as thin torus rings standing upright around the fruit --
	# each ring is a great circle through the poles, fanned out on Y.
	var stripe_mat := _make_accent_material(Color(0.07, 0.3, 0.11))
	for i in range(4):
		var stripe := _make_part(TorusMesh.new())
		var torus := stripe.mesh as TorusMesh
		torus.inner_radius = half.x * 0.96
		torus.outer_radius = half.x * 1.06
		stripe.rotation = Vector3(0.0, deg_to_rad(45.0 * i), deg_to_rad(90.0))
		stripe.set_surface_override_material(0, stripe_mat)

	var stem_h: float = def.size.y * 0.1
	var stem := _make_part(CylinderMesh.new())
	var stem_cyl := stem.mesh as CylinderMesh
	stem_cyl.top_radius = half.x * 0.05
	stem_cyl.bottom_radius = half.x * 0.07
	stem_cyl.height = stem_h
	stem.position = Vector3(0, half.y + stem_h * 0.4, 0)
	stem.set_surface_override_material(0, _make_accent_material(Color(0.32, 0.24, 0.1)))

func _build_pumpkin(def: ItemDef) -> void:
	var half := def.size * 0.5

	# Body built from overlapping flattened spheres arranged in a ring so it
	# reads as a ribbed pumpkin rather than a plain ball. Lobes are squashed
	# vertically to half.y so the silhouette matches the collision sphere's
	# actual resting height (see _build_collision_shape).
	var lobe_count := 6
	var lobe_mat := _make_accent_material(def.color.darkened(0.12))
	for i in range(lobe_count):
		var angle := TAU * float(i) / float(lobe_count)
		var lobe := _make_part(SphereMesh.new())
		var lobe_sph := lobe.mesh as SphereMesh
		lobe_sph.radius = half.x
		lobe_sph.height = half.x * 2.0
		lobe.scale = Vector3(0.45, half.y / half.x, 1.0)
		lobe.rotation.y = -angle
		lobe.position = Vector3(cos(angle) * half.x * 0.55, 0, sin(angle) * half.x * 0.55)
		lobe.set_surface_override_material(0, lobe_mat)

	var core := _make_part(SphereMesh.new())
	var core_sph := core.mesh as SphereMesh
	core_sph.radius = half.x
	core_sph.height = half.x * 2.0
	core.scale = Vector3(0.72, half.y / half.x, 0.72)
	core.set_surface_override_material(0, _material)

	var stem_h: float = def.size.y * 0.22
	var stem := _make_part(CylinderMesh.new())
	var stem_cyl := stem.mesh as CylinderMesh
	stem_cyl.top_radius = half.x * 0.06
	stem_cyl.bottom_radius = half.x * 0.09
	stem_cyl.height = stem_h
	stem.rotation.z = deg_to_rad(15.0)
	stem.position = Vector3(-stem_h * 0.13, half.y + stem_h * 0.35, 0)
	stem.set_surface_override_material(0, _make_accent_material(Color(0.28, 0.2, 0.09)))

func _build_pinata(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(SphereMesh.new())
	var body_sph := body.mesh as SphereMesh
	body_sph.radius = half.x
	body_sph.height = def.size.y
	body.set_surface_override_material(0, _material)

	# Crepe-paper fringe: bright colored bands wrapped around the body,
	# each following the sphere's cross-section radius at its height.
	var palette := [Color(0.95, 0.85, 0.2), Color(0.2, 0.6, 0.9), Color(0.9, 0.35, 0.15), Color(0.35, 0.75, 0.35), Color(0.65, 0.3, 0.8)]
	var layer_count := 5
	for i in range(layer_count):
		var t := (float(i) + 0.5) / float(layer_count)
		var y := half.y - def.size.y * t
		var ring_r: float = sqrt(maxf(1.0 - pow(y / half.y, 2.0), 0.0)) * half.x
		var layer := _make_part(CylinderMesh.new())
		var cyl := layer.mesh as CylinderMesh
		cyl.top_radius = ring_r * 1.08
		cyl.bottom_radius = ring_r * 1.08
		cyl.height = def.size.y / float(layer_count) * 0.6
		layer.position = Vector3(0, y, 0)
		layer.set_surface_override_material(0, _make_accent_material(palette[i % palette.size()]))

	# Cone ears poking above the fringe -- decorative geometry that pokes
	# past the collision sphere, same deal as the mug handle.
	var ear_mat := _make_accent_material(Color(0.9, 0.85, 0.75))
	for x_sign in [-1.0, 1.0]:
		var ear := _make_part(CylinderMesh.new())
		var ear_cyl := ear.mesh as CylinderMesh
		ear_cyl.top_radius = 0.0
		ear_cyl.bottom_radius = half.x * 0.18
		ear_cyl.height = def.size.y * 0.28
		ear.position = Vector3(x_sign * half.x * 0.42, half.y + def.size.y * 0.08, 0)
		ear.set_surface_override_material(0, ear_mat)

func _build_boombox(def: ItemDef) -> void:
	var half := def.size * 0.5
	var body := _make_part(BoxMesh.new())
	(body.mesh as BoxMesh).size = def.size
	body.set_surface_override_material(0, _material)

	# Twin speakers recessed into the front face
	var speaker_mat := _make_accent_material(def.color.darkened(0.45))
	for x_sign in [-1.0, 1.0]:
		var speaker := _make_part(CylinderMesh.new())
		var speaker_cyl := speaker.mesh as CylinderMesh
		speaker_cyl.top_radius = half.y * 0.62
		speaker_cyl.bottom_radius = half.y * 0.62
		speaker_cyl.height = 0.02
		speaker.rotation.x = deg_to_rad(90.0)
		speaker.position = Vector3(x_sign * def.size.x * 0.27, 0, -half.z - 0.005)
		speaker.set_surface_override_material(0, speaker_mat)

	# Cassette deck panel between the speakers
	var deck := _make_part(BoxMesh.new())
	(deck.mesh as BoxMesh).size = Vector3(def.size.x * 0.34, def.size.y * 0.5, 0.02)
	deck.position = Vector3(0, -def.size.y * 0.05, -half.z - 0.005)
	deck.set_surface_override_material(0, _make_accent_material(Color(0.78, 0.74, 0.58)))

	# Carrying handle arcing over the top
	var handle_mat := _make_accent_material(def.color.darkened(0.25))
	for x_sign in [-1.0, 1.0]:
		var post := _make_part(BoxMesh.new())
		(post.mesh as BoxMesh).size = Vector3(0.03, def.size.y * 0.26, def.size.z * 0.14)
		post.position = Vector3(x_sign * (half.x - 0.02), half.y + def.size.y * 0.13, 0)
		post.set_surface_override_material(0, handle_mat)
	var bar := _make_part(CylinderMesh.new())
	var bar_cyl := bar.mesh as CylinderMesh
	bar_cyl.top_radius = 0.018
	bar_cyl.bottom_radius = 0.018
	bar_cyl.height = def.size.x * 0.92
	bar.rotation.z = deg_to_rad(90.0)
	bar.position = Vector3(0, half.y + def.size.y * 0.26, 0)
	bar.set_surface_override_material(0, handle_mat)

	# Telescoping antenna leaning off one corner (decorative, pokes past the
	# collision box just like the mug handle does).
	var antenna_h: float = def.size.y * 1.5
	var antenna := _make_part(CylinderMesh.new())
	var antenna_cyl := antenna.mesh as CylinderMesh
	antenna_cyl.top_radius = 0.006
	antenna_cyl.bottom_radius = 0.009
	antenna_cyl.height = antenna_h
	antenna.rotation.z = deg_to_rad(-18.0)
	antenna.position = Vector3(half.x * 0.72, half.y + antenna_h * 0.46, half.z * 0.3)
	antenna.set_surface_override_material(0, _make_accent_material(Color(0.55, 0.55, 0.6)))

## Classic red gumball machine: squat base, transparent glass globe with
## brightly colored gumballs piled inside it, domed cap, plus a dispenser
## flap and tilted coin slot on the front of the base.
func _build_gumball_machine(def: ItemDef) -> void:
	var half := def.size * 0.5

	var base_h: float = def.size.y * 0.36
	var base := _make_part(CylinderMesh.new())
	var base_cyl := base.mesh as CylinderMesh
	base_cyl.top_radius = half.x * 0.92
	base_cyl.bottom_radius = half.x * 0.98
	base_cyl.height = base_h
	base.position = Vector3(0, -half.y + base_h * 0.5, 0)
	base.set_surface_override_material(0, _material)

	# Glass globe bulging out of the base top -- see-through so the gumballs
	# below read through it.
	var glass_mat := _make_accent_material(Color(0.75, 0.9, 0.95, 0.38))
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.15
	glass_mat.metallic = 0.1
	var dome_r: float = half.x * 0.88
	var dome_y: float = -half.y + base_h + dome_r * 0.85
	var dome := _make_part(SphereMesh.new())
	var dome_sph := dome.mesh as SphereMesh
	dome_sph.radius = dome_r
	dome_sph.height = dome_r * 2.0
	dome.position = Vector3(0, dome_y, 0)
	dome.set_surface_override_material(0, glass_mat)

	# Decorative gumballs clustered in the bottom of the globe; they stay
	# inside the collision volume so they never poke out.
	var gumball_palette := [Color(0.95, 0.3, 0.3), Color(0.3, 0.6, 0.95), Color(0.95, 0.8, 0.25), Color(0.4, 0.8, 0.4), Color(0.9, 0.5, 0.85)]
	for offset in [Vector3(-0.05, 0.0, -0.04), Vector3(0.05, 0.0, -0.04), Vector3(0.0, 0.0, 0.06), Vector3(-0.03, 0.05, 0.02), Vector3(0.04, 0.05, 0.03), Vector3(0.0, 0.09, -0.01)]:
		var ball := _make_part(SphereMesh.new())
		var ball_sph := ball.mesh as SphereMesh
		ball_sph.radius = dome_r * 0.28
		ball_sph.height = dome_r * 0.56
		ball.position = Vector3(0, dome_y, 0) + offset
		ball.set_surface_override_material(0, _make_accent_material(gumball_palette.pick_random()))

	# Red cap sealing the top of the globe.
	var cap_h: float = def.size.y * 0.07
	var cap := _make_part(CylinderMesh.new())
	var cap_cyl := cap.mesh as CylinderMesh
	cap_cyl.top_radius = dome_r * 0.32
	cap_cyl.bottom_radius = dome_r * 0.42
	cap_cyl.height = cap_h
	cap.position = Vector3(0, dome_y + dome_r * 0.85 + cap_h * 0.4, 0)
	cap.set_surface_override_material(0, _make_accent_material(_material.albedo_color.darkened(0.1)))

	# Dispenser flap and coin slot on the base front.
	var flap := _make_part(BoxMesh.new())
	(flap.mesh as BoxMesh).size = Vector3(half.x * 0.8, base_h * 0.4, 0.02)
	flap.position = Vector3(0, -half.y + base_h * 0.5, -half.z - 0.005)
	flap.set_surface_override_material(0, _make_accent_material(Color(0.12, 0.1, 0.1)))

	var slot := _make_part(BoxMesh.new())
	(slot.mesh as BoxMesh).size = Vector3(half.x * 0.22, 0.015, 0.012)
	slot.position = Vector3(0, -half.y + base_h * 0.82, -half.x * 0.92)
	slot.rotation.x = deg_to_rad(-20.0)
	slot.set_surface_override_material(0, _make_accent_material(Color(0.12, 0.1, 0.1)))

## impulse is applied at the object's center of mass unless world_point is given.
func apply_hit(damage: float, impulse: Vector3, world_point: Vector3 = Vector3.ZERO, has_point: bool = false) -> void:
	if not is_inside_tree() or health <= 0.0:
		return
	health = max(health - damage, 0.0)

	if impulse.length_squared() > 0.0001:
		_last_hit_dir = impulse.normalized()
		if has_point:
			apply_impulse(impulse, world_point - global_position)
		else:
			apply_central_impulse(impulse)
		var torque_axis := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		apply_torque_impulse(torque_axis * impulse.length() * TORQUE_FACTOR)
		Sfx.play_hit(global_position, impulse.length() / 10.0)

	_apply_damage_feedback(damage)
	_update_health_bar()

	if health <= 0.0:
		_destroy()

func ignite() -> void:
	if is_burning or health <= 0.0:
		return
	is_burning = true
	fire_particles.emitting = true
	smoke_particles.emitting = true
	if _fire_audio:
		_fire_audio.play()
	_burn_timer = Timer.new()
	_burn_timer.wait_time = BURN_TICK_INTERVAL
	_burn_timer.autostart = true
	_burn_timer.timeout.connect(_on_burn_tick)
	add_child(_burn_timer)

func _on_burn_tick() -> void:
	apply_hit(BURN_DAMAGE_PER_TICK, Vector3.ZERO)
	_try_spread_fire()

func _try_spread_fire() -> void:
	for body in _find_nearby_destructibles(FIRE_SPREAD_RADIUS):
		if not body.is_burning and body.health > 0.0:
			body.ignite()

func _find_nearby_destructibles(radius: float) -> Array:
	var space_state := get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position)
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var results := space_state.intersect_shape(params, 16)
	var out := []
	for r in results:
		var collider = r.get("collider")
		if collider and collider != self and is_instance_valid(collider) and collider is Destructible:
			out.append(collider)
	return out

## Squash-and-stretch hit reaction plus a permanent dent/darken that
## accumulates with damage, so worn-down props visibly look it before they break.
func _apply_damage_feedback(damage: float) -> void:
	var damage_step: float = clamp(damage / max_health, 0.0, 1.0)
	var damage_fraction: float = 1.0 - (health / max_health)

	_permanent_scale = Vector3.ONE.lerp(DENT_TARGET_SCALE, damage_fraction)
	if _material:
		_material.albedo_color = _material.albedo_color.lerp(Color(0.12, 0.11, 0.1), damage_step * 0.35)
		_material.emission_enabled = true
		_material.emission = Color(1.0, 0.85, 0.6)
		_material.emission_energy_multiplier = 1.5

	_squash_and_recover(damage_step)

func _squash_and_recover(damage_step: float) -> void:
	if _deform_tween:
		_deform_tween.kill()
	var amount: float = lerp(0.06, 0.3, clamp(damage_step * 3.0, 0.0, 1.0))
	visual_root.scale = _permanent_scale * Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount)
	_deform_tween = create_tween()
	_deform_tween.tween_property(visual_root, "scale", _permanent_scale, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _material:
		_deform_tween.parallel().tween_property(_material, "emission_energy_multiplier", 0.0, 0.18)

func _update_health_bar() -> void:
	if not health_bar_fg_pivot:
		return
	var fraction: float = clamp(health / max_health, 0.0, 1.0)
	if fraction < 0.999:
		health_bar_root.visible = true
	health_bar_fg_pivot.scale.x = max(fraction, 0.001)
	health_bar_fg_pivot.position.x = -HEALTH_BAR_WIDTH * 0.5 * (1.0 - fraction)
	var bar_color: Color
	if fraction >= 0.5:
		bar_color = Color(0.95, 0.85, 0.15).lerp(Color(0.2, 0.85, 0.25), (fraction - 0.5) * 2.0)
	else:
		bar_color = Color(0.85, 0.15, 0.15).lerp(Color(0.95, 0.85, 0.15), fraction * 2.0)
	_health_bar_fg_material.albedo_color = bar_color

func _destroy() -> void:
	if _burn_timer:
		_burn_timer.stop()
	if _deform_tween:
		_deform_tween.kill()
	Sfx.play_break(global_position)
	_spawn_debris()
	destroyed.emit(item_id)
	queue_free()

## Breaks the object into chunks that actually look like it cracked apart:
## fragment sizes are derived from the item's bounding box, colors are sampled
## from the real materials of its visual parts, and chunks launch mostly along
## the direction of the last hit (plus spread) instead of pure random.
func _spawn_debris() -> void:
	var parent := get_parent()
	if not parent:
		return
	var palette := _collect_part_colors()
	var obj_size := _item_def.size if _item_def else Vector3(0.5, 0.5, 0.5)
	var half := obj_size * 0.5
	var volume: float = obj_size.x * obj_size.y * obj_size.z
	var count := clampi(int(volume * 40.0), DEBRIS_COUNT_MIN, DEBRIS_COUNT_MAX * 2)

	# Chunks fly away from the face that was struck; fall back to a random
	# horizontal direction for kills with no impact impulse (e.g. burning).
	var push := _last_hit_dir
	if push.length_squared() < 0.001:
		push = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()

	for i in range(count):
		var chunk := DEBRIS_SCENE.instantiate()
		parent.add_child(chunk)
		chunk.global_position = global_position + push * half.length() * randf_range(0.2, 0.6) + Vector3(
			randf_range(-half.x, half.x) * 0.5,
			randf_range(0.0, half.y),
			randf_range(-half.z, half.z) * 0.5
		)
		chunk.setup(_fragment_size(half), palette.pick_random(), _fragment_shape())
		chunk.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		var spread := Vector3(randf_range(-1.0, 1.0), randf_range(0.4, 1.2), randf_range(-1.0, 1.0)).normalized()
		chunk.apply_impulse((push * randf_range(0.7, 1.6) + spread * 0.6) * (mass * 0.25 + 0.4))

## Samples the albedo color of every visible composite part so debris reuses
## the object's actual palette instead of one flat fallback color.
func _collect_part_colors() -> Array[Color]:
	var colors: Array[Color] = []
	for child in visual_root.get_children():
		if child is MeshInstance3D:
			var mat := child.get_surface_override_material(0)
			if mat is StandardMaterial3D:
				colors.append(mat.albedo_color)
	if colors.is_empty():
		colors.append(_material.albedo_color if _material else Color(0.6, 0.6, 0.6))
	return colors

## Random sub-rectangle of the object's bounds -- bigger objects shed bigger
## chunks, and the mix of aspect ratios keeps the rubble from looking uniform.
func _fragment_size(half: Vector3) -> Vector3:
	return Vector3(
		half.x * randf_range(0.35, 0.85),
		half.y * randf_range(0.35, 0.85),
		half.z * randf_range(0.35, 0.85)
	)

func _fragment_shape() -> int:
	var roll := randf()
	if roll < 0.55:
		return DebrisChunk.Shape.BOX
	if roll < 0.8:
		return DebrisChunk.Shape.CYLINDER
	return DebrisChunk.Shape.SPHERE

func _make_fire_gradient() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color(1.0, 0.95, 0.6, 1.0),
		Color(1.0, 0.55, 0.1, 1.0),
		Color(0.8, 0.15, 0.05, 0.6),
		Color(0.3, 0.05, 0.05, 0.0),
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	return tex

func _setup_fire_particles() -> void:
	fire_particles.emitting = false
	fire_particles.amount = 24
	fire_particles.lifetime = 0.6
	fire_particles.one_shot = false

	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	var fire_mat := StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fire_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fire_mat.vertex_color_use_as_albedo = true
	quad.material = fire_mat
	fire_particles.draw_pass_1 = quad

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.gravity = Vector3(0, 0.8, 0)
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.6
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = _make_fire_gradient()
	fire_particles.process_material = pm

func _setup_smoke_particles() -> void:
	smoke_particles = GPUParticles3D.new()
	smoke_particles.name = "SmokeParticles"
	add_child(smoke_particles)
	smoke_particles.emitting = false
	smoke_particles.amount = 14
	smoke_particles.lifetime = 1.6
	smoke_particles.one_shot = false

	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke_mat.vertex_color_use_as_albedo = true
	quad.material = smoke_mat
	smoke_particles.draw_pass_1 = quad

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.gravity = Vector3(0, 0.35, 0)
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.8
	pm.scale_min = 0.8
	pm.scale_max = 1.8

	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color(0.5, 0.5, 0.5, 0.5),
		Color(0.3, 0.3, 0.3, 0.3),
		Color(0.15, 0.15, 0.15, 0.0),
	])
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	pm.color_ramp = tex
	smoke_particles.process_material = pm

func _setup_fire_light() -> void:
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.5, 0.15)
	fire_light.light_energy = 0.0
	fire_light.omni_range = 2.5
	add_child(fire_light)

func _setup_fire_audio() -> void:
	_fire_audio = AudioStreamPlayer3D.new()
	_fire_audio.stream = Sfx.get_fire_loop_stream()
	_fire_audio.volume_db = -14.0
	_fire_audio.max_distance = 10.0
	_fire_audio.autoplay = false
	add_child(_fire_audio)

func _build_health_bar() -> void:
	health_bar_root = Node3D.new()
	health_bar_root.name = "HealthBar"
	health_bar_root.top_level = true
	health_bar_root.visible = false
	add_child(health_bar_root)

	var bg := MeshInstance3D.new()
	var bg_mesh := QuadMesh.new()
	bg_mesh.size = Vector2(HEALTH_BAR_WIDTH + 0.04, HEALTH_BAR_HEIGHT + 0.04)
	bg.mesh = bg_mesh
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.albedo_color = Color(0.05, 0.05, 0.05, 0.85)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.no_depth_test = true
	bg_mat.render_priority = 1
	bg.set_surface_override_material(0, bg_mat)
	health_bar_root.add_child(bg)

	health_bar_fg_pivot = Node3D.new()
	health_bar_root.add_child(health_bar_fg_pivot)

	var fg := MeshInstance3D.new()
	var fg_mesh := QuadMesh.new()
	fg_mesh.size = Vector2(HEALTH_BAR_WIDTH, HEALTH_BAR_HEIGHT)
	fg.mesh = fg_mesh
	_health_bar_fg_material = StandardMaterial3D.new()
	_health_bar_fg_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_health_bar_fg_material.albedo_color = Color(0.2, 0.85, 0.25)
	_health_bar_fg_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_health_bar_fg_material.no_depth_test = true
	_health_bar_fg_material.render_priority = 2
	fg.set_surface_override_material(0, _health_bar_fg_material)
	health_bar_fg_pivot.add_child(fg)
