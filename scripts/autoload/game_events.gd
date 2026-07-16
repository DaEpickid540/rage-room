extends Node

## Global signal bus. Decouples the HUD from Main/Player so UI code never
## has to reach into the scene tree directly.

signal spawn_item_requested(item_def: ItemDef)
signal tool_selected(tool_id: String) ## HUD/hotkeys -> Player: please equip this tool
signal tool_changed(tool_id: String) ## Player -> HUD: this tool is now active
signal image_imported(item_def: ItemDef)
signal reset_room_requested
signal sidebar_toggled(is_open: bool)
