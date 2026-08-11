class_name ToolBase
extends Node3D

## Common interface every held tool implements. Player.gd calls primary_use()
## on a single click and held_use() every physics frame while the mouse
## button is held, and doesn't care which tool is currently equipped.

var camera: Camera3D

func equip(p_camera: Camera3D) -> void:
	camera = p_camera

func unequip() -> void:
	pass

## Single click / tap action (bat swing, throw dynamite).
func primary_use() -> void:
	pass

## Continuous-hold action (flamethrower stream). No-op for tools that don't need it.
func held_use(_delta: float, _is_pressed: bool) -> void:
	pass

## Shared helper: find every physics body overlapping a sphere in world space.
## Props are built from many collision shapes, so a single body comes back once
## per overlapping shape -- deduplicate or a bat swing lands five times at once.
func _find_bodies_in_sphere(world_pos: Vector3, radius: float) -> Array:
	var space_state := get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	params.shape = shape
	params.transform = Transform3D(Basis(), world_pos)
	params.collide_with_bodies = true
	params.collide_with_areas = false
	var results := space_state.intersect_shape(params, 64)
	var out := []
	for r in results:
		var collider = r.get("collider")
		if collider and is_instance_valid(collider) and not out.has(collider):
			out.append(collider)
	return out
