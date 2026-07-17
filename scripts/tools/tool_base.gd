class_name ToolBase
extends Node3D

## Common interface every held tool implements. Player.gd calls primary_use()
## on a single click and held_use() every physics frame while the mouse
## button is held, and doesn't care which tool is currently equipped.

var camera: Camera3D

var _sway_elapsed := 0.0

## Subtle idle bob/sway so held tools never look perfectly static. Call once
## per frame from each tool's _process(). Drives this node's own
## position/rotation directly since tools sit at a fixed local offset inside
## Player's ToolSocket and don't use position/rotation for anything else.
func apply_idle_sway(delta: float, intensity: float = 1.0) -> void:
	_sway_elapsed += delta
	var bob := sin(_sway_elapsed * 1.8) * 0.01
	var sway := sin(_sway_elapsed * 0.9) * 0.006
	position = Vector3(sway, bob, 0.0) * intensity
	rotation = Vector3(0.0, sway * 0.4, bob * 0.3) * intensity

func equip(p_camera: Camera3D) -> void:
	camera = p_camera

func unequip() -> void:
	pass

## Single click / tap action (sledgehammer swing, blade slice).
func primary_use() -> void:
	pass

## Continuous-hold action (flamethrower stream). No-op for tools that don't need it.
func held_use(_delta: float, _is_pressed: bool) -> void:
	pass

## Shared helper: find every physics body overlapping a sphere in world space.
func _find_bodies_in_sphere(world_pos: Vector3, radius: float) -> Array:
	var space_state := get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	params.shape = shape
	params.transform = Transform3D(Basis(), world_pos)
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var results := space_state.intersect_shape(params, 32)
	var out := []
	for r in results:
		var collider = r.get("collider")
		if collider and is_instance_valid(collider):
			out.append(collider)
	return out
