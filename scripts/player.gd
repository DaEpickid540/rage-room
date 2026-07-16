extends CharacterBody3D

const SPEED := 5.0
const MOUSE_SENSITIVITY := 0.0015
const THROW_FORCE := 12.0
const PICKUP_DISTANCE := 2.2
const REACH_DISTANCE := 3.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var pause_layer: CanvasLayer = null
var held_object: RigidBody3D = null
var weapon_manager: Node = null

@onready var camera: Camera3D = $Camera3D
@onready var weapon_holder: Node3D = $Camera3D/WeaponHolder
@onready var attack_ray: RayCast3D = $Camera3D/RayCast3D
@onready var interact_ray: RayCast3D = $Camera3D/InteractRay

signal weapon_changed(weapon_name: String)
signal attack_performed(weapon_name: String)

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_spawn_weapon_manager()

func _spawn_weapon_manager() -> void:
	var wm_script := load("res://scripts/weapons/weapon_manager.gd")
	weapon_manager = Node3D.new()
	weapon_manager.name = "WeaponManager"
	weapon_manager.set_script(wm_script)
	weapon_holder.add_child(weapon_manager)
	weapon_manager.set_holder(weapon_holder, camera, attack_ray)
	weapon_changed.connect(func(n): pass)

func set_pause_layer(pl: CanvasLayer) -> void:
	pause_layer = pl

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, -PI / 2.0 + 0.05, PI / 2.0 - 0.05)

	if Input.is_action_just_pressed("pause"):
		_toggle_pause()

	if Input.is_action_just_pressed("pickup"):
		_handle_pickup()

	if weapon_manager and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if Input.is_action_just_pressed("scroll_up"):
			weapon_manager.cycle_weapon(-1)
		elif Input.is_action_just_pressed("scroll_down"):
			weapon_manager.cycle_weapon(1)
		elif Input.is_action_just_pressed("weapon_1"):
			weapon_manager.select_weapon(0)
		elif Input.is_action_just_pressed("weapon_2"):
			weapon_manager.select_weapon(1)
		elif Input.is_action_just_pressed("weapon_3"):
			weapon_manager.select_weapon(2)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction.length() > 0.1:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

	# Update held object position
	if held_object:
		var target := camera.global_position + (-camera.global_transform.basis.z * 1.5)
		held_object.linear_velocity = (target - held_object.global_position) * 15.0
		held_object.angular_velocity = Vector3.ZERO

	# Weapon attack
	if Input.is_action_pressed("attack") and weapon_manager and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		weapon_manager.try_attack()
	if Input.is_action_just_released("attack") and weapon_manager:
		weapon_manager.release_attack()

func _handle_pickup() -> void:
	if held_object:
		# Throw
		held_object.gravity_scale = 1.0
		held_object.freeze = false
		var throw_dir := -camera.global_transform.basis.z
		held_object.apply_central_impulse(throw_dir * THROW_FORCE)
		held_object.apply_torque_impulse(Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)))
		held_object = null
		return

	interact_ray.force_raycast_update()
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col is RigidBody3D and col.has_method("get_mass_category"):
			if col.get_mass_category() == "light":
				held_object = col
				col.gravity_scale = 0.0

func _toggle_pause() -> void:
	if pause_layer == null:
		return
	var is_paused := !pause_layer.visible
	pause_layer.visible = is_paused
	get_tree().paused = is_paused
	if is_paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
