class_name ItemDef
extends Resource

## Describes one spawnable/destructible object for the sidebar list.
## Geometry is generated procedurally (see Destructible.gd) so new items
## can be added here without needing any imported art assets.

enum MeshType { BOX, CYLINDER, SPHERE, PLANE }

var id: String = ""
var display_name: String = ""
var mesh_type: int = MeshType.BOX
var size: Vector3 = Vector3(0.5, 0.5, 0.5)
var color: Color = Color(0.8, 0.8, 0.8)
var health: float = 100.0
var mass: float = 5.0
var bounce: float = 0.2
var friction: float = 0.8
var custom_texture: Texture2D = null

static func create(
	p_id: String,
	p_display_name: String,
	p_mesh_type: int,
	p_size: Vector3,
	p_color: Color,
	p_health: float,
	p_mass: float,
	p_bounce: float = 0.2,
	p_friction: float = 0.8,
	p_custom_texture: Texture2D = null
) -> ItemDef:
	var def := ItemDef.new()
	def.id = p_id
	def.display_name = p_display_name
	def.mesh_type = p_mesh_type
	def.size = p_size
	def.color = p_color
	def.health = p_health
	def.mass = p_mass
	def.bounce = p_bounce
	def.friction = p_friction
	def.custom_texture = p_custom_texture
	return def
