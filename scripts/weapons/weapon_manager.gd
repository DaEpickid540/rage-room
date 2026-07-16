extends Node3D

# Manages weapon selection, viewmodels, and delegates attacks

const WEAPON_NAMES := ["Sledgehammer", "Flamethrower", "Katana"]
var current_index := 0
var weapons: Array = []
var holder: Node3D = null
var cam: Camera3D = null
var attack_ray: RayCast3D = null

var sledge_script := preload("res://scripts/weapons/sledgehammer.gd")
var flame_script := preload("res://scripts/weapons/flamethrower.gd")
var katana_script := preload("res://scripts/weapons/katana.gd")

func set_holder(h: Node3D, c: Camera3D, ray: RayCast3D) -> void:
	holder = h
	cam = c
	attack_ray = ray
	_build_weapons()
	select_weapon(0)

func _build_weapons() -> void:
	# Sledgehammer
	var sledge := Node3D.new()
	sledge.name = "Sledgehammer"
	sledge.set_script(sledge_script)
	holder.add_child(sledge)
	sledge.setup(cam, attack_ray)
	weapons.append(sledge)

	# Flamethrower
	var flame := Node3D.new()
	flame.name = "Flamethrower"
	flame.set_script(flame_script)
	holder.add_child(flame)
	flame.setup(cam, attack_ray)
	weapons.append(flame)

	# Katana
	var kat := Node3D.new()
	kat.name = "Katana"
	kat.set_script(katana_script)
	holder.add_child(kat)
	kat.setup(cam, attack_ray)
	weapons.append(kat)

func select_weapon(idx: int) -> void:
	current_index = clampi(idx, 0, weapons.size() - 1)
	for i in weapons.size():
		weapons[i].visible = (i == current_index)
		if i == current_index:
			weapons[i].on_equip()

func cycle_weapon(dir: int) -> void:
	select_weapon((current_index + dir + weapons.size()) % weapons.size())

func try_attack() -> void:
	if weapons.size() > current_index:
		weapons[current_index].try_attack()

func release_attack() -> void:
	if weapons.size() > current_index:
		weapons[current_index].release_attack()

func get_current_name() -> String:
	return WEAPON_NAMES[current_index] if current_index < WEAPON_NAMES.size() else "None"
