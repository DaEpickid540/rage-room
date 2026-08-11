class_name PartDef
extends Resource

## One primitive piece of a destructible prop.
##
## An ItemDef is just a list of these: a chair is a seat box plus four leg
## cylinders plus a backrest, a lamp is a base disc plus an arm plus a cone
## shade. That's what keeps the props from reading as bare grey blocks while
## still needing zero imported art (see CREDITS.md).
##
## Built with a chained API so the catalogue in item_database.gd stays
## readable:
##     PartDef.box(Vector3(0.4, 0.05, 0.4), Vector3.ZERO, OAK)
##     PartDef.cyl(...).rot(0, 0, 90).finish(0.8, 0.3).decor()

enum Shape { BOX, SPHERE, CYLINDER, CONE, CAPSULE, PRISM, TORUS }

## Full extents, never radii: x/z are diameters for the round shapes. For
## TORUS, x is the ring's outer diameter and y is the tube diameter.
var shape: int = Shape.BOX
var size: Vector3 = Vector3.ONE
var offset: Vector3 = Vector3.ZERO
var rotation_deg: Vector3 = Vector3.ZERO
## Cylinders only: top radius as a fraction of the bottom radius.
var taper: float = 1.0
var color: Color = Color(0.8, 0.8, 0.8)
var metallic: float = 0.0
var roughness: float = 0.7
var emission_energy: float = 0.0
## Trim, knobs and strings skip collision -- dozens of tiny shapes per prop
## costs real physics time and buys nothing.
var collides: bool = true
## Invisible parts are collision-only: one cheap hull standing in for a whole
## cluster of decorative geometry.
var visible: bool = true

# --- constructors -----------------------------------------------------------

static func make(p_shape: int, p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	var part := PartDef.new()
	part.shape = p_shape
	part.size = p_size
	part.offset = p_offset
	part.color = p_color
	return part

static func box(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.BOX, p_size, p_offset, p_color)

static func sphere(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.SPHERE, p_size, p_offset, p_color)

static func cyl(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.CYLINDER, p_size, p_offset, p_color)

static func cone(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.CONE, p_size, p_offset, p_color)

static func capsule(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.CAPSULE, p_size, p_offset, p_color)

static func prism(p_size: Vector3, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.PRISM, p_size, p_offset, p_color)

## outer_d = ring diameter, tube_d = thickness of the ring itself.
static func ring(outer_d: float, tube_d: float, p_offset: Vector3, p_color: Color) -> PartDef:
	return make(Shape.TORUS, Vector3(outer_d, tube_d, outer_d), p_offset, p_color)

# --- chained modifiers ------------------------------------------------------

func rot(x: float, y: float, z: float) -> PartDef:
	rotation_deg = Vector3(x, y, z)
	return self

func finish(p_metallic: float, p_roughness: float) -> PartDef:
	metallic = p_metallic
	roughness = p_roughness
	return self

func glow(energy: float) -> PartDef:
	emission_energy = energy
	return self

func tapered(t: float) -> PartDef:
	taper = t
	return self

## Visual only -- no collision shape.
func decor() -> PartDef:
	collides = false
	return self

## Collision only -- an invisible stand-in hull for decorative geometry.
func hull() -> PartDef:
	visible = false
	return self

# --- queries ----------------------------------------------------------------

## Bounding-box extents of this shape before rotation.
func extents() -> Vector3:
	if shape == Shape.TORUS:
		return Vector3(size.x, size.y, size.x)
	return size

## Local-space bounds, rotation and offset included.
func aabb() -> AABB:
	var half := extents() * 0.5
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(rotation_deg.x), deg_to_rad(rotation_deg.y), deg_to_rad(rotation_deg.z)))
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var corner: Vector3 = basis * Vector3(half.x * sx, half.y * sy, half.z * sz)
				mn = mn.min(corner)
				mx = mx.max(corner)
	return AABB(mn + offset, mx - mn)

## Rough volume, used to weight which parts a chunk of debris is coloured from.
func volume() -> float:
	var e := extents()
	match shape:
		Shape.SPHERE:
			return (PI / 6.0) * e.x * e.y * e.z
		Shape.CYLINDER:
			# Frustum: (1 + t + t^2) / 3 of the full cylinder.
			return (PI / 4.0) * e.x * e.z * e.y * ((1.0 + taper + taper * taper) / 3.0)
		Shape.CONE:
			return (PI / 12.0) * e.x * e.z * e.y
		Shape.CAPSULE:
			return (PI / 4.0) * e.x * e.z * maxf(e.y - e.x, 0.0) + (PI / 6.0) * e.x * e.x * e.x
		Shape.PRISM:
			return 0.5 * e.x * e.y * e.z
		Shape.TORUS:
			var tube_r := size.y * 0.5
			return 2.0 * PI * PI * maxf(size.x * 0.5 - tube_r, 0.0) * tube_r * tube_r
		_:
			return e.x * e.y * e.z
