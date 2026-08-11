class_name PartBuilder
extends RefCounted

## Turns a PartDef into the three things Godot actually needs: a Mesh, a
## Shape3D and a StandardMaterial3D.
##
## Meshes and collision shapes are cached and shared between every prop that
## asks for the same geometry -- a 38-item catalogue where a bookshelf alone
## is 20 parts churns out a lot of duplicate resources otherwise. Materials
## are deliberately *not* cached: each object chars its own surfaces when it
## burns, so they have to be per-instance.

# Primitive meshes default to 64 radial segments, which is a lot of triangles
# for a doorknob-sized part. These are still round enough at prop scale.
const SPHERE_SEGMENTS := 20
const SPHERE_RINGS := 10
const CYL_SEGMENTS := 20
const TORUS_RINGS := 16
const TORUS_SEGMENTS := 10
const CAPSULE_SEGMENTS := 16
const CAPSULE_RINGS := 4

static var _mesh_cache: Dictionary = {}
static var _shape_cache: Dictionary = {}

## Round primitives are built with a single radius, so an x != z part gets the
## difference from a scale on the MeshInstance (and baked into its hull).
static func mesh_scale(part: PartDef) -> Vector3:
	match part.shape:
		PartDef.Shape.SPHERE, PartDef.Shape.CYLINDER, PartDef.Shape.CONE, PartDef.Shape.CAPSULE:
			if part.size.x > 0.0 and not is_equal_approx(part.size.x, part.size.z):
				return Vector3(1.0, 1.0, part.size.z / part.size.x)
	return Vector3.ONE

static func mesh_for(part: PartDef) -> Mesh:
	var key := _key(part)
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh := _build_mesh(part)
	_mesh_cache[key] = mesh
	return mesh

static func shape_for(part: PartDef) -> Shape3D:
	var key := _key(part)
	if _shape_cache.has(key):
		return _shape_cache[key]
	var shape := _build_shape(part)
	_shape_cache[key] = shape
	return shape

static func material_for(part: PartDef, texture: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.metallic = part.metallic
	mat.roughness = part.roughness
	if texture:
		mat.albedo_texture = texture
		mat.albedo_color = Color(1, 1, 1, part.color.a)
	else:
		mat.albedo_color = part.color
	if part.color.a < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if part.emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = part.color
		mat.emission_energy_multiplier = part.emission_energy
	return mat

static func transform_for(part: PartDef) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(part.rotation_deg.x),
		deg_to_rad(part.rotation_deg.y),
		deg_to_rad(part.rotation_deg.z)))
	# scaled_local, not scaled: the squash is along the part's own axes, applied
	# before its rotation.
	return Transform3D(basis.scaled_local(mesh_scale(part)), part.offset)

## Same placement without the scale: CollisionShape3D doesn't handle a
## non-uniform scale well, so hulls get it baked into their points instead.
static func collision_transform_for(part: PartDef) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(part.rotation_deg.x),
		deg_to_rad(part.rotation_deg.y),
		deg_to_rad(part.rotation_deg.z)))
	return Transform3D(basis, part.offset)

# --- internals --------------------------------------------------------------

static func _key(part: PartDef) -> String:
	return "%d|%.4f,%.4f,%.4f|%.4f" % [part.shape, part.size.x, part.size.y, part.size.z, part.taper]

static func _build_mesh(part: PartDef) -> Mesh:
	var radius := part.size.x * 0.5
	match part.shape:
		PartDef.Shape.SPHERE:
			var sph := SphereMesh.new()
			sph.radius = radius
			sph.height = part.size.y
			sph.radial_segments = SPHERE_SEGMENTS
			sph.rings = SPHERE_RINGS
			return sph
		PartDef.Shape.CYLINDER, PartDef.Shape.CONE:
			var cyl := CylinderMesh.new()
			cyl.bottom_radius = radius
			cyl.top_radius = 0.0 if part.shape == PartDef.Shape.CONE else radius * part.taper
			cyl.height = part.size.y
			cyl.radial_segments = CYL_SEGMENTS
			cyl.rings = 1
			return cyl
		PartDef.Shape.CAPSULE:
			var cap := CapsuleMesh.new()
			cap.radius = radius
			cap.height = maxf(part.size.y, part.size.x + 0.001)
			cap.radial_segments = CAPSULE_SEGMENTS
			cap.rings = CAPSULE_RINGS
			return cap
		PartDef.Shape.PRISM:
			var pri := PrismMesh.new()
			pri.size = part.size
			return pri
		PartDef.Shape.TORUS:
			var tor := TorusMesh.new()
			tor.outer_radius = radius
			tor.inner_radius = maxf(radius - part.size.y, 0.001)
			tor.rings = TORUS_RINGS
			tor.ring_segments = TORUS_SEGMENTS
			return tor
		_:
			var box := BoxMesh.new()
			box.size = part.size
			return box

static func _build_shape(part: PartDef) -> Shape3D:
	var radius := part.size.x * 0.5
	var uniform_xz: bool = is_equal_approx(part.size.x, part.size.z)
	match part.shape:
		PartDef.Shape.SPHERE:
			if uniform_xz and is_equal_approx(part.size.x, part.size.y):
				var sph := SphereShape3D.new()
				sph.radius = radius
				return sph
		PartDef.Shape.CYLINDER:
			if uniform_xz and is_equal_approx(part.taper, 1.0):
				var cyl := CylinderShape3D.new()
				cyl.radius = radius
				cyl.height = part.size.y
				return cyl
		PartDef.Shape.CAPSULE:
			if uniform_xz:
				var cap := CapsuleShape3D.new()
				cap.radius = radius
				cap.height = maxf(part.size.y, part.size.x + 0.001)
				return cap
		PartDef.Shape.BOX:
			var box := BoxShape3D.new()
			box.size = part.size
			return box
	# Cones, prisms, tori, tapered cylinders and squashed spheres have no exact
	# primitive -- hull the mesh instead and bake the non-uniform scale in.
	var hull := mesh_for(part).create_convex_shape(true, true)
	var scale := mesh_scale(part)
	if not scale.is_equal_approx(Vector3.ONE):
		var points := hull.points
		for i in range(points.size()):
			points[i] *= scale
		hull.points = points
	return hull
