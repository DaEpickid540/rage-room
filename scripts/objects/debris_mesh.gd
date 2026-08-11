class_name DebrisMesh
extends RefCounted

## Generates one irregular fragment.
##
## Debris used to be identical little cubes, which reads as "the object turned
## into dice". Instead every chunk is a fresh convex solid: an irregular
## polygon swept along its own axis with a random taper and skew, so you get
## wedges, slivers and splinters rather than boxes. The shape parameters come
## from MaterialProfile, so glass produces thin pointed slivers and wood
## produces long splinters without any per-item authoring.
##
## Returns { "mesh": ArrayMesh, "points": PackedVector3Array }. The points are
## the hull's corners, fed straight to a ConvexPolygonShape3D so the collision
## matches what you see.

## Smallest dimension a fragment is allowed to have, in metres.
const MIN_EXTENT := 0.004

static func make_shard(kind: int, base_size: float, rng: RandomNumberGenerator) -> Dictionary:
	var p := MaterialProfile.of(kind)
	var sides: int = rng.randi_range(p["sides"].x, p["sides"].y)
	var radius: float = maxf(base_size * 0.5, MIN_EXTENT)
	# Floor the thickness: paper and glass profiles are thin fractions of an
	# already-small chunk, and a sub-millimetre sliver both renders as nothing
	# and collapses into degenerate triangles.
	var height: float = maxf(base_size * rng.randf_range(p["height"].x, p["height"].y), MIN_EXTENT)
	var taper: float = rng.randf_range(p["taper"].x, p["taper"].y)
	var stretch := Vector3(
		rng.randf_range(p["stretch"].x, p["stretch"].y),
		1.0,
		rng.randf_range(p["stretch"].x, p["stretch"].y))
	var skew: Vector3 = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * radius * p["skew"]

	# Walk unevenly around the circle so no two corners are evenly spaced, but
	# always end up back at the start -- that keeps the polygon convex, which
	# ConvexPolygonShape3D needs anyway.
	var steps: Array[float] = []
	var total := 0.0
	for i in range(sides):
		var step := rng.randf_range(0.55, 1.45)
		steps.append(step)
		total += step

	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	var angle := rng.randf() * TAU
	for i in range(sides):
		var r: float = radius * rng.randf_range(p["radius_min"], 1.0)
		var cx := cos(angle) * r * stretch.x
		var cz := sin(angle) * r * stretch.z
		bottom.append(Vector3(cx, -height * 0.5, cz))
		top.append(Vector3(cx * taper + skew.x, height * 0.5, cz * taper + skew.z))
		angle += (steps[i] / total) * TAU

	var center := Vector3.ZERO
	for v in bottom:
		center += v
	for v in top:
		center += v
	center /= float(sides * 2)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, sides - 1):
		_add_tri(st, bottom[0], bottom[i], bottom[i + 1], center)
		_add_tri(st, top[0], top[i], top[i + 1], center)
	for i in range(sides):
		var j := (i + 1) % sides
		_add_tri(st, bottom[i], bottom[j], top[j], center)
		_add_tri(st, bottom[i], top[j], top[i], center)

	var points := PackedVector3Array()
	points.append_array(bottom)
	points.append_array(top)
	return {"mesh": st.commit(), "points": points}

## Normals are computed to point away from the shard's centre rather than
## derived from winding order -- the solid is convex, so that is always the
## outward face, and it can't come out inside-out.
static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	# Only reject genuinely collapsed triangles. A thin shard's side faces have
	# legitimately tiny cross products, and a generous epsilon here strips them
	# out until nothing is left to commit.
	if normal.length_squared() < 1e-20:
		return
	normal = normal.normalized()
	if normal.dot((a + b + c) / 3.0 - center) < 0.0:
		normal = -normal
	for v in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(v)
