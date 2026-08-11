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

const TOOL_ORDER := ["bat", "flamethrower", "dynamite"]
const TOOL_LABELS := {"bat": "Bat [1]", "flamethrower": "Flamethrower [2]", "dynamite": "Dynamite [3]"}
const TOOL_COLORS := {"bat": Color(0.72, 0.52, 0.28), "flamethrower": Color(1.0, 0.5, 0.15), "dynamite": Color(0.8, 0.15, 0.15)}

func _ready() -> void:
	_build_sidebar()
	_build_hotbar()
	_build_crosshair()
	_build_status_label()
	_refresh_item_list()

	Events.sidebar_toggled.connect(_on_sidebar_toggled)
	Events.tool_changed.connect(_on_tool_changed)
	image_importer.image_ready.connect(_on_image_ready)
	image_importer.import_failed.connect(_on_image_import_failed)

	sidebar_panel.visible = false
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

## Grouped by category, in catalogue order -- a flat list of nearly forty props
## is a wall of identical buttons to scroll through.
func _refresh_item_list() -> void:
	for child in item_list_box.get_children():
		child.queue_free()
	var current_category := ""
	for def in Items.all_items():
		if def.category != current_category:
			current_category = def.category
			var header := Label.new()
			header.text = current_category.to_upper()
			header.add_theme_font_size_override("font_size", 11)
			header.modulate = Color(1, 0.85, 0.4, 0.75)
			if item_list_box.get_child_count() > 0:
				var spacer := Control.new()
				spacer.custom_minimum_size = Vector2(0, 6)
				item_list_box.add_child(spacer)
			item_list_box.add_child(header)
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
	status_label.offset_left = -460
	status_label.offset_top = -30
	status_label.offset_right = -10
	status_label.offset_bottom = -8
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.modulate = Color(1, 1, 1, 0.55)
	status_label.text = "WASD move   Mouse look   Click: use tool   1/2/3: tools   E: items   R: reset"
	add_child(status_label)

func _on_sidebar_toggled(is_open: bool) -> void:
	sidebar_panel.visible = is_open
	crosshair.visible = not is_open
	if is_open:
		_refresh_item_list()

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
