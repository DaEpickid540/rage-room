extends Node

## The catalogue of things you're allowed to drag into the room and smash.
##
## Every prop is assembled from PartDefs -- primitives with an offset, a
## rotation and a colour -- so a chair actually has legs and a slatted back
## instead of being a brown box. Geometry is still 100% procedural, so there is
## nothing to license or credit (see CREDITS.md).
##
## Conventions used throughout:
##  - sizes are full extents in metres, never radii
##  - a part's offset is relative to the prop's origin, which sits roughly at
##    the middle of the prop so it spins sensibly when hit
##  - .decor() = visible but no collision, for trim, knobs and strings
##  - .hull()  = invisible collision, one cheap shape standing in for a cluster
##    of decorative parts
##  - material_kind decides what the thing shatters into; .with_debris() mixes
##    in extra materials (a CRT sprays plastic *and* glass)

var base_items: Array[ItemDef] = []
var custom_items: Array[ItemDef] = []

var _custom_counter := 0

# --- palette ----------------------------------------------------------------

const OAK := Color(0.60, 0.42, 0.24)
const OAK_DARK := Color(0.40, 0.27, 0.15)
const PINE := Color(0.80, 0.65, 0.42)
const WALNUT := Color(0.30, 0.19, 0.11)
const CARD := Color(0.76, 0.63, 0.44)
const CARD_DARK := Color(0.62, 0.50, 0.34)
const TAPE := Color(0.86, 0.80, 0.66)
const STEEL := Color(0.62, 0.64, 0.68)
const STEEL_DARK := Color(0.34, 0.36, 0.40)
const CHROME := Color(0.84, 0.86, 0.90)
const DARK_PLASTIC := Color(0.14, 0.14, 0.16)
const GREY_PLASTIC := Color(0.70, 0.70, 0.68)
const BEIGE := Color(0.80, 0.76, 0.63)
const SCREEN_OFF := Color(0.06, 0.07, 0.09)
const PORCELAIN := Color(0.95, 0.95, 0.93)
const CLEAR_GLASS := Color(0.82, 0.90, 0.94, 0.32)
const GREEN_GLASS := Color(0.32, 0.52, 0.30, 0.5)
const GOLD := Color(0.88, 0.72, 0.24)
const LED := Color(0.35, 1.0, 0.45)
const BOOK_COLORS := [
	Color(0.65, 0.18, 0.16), Color(0.18, 0.32, 0.55), Color(0.22, 0.45, 0.28),
	Color(0.70, 0.55, 0.18), Color(0.42, 0.22, 0.48), Color(0.75, 0.40, 0.20),
]

func _ready() -> void:
	_build_base_items()

func all_items() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	out.append_array(base_items)
	out.append_array(custom_items)
	return out

func register_custom_image_item(texture: Texture2D, display_name: String) -> ItemDef:
	_custom_counter += 1
	var def := ItemDef.make(
		"custom_%d" % _custom_counter, display_name, "Custom",
		MaterialProfile.Kind.PAPER, 70.0, 3.0,
		[PartDef.box(Vector3(0.9, 0.9, 0.04), Vector3.ZERO, Color.WHITE)]
	).with_physics(0.15, 0.8).with_texture(texture)
	custom_items.append(def)
	return def

# --- part shorthands --------------------------------------------------------

func _box(size: Vector3, at: Vector3, c: Color) -> PartDef:
	return PartDef.box(size, at, c)

func _sph(size: Vector3, at: Vector3, c: Color) -> PartDef:
	return PartDef.sphere(size, at, c)

func _cyl(size: Vector3, at: Vector3, c: Color) -> PartDef:
	return PartDef.cyl(size, at, c)

func _cone(size: Vector3, at: Vector3, c: Color) -> PartDef:
	return PartDef.cone(size, at, c)

func _prism(size: Vector3, at: Vector3, c: Color) -> PartDef:
	return PartDef.prism(size, at, c)

func _ring(outer_d: float, tube_d: float, at: Vector3, c: Color) -> PartDef:
	return PartDef.ring(outer_d, tube_d, at, c)

func _add(id: String, display_name: String, category: String, kind: int,
		health: float, mass: float, parts: Array) -> ItemDef:
	var def := ItemDef.make(id, display_name, category, kind, health, mass, parts)
	base_items.append(def)
	return def

# --- catalogue --------------------------------------------------------------

func _build_base_items() -> void:
	base_items.clear()
	_add_containers()
	_add_furniture()
	_add_electronics()
	_add_appliances()
	_add_glassware()
	_add_food()
	_add_novelties()

func _add_containers() -> void:
	# Solid body first, battens on top of it: slats alone read as an open frame
	# rather than a crate.
	var crate: Array = [
		_box(Vector3(0.63, 0.64, 0.63), Vector3(0, 0.01, 0), OAK).hull(),
		_box(Vector3(0.56, 0.56, 0.56), Vector3.ZERO, OAK_DARK).decor(),
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			crate.append(_box(Vector3(0.07, 0.6, 0.07), Vector3(sx * 0.275, 0, sz * 0.275), OAK).decor())
	for y in [-0.18, 0.18]:
		crate.append(_box(Vector3(0.54, 0.16, 0.05), Vector3(0, y, 0.29), OAK).decor())
		crate.append(_box(Vector3(0.54, 0.16, 0.05), Vector3(0, y, -0.29), OAK).decor())
		crate.append(_box(Vector3(0.05, 0.16, 0.54), Vector3(0.29, y, 0), OAK).decor())
		crate.append(_box(Vector3(0.05, 0.16, 0.54), Vector3(-0.29, y, 0), OAK).decor())
	for x in [-0.2, 0.0, 0.2]:
		crate.append(_box(Vector3(0.17, 0.05, 0.6), Vector3(x, 0.3, 0), PINE).decor())
	_add("crate", "Wooden Crate", "Containers", MaterialProfile.Kind.WOOD, 140.0, 8.0, crate)

	_add("cardboard_box", "Cardboard Box", "Containers", MaterialProfile.Kind.PAPER, 60.0, 2.0, [
		_box(Vector3(0.5, 0.5, 0.5), Vector3.ZERO, CARD).hull(),
		_box(Vector3(0.5, 0.5, 0.02), Vector3(0, 0, 0.24), CARD).decor(),
		_box(Vector3(0.5, 0.5, 0.02), Vector3(0, 0, -0.24), CARD_DARK).decor(),
		_box(Vector3(0.02, 0.5, 0.5), Vector3(0.24, 0, 0), CARD_DARK).decor(),
		_box(Vector3(0.02, 0.5, 0.5), Vector3(-0.24, 0, 0), CARD).decor(),
		_box(Vector3(0.5, 0.02, 0.5), Vector3(0, -0.24, 0), CARD_DARK).decor(),
		_box(Vector3(0.5, 0.22, 0.02), Vector3(0, 0.34, 0.303), CARD).rot(35, 0, 0).decor(),
		_box(Vector3(0.5, 0.22, 0.02), Vector3(0, 0.34, -0.303), CARD).rot(-35, 0, 0).decor(),
		_box(Vector3(0.02, 0.22, 0.5), Vector3(0.303, 0.34, 0), CARD_DARK).rot(0, 0, -35).decor(),
		_box(Vector3(0.02, 0.22, 0.5), Vector3(-0.303, 0.34, 0), CARD_DARK).rot(0, 0, 35).decor(),
		_box(Vector3(0.07, 0.006, 0.52), Vector3(0, -0.252, 0), TAPE).decor(),
	]).with_physics(0.05, 0.9)

	var pallet: Array = [_box(Vector3(1.0, 0.14, 0.9), Vector3.ZERO, OAK).hull()]
	for z in [-0.39, 0.0, 0.39]:
		pallet.append(_box(Vector3(1.0, 0.025, 0.12), Vector3(0, -0.052, z), PINE).decor())
	for x in [-0.45, 0.0, 0.45]:
		pallet.append(_box(Vector3(0.09, 0.07, 0.9), Vector3(x, 0, 0), OAK_DARK).decor())
	for i in range(6):
		var z: float = -0.39 + i * 0.156
		pallet.append(_box(Vector3(1.0, 0.025, 0.11), Vector3(0, 0.052, z), PINE).decor())
	_add("pallet", "Wooden Pallet", "Containers", MaterialProfile.Kind.WOOD, 200.0, 14.0, pallet)

	_add("barrel", "Steel Drum", "Containers", MaterialProfile.Kind.METAL, 280.0, 30.0, [
		_cyl(Vector3(0.58, 0.86, 0.58), Vector3.ZERO, Color(0.18, 0.36, 0.58)).finish(0.75, 0.45),
		_ring(0.61, 0.045, Vector3(0, -0.28, 0), STEEL_DARK).finish(0.85, 0.4).decor(),
		_ring(0.61, 0.045, Vector3(0, 0.0, 0), STEEL_DARK).finish(0.85, 0.4).decor(),
		_ring(0.61, 0.045, Vector3(0, 0.28, 0), STEEL_DARK).finish(0.85, 0.4).decor(),
		_cyl(Vector3(0.56, 0.03, 0.56), Vector3(0, 0.435, 0), STEEL).finish(0.85, 0.35).decor(),
		_cyl(Vector3(0.56, 0.03, 0.56), Vector3(0, -0.435, 0), STEEL).finish(0.85, 0.35).decor(),
		_cyl(Vector3(0.1, 0.025, 0.1), Vector3(0.15, 0.455, 0), CHROME).finish(0.9, 0.25).decor(),
	]).with_physics(0.2, 0.7)

	_add("trash_can", "Trash Can", "Containers", MaterialProfile.Kind.METAL, 120.0, 8.0, [
		_cyl(Vector3(0.36, 0.55, 0.36), Vector3.ZERO, STEEL).tapered(1.22).finish(0.8, 0.45),
		_ring(0.46, 0.035, Vector3(0, 0.275, 0), STEEL_DARK).finish(0.85, 0.4).decor(),
		_cyl(Vector3(0.46, 0.03, 0.46), Vector3(0, 0.31, 0), STEEL).finish(0.8, 0.45).decor(),
		_cyl(Vector3(0.09, 0.05, 0.09), Vector3(0, 0.345, 0), STEEL_DARK).finish(0.85, 0.4).decor(),
		_ring(0.11, 0.022, Vector3(0.2, 0.1, 0), STEEL_DARK).rot(90, 0, 0).finish(0.85, 0.4).decor(),
		_ring(0.11, 0.022, Vector3(-0.2, 0.1, 0), STEEL_DARK).rot(90, 0, 0).finish(0.85, 0.4).decor(),
	]).with_physics(0.25, 0.6)

	_add("traffic_cone", "Traffic Cone", "Containers", MaterialProfile.Kind.PLASTIC, 40.0, 3.0, [
		_box(Vector3(0.34, 0.035, 0.34), Vector3(0, -0.24, 0), Color(0.85, 0.32, 0.08)),
		_cyl(Vector3(0.26, 0.5, 0.26), Vector3(0, 0.03, 0), Color(0.95, 0.38, 0.08)).tapered(0.14),
		_cyl(Vector3(0.177, 0.06, 0.177), Vector3(0, 0.01, 0), Color(0.95, 0.95, 0.93)).tapered(0.84).decor(),
		_cyl(Vector3(0.129, 0.05, 0.129), Vector3(0, 0.115, 0), Color(0.95, 0.95, 0.93)).tapered(0.82).decor(),
	]).with_physics(0.35, 0.6)

	_add("fire_extinguisher", "Fire Extinguisher", "Containers", MaterialProfile.Kind.METAL, 110.0, 7.0, [
		_cyl(Vector3(0.2, 0.5, 0.2), Vector3.ZERO, Color(0.72, 0.11, 0.09)).finish(0.6, 0.4),
		_sph(Vector3(0.2, 0.16, 0.2), Vector3(0, 0.28, 0), Color(0.72, 0.11, 0.09)).finish(0.6, 0.4),
		_sph(Vector3(0.2, 0.1, 0.2), Vector3(0, -0.25, 0), Color(0.62, 0.09, 0.08)).finish(0.6, 0.4).decor(),
		_cyl(Vector3(0.065, 0.06, 0.065), Vector3(0, 0.37, 0), CHROME).finish(0.9, 0.25).decor(),
		_box(Vector3(0.16, 0.05, 0.07), Vector3(0, 0.41, 0), STEEL_DARK).finish(0.85, 0.35).decor(),
		_box(Vector3(0.15, 0.022, 0.04), Vector3(0.02, 0.455, 0), CHROME).rot(0, 0, -8).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.03, 0.34, 0.03), Vector3(0.14, 0.1, 0.06), DARK_PLASTIC).rot(14, 0, 22).decor(),
		_cone(Vector3(0.08, 0.11, 0.08), Vector3(0.21, -0.09, 0.09), DARK_PLASTIC).rot(0, 0, 130).decor(),
		_cyl(Vector3(0.05, 0.012, 0.05), Vector3(-0.07, 0.4, 0.03), CHROME).rot(90, 0, 0).finish(0.9, 0.2).decor(),
		_box(Vector3(0.13, 0.15, 0.006), Vector3(0, 0.02, 0.101), Color(0.94, 0.92, 0.86)).decor(),
	]).with_physics(0.2, 0.6)

func _add_furniture() -> void:
	var chair: Array = [
		_box(Vector3(0.44, 0.05, 0.44), Vector3.ZERO, OAK),
		_box(Vector3(0.42, 0.06, 0.05), Vector3(0, 0.55, 0.19), OAK),
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			chair.append(_cyl(Vector3(0.05, 0.44, 0.05), Vector3(sx * 0.17, -0.245, sz * 0.17), OAK_DARK))
		chair.append(_box(Vector3(0.05, 0.52, 0.05), Vector3(sx * 0.17, 0.28, 0.19), OAK))
		chair.append(_box(Vector3(0.34, 0.035, 0.035), Vector3(0, -0.35, sx * 0.17), OAK_DARK).decor())
	for y in [0.14, 0.3, 0.46]:
		chair.append(_box(Vector3(0.34, 0.07, 0.03), Vector3(0, y, 0.19), PINE).decor())
	_add("chair", "Wooden Chair", "Furniture", MaterialProfile.Kind.WOOD, 180.0, 9.0, chair)

	var office: Array = [
		_box(Vector3(0.46, 0.09, 0.44), Vector3.ZERO, DARK_PLASTIC),
		_box(Vector3(0.42, 0.04, 0.4), Vector3(0, 0.06, 0), Color(0.22, 0.24, 0.3)).decor(),
		_box(Vector3(0.42, 0.5, 0.07), Vector3(0, 0.34, -0.2), DARK_PLASTIC).rot(-8, 0, 0),
		_box(Vector3(0.38, 0.44, 0.04), Vector3(0, 0.34, -0.15), Color(0.22, 0.24, 0.3)).rot(-8, 0, 0).decor(),
		_cyl(Vector3(0.06, 0.3, 0.06), Vector3(0, -0.2, 0), CHROME).finish(0.9, 0.25),
		_cyl(Vector3(0.13, 0.05, 0.13), Vector3(0, -0.37, 0), DARK_PLASTIC).decor(),
	]
	for sx in [-1.0, 1.0]:
		office.append(_cyl(Vector3(0.035, 0.2, 0.035), Vector3(sx * 0.24, 0.1, 0), STEEL_DARK).decor())
		office.append(_box(Vector3(0.06, 0.03, 0.24), Vector3(sx * 0.24, 0.21, -0.02), DARK_PLASTIC).decor())
	for i in range(5):
		var a: float = TAU * i / 5.0
		office.append(_box(Vector3(0.055, 0.035, 0.26), Vector3(sin(a) * 0.13, -0.385, cos(a) * 0.13), DARK_PLASTIC)
			.rot(0, rad_to_deg(a), 0).decor())
		office.append(_sph(Vector3(0.06, 0.06, 0.06), Vector3(sin(a) * 0.25, -0.4, cos(a) * 0.25), Color(0.1, 0.1, 0.11)).decor())
	_add("office_chair", "Office Chair", "Furniture", MaterialProfile.Kind.PLASTIC, 200.0, 12.0, office) \
		.with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.METAL, MaterialProfile.Kind.FABRIC])

	var shelf: Array = [
		_box(Vector3(0.04, 1.6, 0.3), Vector3(-0.38, 0, 0), OAK),
		_box(Vector3(0.04, 1.6, 0.3), Vector3(0.38, 0, 0), OAK),
		_box(Vector3(0.8, 0.04, 0.3), Vector3(0, 0.78, 0), OAK),
		_box(Vector3(0.8, 0.04, 0.3), Vector3(0, -0.78, 0), OAK),
		_box(Vector3(0.8, 1.6, 0.02), Vector3(0, 0, -0.15), OAK_DARK).decor(),
	]
	for y in [-0.39, 0.0, 0.39]:
		shelf.append(_box(Vector3(0.72, 0.035, 0.29), Vector3(0, y, 0), OAK))
	for row in range(2):
		var book_y: float = -0.63 if row == 0 else 0.1475
		for i in range(5):
			var w: float = 0.055 + (i % 3) * 0.014
			var h: float = 0.22 + ((i + row) % 3) * 0.03
			shelf.append(_box(Vector3(w, h, 0.2), Vector3(-0.28 + i * 0.085, book_y - 0.13 + h * 0.5, 0.02),
				BOOK_COLORS[(i + row * 2) % BOOK_COLORS.size()]).decor())
	_add("bookshelf", "Bookshelf", "Furniture", MaterialProfile.Kind.WOOD, 320.0, 30.0, shelf) \
		.with_debris([MaterialProfile.Kind.WOOD, MaterialProfile.Kind.PAPER])

	var cabinet: Array = [
		_box(Vector3(0.5, 1.2, 0.6), Vector3.ZERO, STEEL_DARK).finish(0.7, 0.5),
		_box(Vector3(0.52, 0.02, 0.62), Vector3(0, 0.61, 0), STEEL).finish(0.8, 0.4).decor(),
	]
	for y in [-0.38, 0.0, 0.38]:
		cabinet.append(_box(Vector3(0.46, 0.35, 0.02), Vector3(0, y, 0.31), STEEL).finish(0.7, 0.5).decor())
		cabinet.append(_box(Vector3(0.18, 0.025, 0.03), Vector3(0, y + 0.11, 0.325), CHROME).finish(0.9, 0.25).decor())
		cabinet.append(_box(Vector3(0.09, 0.045, 0.012), Vector3(0, y - 0.08, 0.327), Color(0.9, 0.9, 0.88)).decor())
	_add("filing_cabinet", "Filing Cabinet", "Furniture", MaterialProfile.Kind.METAL, 260.0, 35.0, cabinet) \
		.with_physics(0.05, 0.9).with_debris([MaterialProfile.Kind.METAL, MaterialProfile.Kind.PAPER])

	_add("desk_lamp", "Desk Lamp", "Furniture", MaterialProfile.Kind.METAL, 60.0, 2.5, [
		_cyl(Vector3(0.22, 0.04, 0.22), Vector3(0, -0.3, 0), STEEL_DARK).finish(0.8, 0.4),
		_ring(0.23, 0.02, Vector3(0, -0.283, 0), CHROME).finish(0.9, 0.25).decor(),
		_cyl(Vector3(0.03, 0.32, 0.03), Vector3(0, -0.12, 0), CHROME).finish(0.9, 0.3),
		_cyl(Vector3(0.028, 0.12, 0.028), Vector3(0.025, 0.09, 0), CHROME).rot(0, 0, -25).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.028, 0.12, 0.028), Vector3(0.095, 0.15, 0), CHROME).rot(0, 0, -55).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.028, 0.1, 0.028), Vector3(0.18, 0.17, 0), CHROME).rot(0, 0, -80).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.18, 0.17, 0.18), Vector3(0.28, 0.11, 0), Color(0.85, 0.30, 0.22)).tapered(2.4).rot(0, 0, -160),
		_sph(Vector3(0.07, 0.07, 0.07), Vector3(0.33, 0.04, 0), Color(1.0, 0.94, 0.75)).glow(1.4).decor(),
	]).with_physics(0.2, 0.6)

func _add_electronics() -> void:
	var tv: Array = [
		_box(Vector3(0.66, 0.54, 0.58), Vector3.ZERO, BEIGE),
		_sph(Vector3(0.56, 0.4, 0.12), Vector3(0, 0.02, 0.28), SCREEN_OFF).finish(0.1, 0.15).decor(),
		_box(Vector3(0.13, 0.12, 0.02), Vector3(0.24, -0.2, 0.3), DARK_PLASTIC).decor(),
		_cyl(Vector3(0.05, 0.02, 0.05), Vector3(0.2, -0.2, 0.315), GREY_PLASTIC).rot(90, 0, 0).decor(),
		_cyl(Vector3(0.05, 0.02, 0.05), Vector3(0.28, -0.2, 0.315), GREY_PLASTIC).rot(90, 0, 0).decor(),
		_cyl(Vector3(0.07, 0.04, 0.07), Vector3(0, 0.29, -0.1), STEEL_DARK).decor(),
		_cyl(Vector3(0.012, 0.5, 0.012), Vector3(0.09, 0.42, -0.1), CHROME).rot(0, 0, -32).finish(0.9, 0.25).decor(),
		_cyl(Vector3(0.012, 0.5, 0.012), Vector3(-0.09, 0.42, -0.1), CHROME).rot(0, 0, 32).finish(0.9, 0.25).decor(),
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			tv.append(_cyl(Vector3(0.06, 0.05, 0.06), Vector3(sx * 0.24, -0.29, sz * 0.22), DARK_PLASTIC).decor())
	for y in [-0.24, 0.0, 0.24]:
		tv.append(_box(Vector3(0.58, 0.05, 0.02), Vector3(0, y, 0.295), Color(0.72, 0.68, 0.57)).decor())
	_add("old_tv", "Old CRT TV", "Electronics", MaterialProfile.Kind.PLASTIC, 220.0, 22.0, tv) \
		.with_physics(0.1, 0.75) \
		.with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.GLASS, MaterialProfile.Kind.METAL])

	_add("monitor", "Computer Monitor", "Electronics", MaterialProfile.Kind.PLASTIC, 90.0, 6.0, [
		_box(Vector3(0.56, 0.34, 0.035), Vector3(0, 0.3, 0), DARK_PLASTIC),
		_box(Vector3(0.52, 0.3, 0.008), Vector3(0, 0.31, 0.021), SCREEN_OFF).finish(0.1, 0.12).decor(),
		_box(Vector3(0.56, 0.035, 0.045), Vector3(0, 0.135, 0.005), DARK_PLASTIC).decor(),
		_box(Vector3(0.05, 0.012, 0.006), Vector3(0, 0.135, 0.03), Color(0.5, 0.5, 0.55)).decor(),
		_box(Vector3(0.06, 0.18, 0.05), Vector3(0, 0.06, 0), Color(0.2, 0.2, 0.22)),
		_cyl(Vector3(0.26, 0.025, 0.2), Vector3(0, -0.03, 0), Color(0.2, 0.2, 0.22)),
	]).with_physics(0.1, 0.7).with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.GLASS])

	var laptop: Array = [
		_box(Vector3(0.34, 0.02, 0.24), Vector3.ZERO, Color(0.68, 0.70, 0.73)).finish(0.7, 0.4),
		_box(Vector3(0.29, 0.006, 0.11), Vector3(0, 0.012, -0.04), DARK_PLASTIC).decor(),
		_box(Vector3(0.09, 0.005, 0.06), Vector3(0, 0.013, 0.06), Color(0.55, 0.57, 0.6)).decor(),
		_box(Vector3(0.34, 0.22, 0.012), Vector3(0, 0.116, -0.1485), Color(0.68, 0.70, 0.73)).rot(-15, 0, 0).finish(0.7, 0.4),
		_box(Vector3(0.31, 0.19, 0.004), Vector3(0, 0.1183, -0.1398), SCREEN_OFF).rot(-15, 0, 0).finish(0.1, 0.12).decor(),
	]
	for i in range(4):
		laptop.append(_box(Vector3(0.275, 0.005, 0.017), Vector3(0, 0.016, -0.085 + i * 0.023), Color(0.1, 0.1, 0.11)).decor())
	_add("laptop", "Laptop", "Electronics", MaterialProfile.Kind.METAL, 80.0, 2.2, laptop) \
		.with_physics(0.1, 0.6) \
		.with_debris([MaterialProfile.Kind.METAL, MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.GLASS])

	var keyboard: Array = [
		_box(Vector3(0.44, 0.024, 0.15), Vector3.ZERO, Color(0.22, 0.22, 0.25)),
		_box(Vector3(0.42, 0.008, 0.13), Vector3(0, 0.014, 0), DARK_PLASTIC).decor(),
		_box(Vector3(0.02, 0.006, 0.008), Vector3(0.17, 0.02, -0.06), LED).glow(1.2).decor(),
	]
	for i in range(5):
		keyboard.append(_box(Vector3(0.4, 0.012, 0.019), Vector3(0, 0.023, -0.05 + i * 0.023), Color(0.85, 0.85, 0.83)).decor())
	_add("keyboard", "Mechanical Keyboard", "Electronics", MaterialProfile.Kind.PLASTIC, 45.0, 1.0, keyboard)

	var printer: Array = [
		_box(Vector3(0.44, 0.24, 0.4), Vector3.ZERO, Color(0.88, 0.88, 0.86)),
		_box(Vector3(0.44, 0.03, 0.38), Vector3(0, 0.135, 0), Color(0.3, 0.3, 0.33)).decor(),
		_box(Vector3(0.32, 0.02, 0.16), Vector3(0, 0.06, 0.24), Color(0.8, 0.8, 0.78)).rot(8, 0, 0).decor(),
		_box(Vector3(0.21, 0.035, 0.28), Vector3(0, 0.155, -0.06), Color(0.97, 0.97, 0.95)).decor(),
		_box(Vector3(0.3, 0.16, 0.02), Vector3(0, 0.2, -0.22), Color(0.8, 0.8, 0.78)).rot(-25, 0, 0).decor(),
		_box(Vector3(0.34, 0.05, 0.02), Vector3(0, -0.04, 0.205), DARK_PLASTIC).decor(),
		_box(Vector3(0.14, 0.02, 0.08), Vector3(0.12, 0.126, 0.14), DARK_PLASTIC).decor(),
	]
	for i in range(3):
		printer.append(_cyl(Vector3(0.022, 0.012, 0.022), Vector3(0.08 + i * 0.04, 0.137, 0.14), LED).glow(1.0).decor())
	_add("printer", "Office Printer", "Electronics", MaterialProfile.Kind.PLASTIC, 150.0, 12.0, printer) \
		.with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.METAL, MaterialProfile.Kind.PAPER])

	var boombox: Array = [
		_box(Vector3(0.62, 0.3, 0.18), Vector3.ZERO, Color(0.2, 0.2, 0.22)),
		_box(Vector3(0.2, 0.24, 0.02), Vector3(0, 0, 0.095), Color(0.1, 0.1, 0.11)).decor(),
		_box(Vector3(0.14, 0.09, 0.012), Vector3(0, 0.045, 0.105), Color(0.6, 0.65, 0.7, 0.55)).decor(),
		_ring(0.28, 0.022, Vector3(0, 0.16, 0), CHROME).rot(90, 0, 0).finish(0.9, 0.3).decor(),
	]
	for sx in [-1.0, 1.0]:
		boombox.append(_ring(0.18, 0.026, Vector3(sx * 0.2, 0, 0.09), Color(0.35, 0.35, 0.38)).rot(90, 0, 0).decor())
		boombox.append(_cyl(Vector3(0.14, 0.02, 0.14), Vector3(sx * 0.2, 0, 0.086), Color(0.12, 0.12, 0.13)).rot(90, 0, 0).decor())
	for i in range(5):
		boombox.append(_box(Vector3(0.024, 0.014, 0.012), Vector3(-0.06 + i * 0.03, -0.075, 0.105), Color(0.75, 0.75, 0.72)).decor())
	_add("boombox", "Boombox", "Electronics", MaterialProfile.Kind.PLASTIC, 120.0, 6.0, boombox) \
		.with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.METAL])

	_add("wall_clock", "Wall Clock", "Electronics", MaterialProfile.Kind.PLASTIC, 35.0, 1.5, [
		_cyl(Vector3(0.32, 0.05, 0.32), Vector3.ZERO, Color(0.97, 0.97, 0.95)).rot(90, 0, 0),
		_ring(0.37, 0.05, Vector3.ZERO, Color(0.25, 0.18, 0.12)).rot(90, 0, 0).decor(),
		_cyl(Vector3(0.325, 0.006, 0.325), Vector3(0, 0, 0.022), CLEAR_GLASS).rot(90, 0, 0).finish(0.0, 0.05).decor(),
		_box(Vector3(0.022, 0.1, 0.006), Vector3(-0.021, 0.045, 0.019), DARK_PLASTIC).rot(0, 0, 25).decor(),
		_box(Vector3(0.015, 0.14, 0.005), Vector3(0.063, -0.03, 0.021), DARK_PLASTIC).rot(0, 0, -115).decor(),
		_cyl(Vector3(0.03, 0.012, 0.03), Vector3(0, 0, 0.024), Color(0.6, 0.1, 0.1)).rot(90, 0, 0).decor(),
		_box(Vector3(0.012, 0.032, 0.004), Vector3(0, 0.13, 0.019), DARK_PLASTIC).decor(),
		_box(Vector3(0.012, 0.032, 0.004), Vector3(0, -0.13, 0.019), DARK_PLASTIC).decor(),
		_box(Vector3(0.032, 0.012, 0.004), Vector3(0.13, 0, 0.019), DARK_PLASTIC).decor(),
		_box(Vector3(0.032, 0.012, 0.004), Vector3(-0.13, 0, 0.019), DARK_PLASTIC).decor(),
	]).with_physics(0.25, 0.6).with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.GLASS])

func _add_appliances() -> void:
	var microwave: Array = [
		_box(Vector3(0.5, 0.3, 0.4), Vector3.ZERO, STEEL).finish(0.7, 0.4),
		_box(Vector3(0.33, 0.26, 0.025), Vector3(-0.07, 0, 0.21), STEEL_DARK).finish(0.7, 0.4).decor(),
		_box(Vector3(0.25, 0.18, 0.012), Vector3(-0.07, 0.01, 0.226), Color(0.08, 0.09, 0.1, 0.75)).finish(0.1, 0.15).decor(),
		_box(Vector3(0.03, 0.24, 0.035), Vector3(0.11, 0, 0.235), CHROME).finish(0.9, 0.25).decor(),
		_box(Vector3(0.12, 0.26, 0.02), Vector3(0.185, 0, 0.212), DARK_PLASTIC).decor(),
		_box(Vector3(0.09, 0.04, 0.01), Vector3(0.185, 0.09, 0.224), LED).glow(1.1).decor(),
	]
	for row in range(3):
		for col in range(2):
			microwave.append(_box(Vector3(0.03, 0.022, 0.008),
				Vector3(0.155 + col * 0.06, 0.01 - row * 0.045, 0.224), GREY_PLASTIC).decor())
	_add("microwave", "Microwave", "Appliances", MaterialProfile.Kind.METAL, 240.0, 18.0, microwave) \
		.with_physics(0.08, 0.8) \
		.with_debris([MaterialProfile.Kind.METAL, MaterialProfile.Kind.GLASS, MaterialProfile.Kind.PLASTIC])

	var toaster: Array = [
		_box(Vector3(0.28, 0.17, 0.16), Vector3.ZERO, CHROME).finish(0.9, 0.2),
		_box(Vector3(0.26, 0.02, 0.14), Vector3(0, 0.09, 0), Color(0.55, 0.57, 0.6)).finish(0.85, 0.3).decor(),
		_box(Vector3(0.016, 0.09, 0.01), Vector3(0.145, 0.02, 0), DARK_PLASTIC).decor(),
		_box(Vector3(0.035, 0.022, 0.03), Vector3(0.155, 0.045, 0), DARK_PLASTIC).decor(),
		_cyl(Vector3(0.05, 0.015, 0.05), Vector3(0.146, -0.045, 0), DARK_PLASTIC).rot(0, 0, 90).decor(),
	]
	for sx in [-1.0, 1.0]:
		toaster.append(_box(Vector3(0.09, 0.014, 0.09), Vector3(sx * 0.06, 0.101, 0), Color(0.05, 0.05, 0.06)).decor())
		toaster.append(_box(Vector3(0.085, 0.09, 0.012), Vector3(sx * 0.06, 0.135, 0), Color(0.80, 0.60, 0.32)).decor())
		for sz in [-1.0, 1.0]:
			toaster.append(_cyl(Vector3(0.03, 0.02, 0.03), Vector3(sx * 0.1, -0.095, sz * 0.05), DARK_PLASTIC).decor())
	_add("toaster", "Toaster", "Appliances", MaterialProfile.Kind.METAL, 90.0, 3.5, toaster).with_physics(0.15, 0.7)

	_add("toilet", "Porcelain Toilet", "Appliances", MaterialProfile.Kind.CERAMIC, 300.0, 40.0, [
		_cyl(Vector3(0.26, 0.3, 0.26), Vector3(0, -0.25, 0), PORCELAIN).tapered(1.25),
		_box(Vector3(0.3, 0.03, 0.3), Vector3(0, -0.39, 0), PORCELAIN).decor(),
		_cyl(Vector3(0.38, 0.22, 0.34), Vector3(0, 0.01, 0.02), PORCELAIN).tapered(0.95),
		_ring(0.42, 0.055, Vector3(0, 0.14, 0.02), Color(0.92, 0.92, 0.9)).decor(),
		_cyl(Vector3(0.42, 0.03, 0.38), Vector3(0, 0.36, -0.2), PORCELAIN).rot(-75, 0, 0).decor(),
		_box(Vector3(0.42, 0.36, 0.18), Vector3(0, 0.28, -0.28), PORCELAIN),
		_box(Vector3(0.44, 0.035, 0.2), Vector3(0, 0.475, -0.28), Color(0.92, 0.92, 0.9)).decor(),
		_cyl(Vector3(0.022, 0.07, 0.022), Vector3(0.19, 0.38, -0.22), CHROME).rot(0, 0, 90).finish(0.9, 0.2).decor(),
	]).with_physics(0.05, 0.9)

	_add("sink", "Bathroom Sink", "Appliances", MaterialProfile.Kind.CERAMIC, 220.0, 25.0, [
		_cyl(Vector3(0.34, 0.16, 0.34), Vector3(0, 0.28, 0), PORCELAIN).tapered(1.3),
		_ring(0.46, 0.04, Vector3(0, 0.35, 0), Color(0.92, 0.92, 0.9)).decor(),
		_cyl(Vector3(0.38, 0.1, 0.38), Vector3(0, 0.33, 0), Color(0.88, 0.88, 0.86)).decor(),
		_cyl(Vector3(0.26, 0.46, 0.26), Vector3(0, 0.0, 0), PORCELAIN).tapered(0.75),
		_cyl(Vector3(0.3, 0.05, 0.28), Vector3(0, -0.25, 0), PORCELAIN),
		_cyl(Vector3(0.045, 0.16, 0.045), Vector3(0, 0.44, -0.16), CHROME).finish(0.9, 0.2).decor(),
		_cyl(Vector3(0.035, 0.17, 0.035), Vector3(0, 0.52, -0.11), CHROME).rot(55, 0, 0).finish(0.9, 0.2).decor(),
		_cyl(Vector3(0.055, 0.04, 0.055), Vector3(0.11, 0.4, -0.16), CHROME).finish(0.9, 0.2).decor(),
		_cyl(Vector3(0.055, 0.04, 0.055), Vector3(-0.11, 0.4, -0.16), CHROME).finish(0.9, 0.2).decor(),
	]).with_physics(0.05, 0.9).with_debris([MaterialProfile.Kind.CERAMIC, MaterialProfile.Kind.METAL])

func _add_glassware() -> void:
	_add("wine_glass", "Wine Glass", "Glass & Ceramics", MaterialProfile.Kind.GLASS, 15.0, 0.4, [
		_cyl(Vector3(0.09, 0.13, 0.09), Vector3(0, 0.075, 0), CLEAR_GLASS).tapered(1.35).finish(0.0, 0.05),
		_sph(Vector3(0.09, 0.05, 0.09), Vector3(0, 0.015, 0), CLEAR_GLASS).finish(0.0, 0.05).decor(),
		_cyl(Vector3(0.085, 0.04, 0.085), Vector3(0, 0.05, 0), Color(0.42, 0.06, 0.14, 0.8)).decor(),
		_cyl(Vector3(0.016, 0.12, 0.016), Vector3(0, -0.05, 0), CLEAR_GLASS).finish(0.0, 0.05),
		_cyl(Vector3(0.1, 0.014, 0.1), Vector3(0, -0.115, 0), CLEAR_GLASS).tapered(0.8).finish(0.0, 0.05),
	]).with_physics(0.02, 0.3)

	_add("beer_bottle", "Glass Bottle", "Glass & Ceramics", MaterialProfile.Kind.GLASS, 18.0, 0.9, [
		_cyl(Vector3(0.07, 0.19, 0.07), Vector3(0, -0.045, 0), GREEN_GLASS).finish(0.0, 0.06),
		_cyl(Vector3(0.07, 0.06, 0.07), Vector3(0, 0.08, 0), GREEN_GLASS).tapered(0.42).finish(0.0, 0.06),
		_cyl(Vector3(0.03, 0.08, 0.03), Vector3(0, 0.15, 0), GREEN_GLASS).finish(0.0, 0.06),
		_ring(0.038, 0.009, Vector3(0, 0.188, 0), GREEN_GLASS).decor(),
		_cyl(Vector3(0.033, 0.014, 0.033), Vector3(0, 0.196, 0), GOLD).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.0725, 0.08, 0.0725), Vector3(0, -0.04, 0), Color(0.93, 0.88, 0.72)).decor(),
	]).with_physics(0.05, 0.4)

	_add("beer_mug", "Beer Mug", "Glass & Ceramics", MaterialProfile.Kind.GLASS, 22.0, 1.1, [
		_cyl(Vector3(0.095, 0.15, 0.095), Vector3.ZERO, CLEAR_GLASS).finish(0.0, 0.05),
		_cyl(Vector3(0.085, 0.115, 0.085), Vector3(0, -0.012, 0), Color(0.78, 0.48, 0.08, 0.85)).decor(),
		_cyl(Vector3(0.085, 0.025, 0.085), Vector3(0, 0.058, 0), Color(0.98, 0.96, 0.9)).decor(),
		_cyl(Vector3(0.1, 0.016, 0.1), Vector3(0, -0.068, 0), CLEAR_GLASS).finish(0.0, 0.05).decor(),
		_ring(0.12, 0.02, Vector3(0.1, -0.01, 0), CLEAR_GLASS).rot(90, 0, 0).finish(0.0, 0.05).decor(),
	]).with_physics(0.05, 0.4)

	_add("vase", "Ceramic Vase", "Glass & Ceramics", MaterialProfile.Kind.CERAMIC, 40.0, 3.0, [
		_cyl(Vector3(0.14, 0.04, 0.14), Vector3(0, -0.25, 0), Color(0.86, 0.86, 0.9)),
		_sph(Vector3(0.3, 0.34, 0.3), Vector3(0, -0.08, 0), Color(0.88, 0.88, 0.92)),
		_cyl(Vector3(0.24, 0.1, 0.24), Vector3(0, 0.11, 0), Color(0.88, 0.88, 0.92)).tapered(0.62),
		_cyl(Vector3(0.15, 0.16, 0.15), Vector3(0, 0.24, 0), Color(0.88, 0.88, 0.92)).tapered(1.25),
		_ring(0.2, 0.025, Vector3(0, 0.32, 0), Color(0.35, 0.45, 0.7)).decor(),
		_ring(0.32, 0.03, Vector3(0, -0.08, 0), Color(0.35, 0.45, 0.7)).decor(),
		_ring(0.295, 0.02, Vector3(0, 0.02, 0), Color(0.35, 0.45, 0.7)).decor(),
	]).with_physics(0.05, 0.4)

	_add("teapot", "Ceramic Teapot", "Glass & Ceramics", MaterialProfile.Kind.CERAMIC, 28.0, 2.0, [
		_sph(Vector3(0.24, 0.2, 0.24), Vector3.ZERO, Color(0.94, 0.9, 0.85)),
		_cyl(Vector3(0.13, 0.02, 0.13), Vector3(0, -0.1, 0), Color(0.88, 0.84, 0.79)).decor(),
		_cyl(Vector3(0.11, 0.022, 0.11), Vector3(0, 0.105, 0), Color(0.94, 0.9, 0.85)).decor(),
		_sph(Vector3(0.045, 0.045, 0.045), Vector3(0, 0.13, 0), Color(0.55, 0.25, 0.22)).decor(),
		_cyl(Vector3(0.06, 0.17, 0.06), Vector3(0.14, 0.03, 0), Color(0.94, 0.9, 0.85)).tapered(0.55).rot(0, 0, -52),
		_ring(0.15, 0.024, Vector3(-0.14, 0.02, 0), Color(0.94, 0.9, 0.85)).rot(90, 0, 0),
		_ring(0.245, 0.018, Vector3(0, 0.02, 0), Color(0.55, 0.25, 0.22)).decor(),
	]).with_physics(0.05, 0.4)

	var plates: Array = [_cyl(Vector3(0.3, 0.18, 0.3), Vector3(0, -0.01, 0), PORCELAIN).hull()]
	for i in range(6):
		var y: float = -0.075 + i * 0.026
		plates.append(_cyl(Vector3(0.26, 0.022, 0.26), Vector3(0, y, 0), PORCELAIN if i % 2 == 0 else Color(0.9, 0.89, 0.84))
			.tapered(1.12).rot(0, i * 11.0, 0).decor())
	_add("plate_stack", "Stack of Plates", "Glass & Ceramics", MaterialProfile.Kind.CERAMIC, 30.0, 2.5, plates) \
		.with_physics(0.05, 0.5)

func _add_food() -> void:
	var melon: Array = [
		_sph(Vector3(0.42, 0.36, 0.42), Vector3.ZERO, Color(0.12, 0.35, 0.14)),
		_cyl(Vector3(0.035, 0.06, 0.035), Vector3(0, 0.19, 0), Color(0.35, 0.3, 0.14)).rot(0, 0, 15).decor(),
	]
	for i in range(5):
		melon.append(_sph(Vector3(0.44, 0.38, 0.13), Vector3.ZERO, Color(0.30, 0.58, 0.24)).rot(0, i * 36.0, 0).decor())
	_add("watermelon", "Watermelon", "Food", MaterialProfile.Kind.ORGANIC, 50.0, 4.0, melon).with_physics(0.25, 0.5)

	var pumpkin: Array = [
		_sph(Vector3(0.44, 0.36, 0.44), Vector3.ZERO, Color(0.88, 0.45, 0.09)).hull(),
		_sph(Vector3(0.26, 0.36, 0.26), Vector3.ZERO, Color(0.88, 0.45, 0.09)).decor(),
		_cyl(Vector3(0.055, 0.1, 0.055), Vector3(0, 0.2, 0), Color(0.35, 0.42, 0.16)).tapered(0.7).rot(0, 0, 12).decor(),
	]
	for i in range(6):
		var a: float = TAU * i / 6.0
		pumpkin.append(_sph(Vector3(0.24, 0.35, 0.24), Vector3(cos(a) * 0.12, 0, sin(a) * 0.12),
			Color(0.92, 0.48, 0.1) if i % 2 == 0 else Color(0.84, 0.42, 0.08)).decor())
	_add("pumpkin", "Pumpkin", "Food", MaterialProfile.Kind.ORGANIC, 70.0, 5.0, pumpkin).with_physics(0.2, 0.5)

	var cake: Array = [
		_cyl(Vector3(0.34, 0.1, 0.34), Vector3(0, -0.05, 0), Color(0.95, 0.87, 0.72)),
		_ring(0.36, 0.04, Vector3(0, 0.0, 0), Color(0.95, 0.6, 0.72)).decor(),
		_cyl(Vector3(0.24, 0.09, 0.24), Vector3(0, 0.055, 0), Color(0.95, 0.87, 0.72)),
		_ring(0.26, 0.032, Vector3(0, 0.1, 0), Color(0.95, 0.6, 0.72)).decor(),
		_cyl(Vector3(0.235, 0.014, 0.235), Vector3(0, 0.105, 0), Color(0.99, 0.97, 0.94)).decor(),
	]
	for i in range(5):
		var a: float = TAU * i / 5.0
		var at := Vector3(cos(a) * 0.075, 0.152, sin(a) * 0.075)
		cake.append(_cyl(Vector3(0.016, 0.08, 0.016), at, Color(0.9, 0.35, 0.45) if i % 2 == 0 else Color(0.4, 0.6, 0.9)).decor())
		cake.append(_sph(Vector3(0.024, 0.038, 0.024), at + Vector3(0, 0.055, 0), Color(1.0, 0.75, 0.25)).glow(2.0).decor())
	_add("birthday_cake", "Birthday Cake", "Food", MaterialProfile.Kind.ORGANIC, 25.0, 2.0, cake) \
		.with_physics(0.02, 0.9).with_debris([MaterialProfile.Kind.ORGANIC, MaterialProfile.Kind.PAPER])

func _add_novelties() -> void:
	var pinata: Array = [
		_sph(Vector3(0.42, 0.28, 0.24), Vector3.ZERO, Color(0.92, 0.25, 0.45)),
		_cyl(Vector3(0.09, 0.18, 0.09), Vector3(0.21, 0.15, 0), Color(0.95, 0.7, 0.2)).rot(0, 0, -32).decor(),
		_sph(Vector3(0.17, 0.15, 0.14), Vector3(0.29, 0.26, 0), Color(0.92, 0.25, 0.45)).decor(),
		_cyl(Vector3(0.08, 0.1, 0.08), Vector3(0.37, 0.24, 0), Color(0.3, 0.7, 0.85)).tapered(0.7).rot(0, 0, -72).decor(),
		_cyl(Vector3(0.03, 0.16, 0.03), Vector3(-0.24, 0.06, 0), Color(0.95, 0.7, 0.2)).rot(0, 0, 150).decor(),
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			pinata.append(_cyl(Vector3(0.055, 0.24, 0.055), Vector3(sx * 0.13, -0.22, sz * 0.07), Color(0.3, 0.7, 0.85)).decor())
		pinata.append(_prism(Vector3(0.05, 0.1, 0.02), Vector3(0.26, 0.35, sx * 0.05), Color(0.95, 0.7, 0.2)).rot(0, 0, -15).decor())
	for i in range(3):
		pinata.append(_ring(0.32, 0.055, Vector3(-0.14 + i * 0.14, 0, 0),
			[Color(0.95, 0.7, 0.2), Color(0.3, 0.7, 0.85), Color(0.45, 0.85, 0.35)][i]).rot(0, 0, 90).decor())
	_add("pinata", "Piñata", "Novelty", MaterialProfile.Kind.PAPER, 45.0, 2.0, pinata) \
		.with_physics(0.2, 0.6).with_debris([MaterialProfile.Kind.PAPER, MaterialProfile.Kind.FABRIC])

	_add("trophy", "Participation Trophy", "Novelty", MaterialProfile.Kind.METAL, 90.0, 3.0, [
		_box(Vector3(0.24, 0.07, 0.24), Vector3(0, -0.28, 0), Color(0.2, 0.18, 0.2)),
		_box(Vector3(0.17, 0.05, 0.17), Vector3(0, -0.22, 0), Color(0.25, 0.22, 0.24)).decor(),
		_box(Vector3(0.14, 0.045, 0.008), Vector3(0, -0.28, 0.122), GOLD).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.045, 0.14, 0.045), Vector3(0, -0.12, 0), GOLD).finish(0.9, 0.3),
		_sph(Vector3(0.08, 0.06, 0.08), Vector3(0, -0.04, 0), GOLD).finish(0.9, 0.3).decor(),
		_cyl(Vector3(0.12, 0.2, 0.12), Vector3(0, 0.08, 0), GOLD).tapered(1.75).finish(0.9, 0.3),
		_ring(0.23, 0.022, Vector3(0, 0.18, 0), GOLD).finish(0.9, 0.3).decor(),
		_ring(0.12, 0.02, Vector3(0.13, 0.11, 0), GOLD).rot(90, 0, 0).finish(0.9, 0.3).decor(),
		_ring(0.12, 0.02, Vector3(-0.13, 0.11, 0), GOLD).rot(90, 0, 0).finish(0.9, 0.3).decor(),
		_prism(Vector3(0.1, 0.1, 0.022), Vector3(0, 0.26, 0), GOLD).finish(0.9, 0.3).decor(),
	]).with_physics(0.15, 0.7)

	var guitar: Array = [
		_cyl(Vector3(0.36, 0.1, 0.36), Vector3(0, -0.14, 0), Color(0.72, 0.5, 0.24)).rot(90, 0, 0),
		_cyl(Vector3(0.29, 0.1, 0.29), Vector3(0, 0.14, 0), Color(0.72, 0.5, 0.24)).rot(90, 0, 0),
		_box(Vector3(0.2, 0.2, 0.1), Vector3.ZERO, Color(0.72, 0.5, 0.24)).decor(),
		_ring(0.11, 0.014, Vector3(0, 0.05, 0.051), WALNUT).rot(90, 0, 0).decor(),
		_cyl(Vector3(0.078, 0.006, 0.078), Vector3(0, 0.05, 0.05), Color(0.05, 0.04, 0.03)).rot(90, 0, 0).decor(),
		_box(Vector3(0.14, 0.035, 0.022), Vector3(0, -0.14, 0.058), WALNUT).decor(),
		_box(Vector3(0.06, 0.46, 0.028), Vector3(0, 0.5, 0.036), OAK_DARK),
		_box(Vector3(0.058, 0.44, 0.008), Vector3(0, 0.5, 0.054), WALNUT).decor(),
		_box(Vector3(0.075, 0.14, 0.024), Vector3(0, 0.79, 0.03), WALNUT).rot(-12, 0, 0),
	]
	for i in range(6):
		var x: float = -0.021 + i * 0.0084
		guitar.append(_box(Vector3(0.0025, 0.9, 0.0025), Vector3(x, 0.29, 0.063), Color(0.85, 0.82, 0.6)).decor())
	for i in range(3):
		for sx in [-1.0, 1.0]:
			guitar.append(_cyl(Vector3(0.014, 0.032, 0.014), Vector3(sx * 0.048, 0.75 + i * 0.04, 0.03), CHROME)
				.rot(0, 0, 90).finish(0.9, 0.25).decor())
	_add("guitar", "Acoustic Guitar", "Novelty", MaterialProfile.Kind.WOOD, 100.0, 4.0, guitar) \
		.with_physics(0.15, 0.7).with_debris([MaterialProfile.Kind.WOOD, MaterialProfile.Kind.METAL])

	_add("garden_gnome", "Garden Gnome", "Novelty", MaterialProfile.Kind.CERAMIC, 60.0, 5.0, [
		_cone(Vector3(0.28, 0.34, 0.28), Vector3(0, -0.15, 0), Color(0.22, 0.35, 0.65)),
		_sph(Vector3(0.1, 0.07, 0.14), Vector3(0.06, -0.31, 0.03), Color(0.3, 0.22, 0.14)).decor(),
		_sph(Vector3(0.1, 0.07, 0.14), Vector3(-0.06, -0.31, 0.03), Color(0.3, 0.22, 0.14)).decor(),
		_cyl(Vector3(0.06, 0.16, 0.06), Vector3(0.13, -0.1, 0.02), Color(0.22, 0.35, 0.65)).rot(0, 0, 35).decor(),
		_cyl(Vector3(0.06, 0.16, 0.06), Vector3(-0.13, -0.1, 0.02), Color(0.22, 0.35, 0.65)).rot(0, 0, -35).decor(),
		_sph(Vector3(0.16, 0.16, 0.16), Vector3(0, 0.09, 0), Color(0.95, 0.78, 0.62)),
		_sph(Vector3(0.05, 0.05, 0.06), Vector3(0, 0.08, 0.08), Color(0.92, 0.68, 0.55)).decor(),
		_cone(Vector3(0.18, 0.2, 0.14), Vector3(0, 0.02, 0.03), Color(0.97, 0.97, 0.95)).rot(180, 0, 0).decor(),
		_cone(Vector3(0.2, 0.26, 0.2), Vector3(0, 0.28, 0), Color(0.8, 0.16, 0.14)),
		_ring(0.22, 0.032, Vector3(0, 0.16, 0), Color(0.8, 0.16, 0.14)).decor(),
	]).with_physics(0.05, 0.7)

	_add("bowling_pin", "Bowling Pin", "Novelty", MaterialProfile.Kind.PLASTIC, 55.0, 1.6, [
		_cyl(Vector3(0.1, 0.05, 0.1), Vector3(0, -0.195, 0), Color(0.97, 0.97, 0.95)).tapered(1.2),
		_sph(Vector3(0.13, 0.2, 0.13), Vector3(0, -0.1, 0), Color(0.97, 0.97, 0.95)),
		_cyl(Vector3(0.09, 0.12, 0.09), Vector3(0, 0.03, 0), Color(0.97, 0.97, 0.95)).tapered(0.62),
		_cyl(Vector3(0.056, 0.06, 0.056), Vector3(0, 0.12, 0), Color(0.97, 0.97, 0.95)).tapered(1.3),
		_sph(Vector3(0.085, 0.09, 0.085), Vector3(0, 0.185, 0), Color(0.97, 0.97, 0.95)),
		_cyl(Vector3(0.07, 0.016, 0.07), Vector3(0, 0.05, 0), Color(0.82, 0.14, 0.12)).tapered(0.93).decor(),
		_cyl(Vector3(0.063, 0.014, 0.063), Vector3(0, 0.075, 0), Color(0.82, 0.14, 0.12)).tapered(0.94).decor(),
	]).with_physics(0.4, 0.5).with_debris([MaterialProfile.Kind.PLASTIC, MaterialProfile.Kind.WOOD])

	var plant: Array = [
		_cyl(Vector3(0.22, 0.26, 0.22), Vector3(0, -0.14, 0), Color(0.72, 0.38, 0.24)).tapered(1.35),
		_ring(0.32, 0.035, Vector3(0, -0.012, 0), Color(0.66, 0.34, 0.21)).decor(),
		_cyl(Vector3(0.28, 0.03, 0.28), Vector3(0, -0.02, 0), Color(0.22, 0.16, 0.12)).decor(),
		_sph(Vector3(0.08, 0.07, 0.08), Vector3(0.04, 0.31, -0.02), Color(0.92, 0.5, 0.65)).decor(),
	]
	for i in range(3):
		var a: float = TAU * i / 3.0
		plant.append(_cyl(Vector3(0.022, 0.32, 0.022), Vector3(cos(a) * 0.04, 0.14, sin(a) * 0.04), Color(0.28, 0.5, 0.2))
			.rot(sin(a) * 12.0, 0, -cos(a) * 12.0).decor())
	for i in range(5):
		var a: float = TAU * i / 5.0 + 0.4
		plant.append(_sph(Vector3(0.17, 0.045, 0.1), Vector3(cos(a) * 0.14, 0.16 + (i % 3) * 0.07, sin(a) * 0.14),
			Color(0.24, 0.55, 0.22) if i % 2 == 0 else Color(0.32, 0.62, 0.26))
			.rot(0, -rad_to_deg(a), 18).decor())
	_add("potted_plant", "Potted Plant", "Novelty", MaterialProfile.Kind.CERAMIC, 55.0, 4.0, plant) \
		.with_physics(0.1, 0.7).with_debris([MaterialProfile.Kind.CERAMIC, MaterialProfile.Kind.ORGANIC])
