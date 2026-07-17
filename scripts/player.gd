extends CharacterBody3D

## First-person controller. Mouse look + WASD while the mouse is captured;
## pressing E (or Esc) opens the item sidebar, releases the mouse, and
## suspends movement/tool input so clicking UI doesn't also swing a weapon.
##
## Browser quirks this has to work around (native builds are unaffected):
## - Pointer lock can only be entered from a user gesture, so we can't just
##   capture the mouse in _ready() on web -- the request silently fails
##   until the player clicks the canvas. We start visible and capture on
##   the first click instead.
## - When the mouse is captured, the browser itself intercepts Esc to force
##   pointer-lock exit before the page ever sees a key event, so our
##   "ui_cancel" action never fires. That desyncs Input.mouse_mode (now
##   VISIBLE) from menu_open (still false) -- the player would be left with
##   a free cursor but no menu and frozen-looking gameplay. We poll for that
##   desync every frame and open the menu to match, which is what actually
##   makes Esc leave the game in a browser.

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

var _bob_time := 0.0
var _kick_pitch := 0.0
var _last_step_phase := 0
var _shake_trauma := 0.0

var _tool_scenes := {
	"sledgehammer": preload("res://scenes/tools/Sledgehammer.tscn"),
	"flamethrower": preload("res://scenes/tools/Flamethrower.tscn"),
	"blade": preload("res://scenes/tools/Blade.tscn"),
}
const TOOL_ORDER := ["sledgehammer", "flamethrower", "blade"]

func _ready() -> void:
	menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Events.tool_selected.connect(_equip_tool)
	Events.camera_kick_requested.connect(_on_camera_kick_requested)
	_equip_tool(TOOL_ORDER[0])

func _on_camera_kick_requested(strength: float) -> void:
	_kick_pitch -= strength
	_shake_trauma = clamp(_shake_trauma + strength * 6.0, 0.0, 1.0)

func _process(_delta: float) -> void:
	# Browser-initiated pointer-lock exit (Esc) never reaches us as a key
	# event, so catch the mode change here instead of in _unhandled_input.
	if not menu_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_set_menu_open(true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not menu_open:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		head.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		head.rotation.x = clamp(head.rotation.x, -PITCH_LIMIT, PITCH_LIMIT)

	if event.is_action_pressed("toggle_menu") or event.is_action_pressed("ui_cancel"):
		_set_menu_open(not menu_open)
		return

	if menu_open:
		# A click while the menu is open re-requests pointer lock (needed on
		# web, where entering capture mode requires a user gesture). Clicks
		# on the sidebar/hotbar itself are consumed by those Controls and
		# never reach _unhandled_input, so any click that gets here is a
		# click on the 3D view -- i.e. "resume playing".
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_set_menu_open(false)
		return

	if event.is_action_pressed("reset_room"):
		Events.reset_room_requested.emit()
	elif event.is_action_pressed("toggle_dark_mode"):
		Events.dark_mode_toggle_requested.emit()
	elif event.is_action_pressed("hotbar_1"):
		_equip_tool(TOOL_ORDER[0])
	elif event.is_action_pressed("hotbar_2"):
		_equip_tool(TOOL_ORDER[1])
	elif event.is_action_pressed("hotbar_3"):
		_equip_tool(TOOL_ORDER[2])
	elif event.is_action_pressed("weapon_next"):
		_cycle_tool(1)
	elif event.is_action_pressed("weapon_prev"):
		_cycle_tool(-1)
	elif event.is_action_pressed("use_tool") and current_tool and current_tool.has_method("primary_use"):
		current_tool.primary_use()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") as float * delta

	if menu_open:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)
		move_and_slide()
		_update_camera_effects(delta)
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
	_update_camera_effects(delta)

## Procedural head bob while walking + a decaying recoil kick triggered by
## Events.camera_kick_requested (weapon hits, nearby fire).
func _update_camera_effects(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var speed_ratio: float = clamp(horizontal_speed / SPEED, 0.0, 1.0)
	if is_on_floor() and speed_ratio > 0.05 and not menu_open:
		_bob_time += delta * (4.0 + speed_ratio * 4.0)
		var step_phase := int(floor(_bob_time / PI))
		if step_phase != _last_step_phase:
			_last_step_phase = step_phase
			Sfx.play_footstep(global_position)
	var bob_vert := sin(_bob_time) * 0.035 * speed_ratio
	var bob_horiz := cos(_bob_time * 0.5) * 0.02 * speed_ratio

	# Trauma-based shake: decays on its own and is squared so small hits barely
	# register while big ones (explosions) still punch the screen noticeably.
	_shake_trauma = move_toward(_shake_trauma, 0.0, delta * 1.8)
	var shake_amount := _shake_trauma * _shake_trauma
	var shake_offset := Vector3(
		(randf() * 2.0 - 1.0) * 0.03 * shake_amount,
		(randf() * 2.0 - 1.0) * 0.03 * shake_amount,
		0.0
	)
	camera.position = Vector3(bob_horiz, bob_vert, 0.0) + shake_offset

	_kick_pitch = move_toward(_kick_pitch, 0.0, delta * 4.0)
	camera.rotation.x = _kick_pitch + (randf() * 2.0 - 1.0) * 0.015 * shake_amount

func _set_menu_open(value: bool) -> void:
	menu_open = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED
	Events.sidebar_toggled.emit(menu_open)

func _cycle_tool(direction: int) -> void:
	var current_index := TOOL_ORDER.find(_current_tool_id)
	var next_index := wrapi(current_index + direction, 0, TOOL_ORDER.size())
	_equip_tool(TOOL_ORDER[next_index])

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
