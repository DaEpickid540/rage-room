extends Control

# Pause menu: Resume, Load Image (for canvas), Quit

var file_dialog: FileDialog = null
var canvas_node: Node = null

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	# Dark overlay
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.65)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Panel
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(320, 280)
	panel.position = Vector2(-160, -140)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "RAGE ROOM"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.3, 0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "PAUSED"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Resume button
	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	resume_btn.pressed.connect(_on_resume)
	vbox.add_child(resume_btn)

	# Load Image button
	var img_btn := Button.new()
	img_btn.text = "Load Custom Image onto Canvas"
	img_btn.custom_minimum_size = Vector2(0, 40)
	img_btn.tooltip_text = "Pick a PNG or JPG — it will appear on the canvas in the room."
	img_btn.pressed.connect(_on_load_image)
	vbox.add_child(img_btn)

	# Status label
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "No custom image loaded."
	status.add_theme_font_size_override("font_size", 11)
	status.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(status)

	var sep2 := HSeparator.new()
	vbox.add_child(sep2)

	# Quit button
	var quit_btn := Button.new()
	quit_btn.text = "Quit Game"
	quit_btn.custom_minimum_size = Vector2(0, 40)
	quit_btn.pressed.connect(_on_quit)
	vbox.add_child(quit_btn)

	# File dialog
	file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Image Files"])
	file_dialog.title = "Select an Image to Load onto Canvas"
	file_dialog.size = Vector2i(700, 500)
	file_dialog.file_selected.connect(_on_image_selected)
	add_child(file_dialog)

func _on_resume() -> void:
	get_tree().paused = false
	get_parent().visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_load_image() -> void:
	file_dialog.popup_centered()

func _on_image_selected(path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null:
		_set_status("Failed to load image: " + path.get_file())
		return
	var tex := ImageTexture.create_from_image(img)
	_apply_to_canvas(tex, path.get_file())

func _apply_to_canvas(tex: Texture2D, filename: String) -> void:
	# Find canvas object in scene
	var root := get_tree().root
	_recursive_find_canvas(root, tex)
	_set_status("Image loaded: " + filename)

func _recursive_find_canvas(node: Node, tex: Texture2D) -> void:
	if node.has_method("apply_custom_texture") and node.has_method("get_mass_category"):
		# Check if it's a canvas type
		if node.has_variable("obj_type"):
			var canvas_enum = 7  # ObjectType.CANVAS
			if node.obj_type == canvas_enum:
				node.apply_custom_texture(tex)
				return
	for child in node.get_children():
		_recursive_find_canvas(child, tex)

func _set_status(msg: String) -> void:
	var sl := get_node_or_null("PanelContainer/VBoxContainer/StatusLabel") 
	if sl == null:
		# Try a broader search
		for child in get_children():
			var panel = child.get_node_or_null("VBoxContainer/StatusLabel")
			if panel:
				panel.text = msg
				return
	else:
		sl.text = msg

func _on_quit() -> void:
	get_tree().quit()
