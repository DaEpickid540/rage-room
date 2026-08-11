class_name ItemDef
extends Resource

## Describes one spawnable/destructible prop for the sidebar list.
##
## Geometry is a list of PartDefs assembled at runtime (see
## scripts/objects/destructible.gd), so new items can be added to
## item_database.gd without needing any imported art. `material_kind` decides
## what the thing breaks into -- see MaterialProfile.

var id: String = ""
var display_name: String = ""
## Sidebar grouping only.
var category: String = "Misc"
var material_kind: int = MaterialProfile.Kind.WOOD
var parts: Array[PartDef] = []
## What the fragments are made of. Empty means "same as material_kind"; a
## CRT TV lists both plastic and glass so it sprays a mix of both.
var debris_kinds: Array[int] = []
var health: float = 100.0
var mass: float = 5.0
var bounce: float = 0.15
var friction: float = 0.85
var custom_texture: Texture2D = null

var _bounds: AABB = AABB()
var _bounds_valid: bool = false

static func make(
	p_id: String,
	p_display_name: String,
	p_category: String,
	p_material_kind: int,
	p_health: float,
	p_mass: float,
	p_parts: Array
) -> ItemDef:
	var def := ItemDef.new()
	def.id = p_id
	def.display_name = p_display_name
	def.category = p_category
	def.material_kind = p_material_kind
	def.health = p_health
	def.mass = p_mass
	def.parts.assign(p_parts)
	return def

func with_physics(p_bounce: float, p_friction: float) -> ItemDef:
	bounce = p_bounce
	friction = p_friction
	return self

func with_debris(kinds: Array) -> ItemDef:
	debris_kinds.assign(kinds)
	return self

func with_texture(texture: Texture2D) -> ItemDef:
	custom_texture = texture
	return self

## Local-space bounds of the assembled prop.
func bounds() -> AABB:
	if _bounds_valid:
		return _bounds
	var first := true
	for part in parts:
		var part_aabb := part.aabb()
		if first:
			_bounds = part_aabb
			first = false
		else:
			_bounds = _bounds.merge(part_aabb)
	_bounds_valid = true
	return _bounds

## Drop height that clears the floor no matter where the prop's origin sits.
func spawn_height(clearance: float = 0.5) -> float:
	return clearance - bounds().position.y

func debris_kind_pool() -> Array[int]:
	if debris_kinds.is_empty():
		var fallback: Array[int] = [material_kind]
		return fallback
	return debris_kinds
