extends CanvasLayer

## Whole UI is built in code (no hand-authored Control anchors/offsets in a
## .tscn) so the sidebar, hotbar, crosshair and status hint are all wired up
## here. Sidebar visibility follows Player.gd's menu_open state.

@onready var image_importer: ImageImporter = $ImageImporter

var sidebar_panel: PanelContainer
var item_list_box: VBoxContainer
var hotbar_icons: Dictionary = {}
var crosshair: Control
var status_label: Label
var dark_mode_button: Button
var score_label: Label

var score := 0
var combo := 0
var _combo_timer: Timer

const COMBO_WINDOW := 2.5
const TOOL_ORDER := ["sledgehammer", "flamethrower", "blade"]
const TOOL_LABELS := {"sledgehammer": "Sledgehammer [1]", "flamethrower": "Flamethrower [2]", "blade": "Blade [3]"}
const TOOL_COLORS := {"sledgehammer": Color(0.42, 0.28, 0.15), "flamethrower": Color(1.0, 0.5, 0.15), "blade": Color(0.82, 0.84, 0.87)}

func _ready() -> void:
	_build_sidebar()
	_build_hotbar()
	_build_crosshair()
	_build_status_label()
	_build_score_label()
	_refresh_item_list()

	Events.sidebar_toggled.connect(_on_sidebar_toggled)
	Events.tool_changed.connect(_on_tool_changed)
	Events.dark_mode_changed.connect(_on_dark_mode_changed)
	Events.item_destroyed.connect(_on_item_destroyed)
	Events.reset_room_requested.connect(_on_score_reset_requested)
	image_importer.image_ready.connect(_on_image_ready)
	image_importer.import_failed.connect(_on_image_import_failed)

	# Player starts with its menu open and mouse visible (see player.gd) so
	# entering play requires an actual click/E press -- necessary on web,
	# where pointer lock can only be requested from a user gesture.
	_on_sidebar_toggled(true)
	_on_tool_changed(TOOL_ORDER[0])

func _build_sidebar() -> void:
	sidebar_panel = PanelContainer.new()
	sidebar_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sidebar_panel.custom_minimum_size = Vector2(260, 0)
	sidebar_panel.offset_right = 260
	add_child(sidebar_panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	sidebar_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "Rage Room"
	title.add_theme_font_size_override("font_size", 20)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Click an item to drop it in. E to close."
	subtitle.modulate = Color(1, 1, 1, 0.6)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD
	layout.add_child(subtitle)

	var import_button := Button.new()
	import_button.text = "+ Import Custom Image"
	import_button.pressed.connect(func(): image_importer.start_import())
	layout.add_child(import_button)

	var import_hint := Label.new()
	import_hint.text = "Or drag an image file onto the window."
	import_hint.modulate = Color(1, 1, 1, 0.5)
	import_hint.add_theme_font_size_override("font_size", 12)
	import_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	layout.add_child(import_hint)

	layout.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)

	item_list_box = VBoxContainer.new()
	item_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(item_list_box)

	layout.add_child(HSeparator.new())

	var reset_button := Button.new()
	reset_button.text = "Reset Room [R]"
	reset_button.pressed.connect(func(): Events.reset_room_requested.emit())
	layout.add_child(reset_button)

	dark_mode_button = Button.new()
	dark_mode_button.text = "Dark Room: OFF [L]"
	dark_mode_button.pressed.connect(func(): Events.dark_mode_toggle_requested.emit())
	layout.add_child(dark_mode_button)

func _refresh_item_list() -> void:
	for child in item_list_box.get_children():
		child.queue_free()
	for def in Items.all_items():
		var button := Button.new()
		button.text = def.display_name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_make_spawn_handler(def))
		item_list_box.add_child(button)

func _make_spawn_handler(def: ItemDef) -> Callable:
	return func(): Events.spawn_item_requested.emit(def)

func _build_hotbar() -> void:
	var hotbar := HBoxContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.offset_left = -165
	hotbar.offset_right = 165
	hotbar.offset_top = -90
	hotbar.offset_bottom = -20
	hotbar.add_theme_constant_override("separation", 10)
	add_child(hotbar)

	for tool_id in TOOL_ORDER:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(90, 70)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_make_slot_input_handler(tool_id))

		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_child(inner)

		var center := CenterContainer.new()
		var swatch := ColorRect.new()
		swatch.color = TOOL_COLORS[tool_id]
		swatch.custom_minimum_size = Vector2(28, 28)
		center.add_child(swatch)
		inner.add_child(center)

		var label := Label.new()
		label.text = TOOL_LABELS[tool_id]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 12)
		inner.add_child(label)

		hotbar_icons[tool_id] = slot
		hotbar.add_child(slot)

func _make_slot_input_handler(tool_id: String) -> Callable:
	return func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Events.tool_selected.emit(tool_id)

func _build_crosshair() -> void:
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -3
	crosshair.offset_top = -3
	crosshair.offset_right = 3
	crosshair.offset_bottom = 3
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.set_anchors_preset(Control.PRESET_FULL_RECT)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.add_child(dot)

func _build_status_label() -> void:
	status_label = Label.new()
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	status_label.offset_left = -540
	status_label.offset_top = -30
	status_label.offset_right = -10
	status_label.offset_bottom = -8
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.modulate = Color(1, 1, 1, 0.55)
	status_label.text = "WASD move   Mouse look   Click: use tool   1/2/3 or scroll: tools   E: items   R: reset   L: dark room"
	add_child(status_label)

func _build_score_label() -> void:
	# Top-right rather than top-left so it never overlaps the sidebar panel,
	# which occupies the left 260px whenever it's open.
	score_label = Label.new()
	score_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	score_label.offset_left = -260
	score_label.offset_top = 16
	score_label.offset_right = -20
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.add_theme_font_size_override("font_size", 22)
	score_label.modulate = Color(1, 1, 1, 0.9)
	_update_score_label()
	add_child(score_label)

func _on_sidebar_toggled(is_open: bool) -> void:
	sidebar_panel.visible = is_open
	crosshair.visible = not is_open
	if is_open:
		_refresh_item_list()

func _on_dark_mode_changed(is_dark: bool) -> void:
	dark_mode_button.text = "Dark Room: ON [L]" if is_dark else "Dark Room: OFF [L]"

func _on_item_destroyed(_item_id: String) -> void:
	score += 1
	combo += 1
	_update_score_label()

	if not _combo_timer:
		_combo_timer = Timer.new()
		_combo_timer.one_shot = true
		_combo_timer.timeout.connect(_on_combo_expired)
		add_child(_combo_timer)
	_combo_timer.start(COMBO_WINDOW)

	score_label.scale = Vector2(1.25, 1.25)
	var pop_tween := create_tween()
	pop_tween.tween_property(score_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_combo_expired() -> void:
	combo = 0
	_update_score_label()

func _on_score_reset_requested() -> void:
	score = 0
	combo = 0
	if _combo_timer:
		_combo_timer.stop()
	_update_score_label()

func _update_score_label() -> void:
	if not score_label:
		return
	if combo >= 2:
		score_label.text = "Destroyed: %d   Combo x%d!" % [score, combo]
	else:
		score_label.text = "Destroyed: %d" % score

func _on_tool_changed(tool_id: String) -> void:
	for id in hotbar_icons.keys():
		var slot: PanelContainer = hotbar_icons[id]
		var selected: bool = id == tool_id
		slot.modulate = Color(1, 1, 1, 1) if selected else Color(1, 1, 1, 0.6)
		slot.add_theme_stylebox_override("panel", _make_slot_style(selected))

func _make_slot_style(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	style.border_color = Color(1, 0.8, 0.2) if selected else Color(0.4, 0.4, 0.45)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(6)
	return style

func _on_image_ready(texture: Texture2D, display_name: String) -> void:
	var def := Items.register_custom_image_item(texture, display_name)
	Events.image_imported.emit(def)
	if sidebar_panel.visible:
		_refresh_item_list()
	status_label.text = "Imported '%s' -- open the item list (E) to spawn it." % display_name

func _on_image_import_failed(reason: String) -> void:
	status_label.text = "Image import failed: %s" % reason
