class_name ImageImporter
extends Node

## Lets the player bring their own picture into the room as a destructible
## picture-frame object. Three code paths:
##  - Desktop/editor: a normal FileDialog reading straight off disk.
##  - Desktop/editor: OS-level drag-and-drop of an image file onto the game
##    window (Window.files_dropped), same decode path as the FileDialog.
##  - Web export: browsers sandbox file access, so we open a hidden HTML
##    <input type="file">, read it with FileReader in JS, and hand the raw
##    bytes back to GDScript through JavaScriptBridge. This path can only be
##    exercised in an actual exported web build, not in the editor.

signal image_ready(texture: Texture2D, display_name: String)
signal import_failed(reason: String)

const SUPPORTED_EXTENSIONS := ["png", "jpg", "jpeg", "webp", "bmp"]

@onready var file_dialog: FileDialog = $FileDialog

func _ready() -> void:
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.title = "Select an image"
	var filter := "*.png,*.jpg,*.jpeg,*.webp,*.bmp;Images"
	file_dialog.filters = PackedStringArray([filter])
	file_dialog.file_selected.connect(_on_native_file_selected)

	# OS-level drag-and-drop onto the game window, desktop only -- browsers
	# don't deliver files_dropped, they'd need their own JS drop-zone handler.
	if not OS.has_feature("web"):
		get_window().files_dropped.connect(_on_files_dropped)

func start_import() -> void:
	if OS.has_feature("web"):
		_start_web_import()
	else:
		file_dialog.popup_centered_ratio(0.6)

func _on_files_dropped(files: PackedStringArray) -> void:
	if not files.is_empty():
		_on_native_file_selected(files[0])

func _on_native_file_selected(path: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		import_failed.emit("Could not read the selected file.")
		return
	_decode_and_emit(bytes, path.get_file().get_basename(), path.get_extension().to_lower())

func _decode_and_emit(bytes: PackedByteArray, display_name: String, extension: String) -> void:
	if not SUPPORTED_EXTENSIONS.has(extension):
		import_failed.emit("Unsupported image format: .%s" % extension)
		return

	var image := Image.new()
	var err: Error
	match extension:
		"png":
			err = image.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			err = image.load_jpg_from_buffer(bytes)
		"webp":
			err = image.load_webp_from_buffer(bytes)
		_:
			err = image.load_bmp_from_buffer(bytes)

	if err != OK:
		import_failed.emit("Could not decode that image file.")
		return

	var texture := ImageTexture.create_from_image(image)
	image_ready.emit(texture, display_name if display_name != "" else "Custom Image")

# --- Web export: hidden <input type=file> + FileReader, bridged back via JavaScriptBridge ---

func _start_web_import() -> void:
	var callback := JavaScriptBridge.create_callback(_on_web_file_data)
	JavaScriptBridge.get_interface("window").__rageRoomFileCallback = callback
	var js := """
	(function() {
		var input = document.createElement('input');
		input.type = 'file';
		input.accept = 'image/png,image/jpeg,image/webp,image/bmp';
		input.style.display = 'none';
		document.body.appendChild(input);
		input.addEventListener('change', function() {
			var file = input.files[0];
			if (!file) { document.body.removeChild(input); return; }
			var reader = new FileReader();
			reader.onload = function() {
				var bytes = new Uint8Array(reader.result);
				var ext = file.name.split('.').pop().toLowerCase();
				window.__rageRoomFileCallback(Array.from(bytes), file.name, ext);
				document.body.removeChild(input);
			};
			reader.readAsArrayBuffer(file);
		});
		input.click();
	})();
	"""
	JavaScriptBridge.eval(js, true)

func _on_web_file_data(args: Array) -> void:
	# args: [byte_array: Array, file_name: String, extension: String]
	# Byte-by-byte because JavaScriptBridge hands us a plain JS Array of
	# numbers, not a typed buffer -- fine for the modestly-sized photos this
	# is meant for, but a multi-megabyte image will be noticeably slow.
	var byte_array: Array = args[0]
	var bytes := PackedByteArray()
	bytes.resize(byte_array.size())
	for i in range(byte_array.size()):
		bytes[i] = byte_array[i]
	var file_name: String = args[1]
	var extension: String = args[2]
	_decode_and_emit(bytes, file_name.get_basename(), extension.to_lower())
