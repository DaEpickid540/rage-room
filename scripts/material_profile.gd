class_name MaterialProfile
extends RefCounted

## What a material *does* when it breaks, in one table.
##
## Every destructible declares a Kind; this decides how its debris looks and
## behaves -- glass throws lots of thin translucent slivers, wood throws a
## handful of long splinters, metal throws a few heavy chunks. Keeping it all
## in one place means adding a new material is a single dictionary entry
## rather than a scatter of `if kind == ...` branches.

enum Kind { WOOD, GLASS, CERAMIC, METAL, PLASTIC, ORGANIC, PAPER, FABRIC, STONE }

## Per-kind shard recipe + surface look. Fields:
##   sides         min/max corners of the shard's cross-section polygon
##   radius_min    how far a corner may pull *in* (lower = more jagged)
##   height        shard length along its own Y, as a multiple of chunk size
##   taper         how much the far end shrinks (low = pointy wedge)
##   skew          lateral offset of the far end, as a fraction of radius
##   stretch       random per-axis squash/stretch of the cross-section
##   density       kg/m^3, used to give chunks a believable mass
##   count_scale   multiplier on how many chunks a break produces
##   chunk_scale   multiplier on how big each chunk is
##   roughness/metallic/alpha   surface look of the chunks
##   bounce/friction            physics material of the chunks
const PROFILES := {
	Kind.WOOD: {
		"sides": Vector2i(3, 5), "radius_min": 0.45,
		"height": Vector2(1.2, 2.2), "taper": Vector2(0.25, 0.8), "skew": 0.3,
		"stretch": Vector2(0.3, 0.7),
		"density": 620.0, "count_scale": 1.0, "chunk_scale": 1.0,
		"roughness": 0.85, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.15, "friction": 0.9,
	},
	Kind.GLASS: {
		"sides": Vector2i(3, 4), "radius_min": 0.2,
		"height": Vector2(0.05, 0.16), "taper": Vector2(0.12, 0.55), "skew": 0.5,
		"stretch": Vector2(0.6, 1.9),
		"density": 2500.0, "count_scale": 1.9, "chunk_scale": 0.6,
		"roughness": 0.08, "metallic": 0.0, "alpha": 0.55,
		"bounce": 0.25, "friction": 0.55,
	},
	Kind.CERAMIC: {
		"sides": Vector2i(3, 6), "radius_min": 0.35,
		"height": Vector2(0.12, 0.3), "taper": Vector2(0.35, 0.95), "skew": 0.4,
		"stretch": Vector2(0.7, 1.5),
		"density": 2300.0, "count_scale": 1.5, "chunk_scale": 0.85,
		"roughness": 0.35, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.2, "friction": 0.7,
	},
	Kind.METAL: {
		"sides": Vector2i(4, 7), "radius_min": 0.45,
		"height": Vector2(0.3, 0.9), "taper": Vector2(0.45, 1.0), "skew": 0.35,
		"stretch": Vector2(0.6, 1.4),
		"density": 3200.0, "count_scale": 0.75, "chunk_scale": 1.25,
		"roughness": 0.4, "metallic": 0.85, "alpha": 1.0,
		"bounce": 0.12, "friction": 0.8,
	},
	Kind.PLASTIC: {
		"sides": Vector2i(3, 6), "radius_min": 0.3,
		"height": Vector2(0.12, 0.45), "taper": Vector2(0.3, 0.9), "skew": 0.45,
		"stretch": Vector2(0.6, 1.6),
		"density": 950.0, "count_scale": 1.25, "chunk_scale": 0.9,
		"roughness": 0.5, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.3, "friction": 0.7,
	},
	Kind.ORGANIC: {
		"sides": Vector2i(3, 4), "radius_min": 0.55,
		"height": Vector2(0.6, 1.3), "taper": Vector2(0.1, 0.5), "skew": 0.25,
		"stretch": Vector2(0.8, 1.3),
		"density": 900.0, "count_scale": 0.9, "chunk_scale": 1.35,
		"roughness": 0.75, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.05, "friction": 1.0,
	},
	Kind.PAPER: {
		"sides": Vector2i(4, 7), "radius_min": 0.25,
		"height": Vector2(0.02, 0.07), "taper": Vector2(0.5, 1.0), "skew": 0.55,
		"stretch": Vector2(0.7, 1.8),
		"density": 350.0, "count_scale": 1.7, "chunk_scale": 1.1,
		"roughness": 0.95, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.02, "friction": 1.0,
	},
	Kind.FABRIC: {
		"sides": Vector2i(4, 6), "radius_min": 0.35,
		"height": Vector2(0.06, 0.2), "taper": Vector2(0.55, 1.0), "skew": 0.5,
		"stretch": Vector2(0.8, 1.6),
		"density": 480.0, "count_scale": 1.2, "chunk_scale": 1.15,
		"roughness": 1.0, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.02, "friction": 1.0,
	},
	Kind.STONE: {
		"sides": Vector2i(4, 7), "radius_min": 0.5,
		"height": Vector2(0.5, 1.2), "taper": Vector2(0.4, 0.95), "skew": 0.35,
		"stretch": Vector2(0.7, 1.3),
		"density": 2700.0, "count_scale": 0.9, "chunk_scale": 1.2,
		"roughness": 0.9, "metallic": 0.0, "alpha": 1.0,
		"bounce": 0.08, "friction": 1.0,
	},
}

static func of(kind: int) -> Dictionary:
	return PROFILES.get(kind, PROFILES[Kind.WOOD])
