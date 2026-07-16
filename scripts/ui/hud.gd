extends Control

# In-game HUD: crosshair, weapon name, controls reminder

var weapon_label: Label = null
var crosshair: Control = null
var hint_label: Label = null
var player: Node = null
var weapon_manager: Node = null

func _ready() -> void:
	_build_crosshair()
	_build_weapon_label()
	_build_hint()
	set_process(true)

func _build_crosshair() -> void:
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	add_child(crosshair)

	var h := ColorRect.new()
	h.color = Color(1, 1, 1, 0.8)
	h.size = Vector2(14, 2)
	h.position = Vector2(-7, -1)
	crosshair.add_child(h)

	var v := ColorRect.new()
	v.color = Color(1, 1, 1, 0.8)
	v.size = Vector2(2, 14)
	v.position = Vector2(-1, -7)
	crosshair.add_child(v)

func _build_weapon_label() -> void:
	weapon_label = Label.new()
	weapon_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	weapon_label.position = Vector2(20, -70)
	weapon_label.text = "[1] Sledgehammer"
	weapon_label.add_theme_font_size_override("font_size", 16)
	weapon_label.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	weapon_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	weapon_label.add_theme_constant_override("shadow_offset_x", 2)
	weapon_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(weapon_label)

	# Weapon list (all three)
	var all_weapons := Label.new()
	all_weapons.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	all_weapons.position = Vector2(20, -120)
	all_weapons.text = "[1] Sledgehammer   [2] Flamethrower   [3] Katana"
	all_weapons.add_theme_font_size_override("font_size", 12)
	all_weapons.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(all_weapons)

func _build_hint() -> void:
	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint_label.position = Vector2(-280, -80)
	hint_label.text = "E: Pick up / Throw\nLMB: Attack\nScroll: Switch\nESC: Pause / Load Image"
	hint_label.add_theme_font_size_override("font_size", 12)
	hint_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	add_child(hint_label)

func _process(_delta: float) -> void:
	# Update weapon name from player's weapon manager
	if player == null:
		player = get_tree().get_nodes_in_group("player").front() if get_tree().get_nodes_in_group("player").size() > 0 else null
		if player == null:
			# Try finding by type
			var root := get_tree().root
			for child in root.get_children():
				var p := child.get_node_or_null("Player")
				if p:
					player = p
					break
	if player and player.has_method("get") and player.weapon_manager:
		if weapon_label:
			weapon_label.text = "Weapon: " + player.weapon_manager.get_current_name()
