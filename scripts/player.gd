extends CharacterBody3D

## First-person controller. Mouse look + WASD while the mouse is captured;
## pressing E (or Esc) opens the item sidebar, releases the mouse, and
## suspends movement/tool input so clicking UI doesn't also swing the bat.

const SPEED := 4.5
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0025
const PITCH_LIMIT := deg_to_rad(85.0)

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var tool_socket: Node3D = $Head/Camera3D/ToolSocket

var menu_open := false
var current_tool: Node = null
var _current_tool_id := ""

var _tool_scenes := {
	"bat": preload("res://scenes/tools/Bat.tscn"),
	"flamethrower": preload("res://scenes/tools/Flamethrower.tscn"),
	"dynamite": preload("res://scenes/tools/Dynamite.tscn"),
}
const TOOL_ORDER := ["bat", "flamethrower", "dynamite"]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Events.tool_selected.connect(_equip_tool)
	_equip_tool(TOOL_ORDER[0])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not menu_open:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		head.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		head.rotation.x = clamp(head.rotation.x, -PITCH_LIMIT, PITCH_LIMIT)

	if event.is_action_pressed("toggle_menu") or event.is_action_pressed("ui_cancel"):
		_set_menu_open(not menu_open)
		return

	if menu_open:
		return

	if event.is_action_pressed("reset_room"):
		Events.reset_room_requested.emit()
	elif event.is_action_pressed("hotbar_1"):
		_equip_tool(TOOL_ORDER[0])
	elif event.is_action_pressed("hotbar_2"):
		_equip_tool(TOOL_ORDER[1])
	elif event.is_action_pressed("hotbar_3"):
		_equip_tool(TOOL_ORDER[2])
	elif event.is_action_pressed("use_tool") and current_tool and current_tool.has_method("primary_use"):
		current_tool.primary_use()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") as float * delta

	if menu_open:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)
		move_and_slide()
		return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input_dir.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1.0
	input_dir = input_dir.normalized()

	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	if current_tool and current_tool.has_method("held_use"):
		current_tool.held_use(delta, Input.is_action_pressed("use_tool"))

	move_and_slide()

func _set_menu_open(value: bool) -> void:
	menu_open = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED
	Events.sidebar_toggled.emit(menu_open)

func _equip_tool(tool_id: String) -> void:
	if tool_id == _current_tool_id or not _tool_scenes.has(tool_id):
		return
	if current_tool:
		if current_tool.has_method("unequip"):
			current_tool.unequip()
		current_tool.queue_free()
	var scene: PackedScene = _tool_scenes[tool_id]
	current_tool = scene.instantiate()
	tool_socket.add_child(current_tool)
	if current_tool.has_method("equip"):
		current_tool.equip(camera)
	_current_tool_id = tool_id
	Events.tool_changed.emit(tool_id)
