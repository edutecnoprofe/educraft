extends Control

@onready var btn_test: Button = $MarginContainer/VBox/TopBar/BtnTest
@onready var btn_export: Button = $MarginContainer/VBox/TopBar/BtnExport
@onready var btn_import: Button = $MarginContainer/VBox/TopBar/BtnImport
@onready var margin_main: MarginContainer = $MarginContainer
@onready var lbl_title: Label = $MarginContainer/VBox/TopBar/LblTitle

var _js_callback = null
var _js_zip_callback = null
var _current_upload_anim = "Idle"

# ── Parallax ──────────────────────────────────────────────────
var _upload_mode = "anim"  # "anim" | "parallax"
var _current_parallax_layer = 1
var parallax_data = {}
var _parallax_counter = 0

@onready var layers_list = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/ScrollLayers/LayersList
@onready var layer_template = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/ScrollLayers/LayersList/LayerRowTemplate
@onready var btn_add_layer = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/BtnAddLayer
@onready var preview_root = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/RightCol/ParallaxPreview/PreviewRoot


var anims_data = {
	"Idle": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Walk": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Jump": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Crouch": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 }
}

func _apply_theme() -> void:
	var theme = Theme.new()
	var bg_color = Color("#f5f6ff")
	var panel_color = Color("#edf0ff")
	var card_color = Color("#ffffff")
	var primary_color = Color("#005da4")
	var on_primary = Color("#ffffff")
	var text_color = Color("#1c2e51")
	var outline_color = Color("#9badd7")
	
	# Background
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = bg_color
	theme.set_stylebox("panel", "Panel", bg_style)
	self.theme = theme

	# Tab Container
	var tab_bg = StyleBoxFlat.new()
	tab_bg.bg_color = panel_color
	tab_bg.corner_radius_top_left = 32
	tab_bg.corner_radius_top_right = 32
	tab_bg.corner_detail = 16
	theme.set_stylebox("panel", "TabContainer", tab_bg)

	var tab_selected = StyleBoxFlat.new()
	tab_selected.bg_color = card_color
	tab_selected.corner_radius_top_left = 16
	tab_selected.corner_radius_top_right = 16
	tab_selected.content_margin_top = 16
	tab_selected.content_margin_bottom = 12
	tab_selected.content_margin_left = 24
	tab_selected.content_margin_right = 24
	theme.set_stylebox("tab_selected", "TabContainer", tab_selected)

	var tab_unselected = StyleBoxFlat.new()
	tab_unselected.bg_color = bg_color
	tab_unselected.corner_radius_top_left = 16
	tab_unselected.corner_radius_top_right = 16
	tab_unselected.content_margin_top = 16
	tab_unselected.content_margin_bottom = 12
	tab_unselected.content_margin_left = 24
	tab_unselected.content_margin_right = 24
	theme.set_stylebox("tab_unselected", "TabContainer", tab_unselected)

	# Buttons
	var btn_normal = StyleBoxFlat.new()
	btn_normal.bg_color = primary_color
	btn_normal.corner_radius_top_left = 24
	btn_normal.corner_radius_top_right = 24
	btn_normal.corner_radius_bottom_left = 24
	btn_normal.corner_radius_bottom_right = 24
	btn_normal.content_margin_top = 12
	btn_normal.content_margin_bottom = 12
	theme.set_stylebox("normal", "Button", btn_normal)

	var btn_hover = btn_normal.duplicate()
	btn_hover.bg_color = primary_color.lightened(0.1)
	theme.set_stylebox("hover", "Button", btn_hover)
	
	var btn_pressed = btn_normal.duplicate()
	btn_pressed.bg_color = primary_color.darkened(0.1)
	theme.set_stylebox("pressed", "Button", btn_pressed)

	theme.set_color("font_color", "Button", on_primary)
	theme.set_color("font_color", "Label", text_color)

	# Setup background color
	RenderingServer.set_default_clear_color(bg_color)

func _ready() -> void:
	_apply_theme()
	btn_test.focus_mode = Control.FOCUS_NONE
	for anim in anims_data.keys():
		var path = "MarginContainer/VBox/TabContainer/" + anim + "/"
		anims_data[anim]["btn_upload"] = get_node(path + "TopBar" + anim + "/BtnUpload" + anim)
		anims_data[anim]["btn_upload"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["btn_flip"] = get_node(path + "TopBar" + anim + "/BtnFlip" + anim)
		anims_data[anim]["btn_flip"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["texture_sheet"] = get_node(path + "Content" + anim + "/PanelSprites/PanelSheet/TextureSheet" + anim)
		anims_data[anim]["highlight"] = get_node(path + "Content" + anim + "/PanelSprites/PanelSheet/TextureSheet" + anim + "/HighlightRect" + anim)
		anims_data[anim]["anim_frame"] = get_node(path + "Content" + anim + "/PanelSprites/PanelAnim/AnimFrame" + anim)
		anims_data[anim]["slider_fps"] = get_node(path + "Controls" + anim + "/SliderFPS" + anim)
		anims_data[anim]["slider_fps"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["lbl_fps"] = get_node(path + "Controls" + anim + "/LblFPS" + anim)
		anims_data[anim]["lbl_dims"] = get_node(path + "InfoBar" + anim + "/LblDims" + anim)
		anims_data[anim]["lbl_frame"] = get_node(path + "InfoBar" + anim + "/LblFrame" + anim)
		anims_data[anim]["lbl_count"] = get_node(path + "InfoBar" + anim + "/LblCount" + anim)
		anims_data[anim]["lbl_current"] = get_node(path + "InfoBar" + anim + "/LblCurrent" + anim)
		anims_data[anim]["lbl_advice"] = get_node(path + "LblAdvice" + anim)
		
		anims_data[anim]["btn_upload"].pressed.connect(_on_btn_upload_pressed.bind(anim))
		anims_data[anim]["btn_flip"].pressed.connect(_on_btn_flip_pressed.bind(anim))
		anims_data[anim]["slider_fps"].value_changed.connect(_on_fps_changed.bind(anim))
		
		anims_data[anim]["highlight"].visible = false
		anims_data[anim]["lbl_advice"].visible = false

	btn_test.pressed.connect(_on_btn_test_pressed)
	btn_export.pressed.connect(_on_btn_export_pressed)
	btn_export.focus_mode = Control.FOCUS_NONE
	btn_import.pressed.connect(_on_btn_import_pressed)
	btn_import.focus_mode = Control.FOCUS_NONE

	# ── Parallax tab nodes ────────────────────────────────────
	btn_add_layer.pressed.connect(_add_parallax_layer)
	layer_template.visible = false
	_add_parallax_layer() # Por defecto una capa


	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(_on_file_received)
		_js_zip_callback = JavaScriptBridge.create_callback(_on_zip_received)
	else:
		_load_editor_test("Idle")

func _load_editor_test(anim: String) -> void:
	var test_path := "res://spritesheet1.png"
	if ResourceLoader.exists(test_path):
		var img := Image.load_from_file(test_path)
		if img:
			_process_image(img, anim)
			return
	_show_advice(anim, "[Editor] Pulsa 'Cargar' para cargar.
Pon un spritesheet en res://spritesheet1.png")

func _on_btn_upload_pressed(anim: String) -> void:
	_upload_mode = "anim"
	_current_upload_anim = anim
	if OS.has_feature("web"):
		_open_web_file_picker()
	else:
		_load_editor_test(anim)

func _add_parallax_layer() -> void:
	_parallax_counter += 1
	var id = _parallax_counter
	var row = layer_template.duplicate()
	row.visible = true
	layers_list.add_child(row)
	
	var btn_up: Button = row.get_node("BtnUploadLayer")
	btn_up.text = "📂 Capa " + str(id)
	btn_up.pressed.connect(_on_btn_parallax_upload.bind(id))
	
	var slider: HSlider = row.get_node("VBoxSlider/SliderDistanceLayer")
	slider.value = 0.5
	slider.value_changed.connect(_on_parallax_dist_changed.bind(id))
	
	var lbl_dist: Label = row.get_node("VBoxSlider/LblDistanceLayer")
	lbl_dist.text = "Distancia: 0.50"
	
	var slider_off: VSlider = row.get_node("VBoxOffset/SliderOffsetLayer")
	slider_off.value = 0.0
	slider_off.value_changed.connect(_on_parallax_offset_changed.bind(id))
	
	var preview_tex: TextureRect = row.get_node("PanelPreviewLayer/PreviewLayer")
	var btn_rm: Button = row.get_node("BtnRemoveLayer")
	btn_rm.pressed.connect(_remove_parallax_layer.bind(id))
	
	# Create scrolling preview inside the PreviewRoot
	var scroll_preview1 = TextureRect.new()
	scroll_preview1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scroll_preview1.stretch_mode = TextureRect.STRETCH_TILE
	preview_root.add_child(scroll_preview1)
	
	parallax_data[id] = {
		"distance": 0.5,
		"y_offset": 0.0,
		"img": null,
		"row": row,
		"slider": slider,
		"lbl_dist": lbl_dist,
		"preview": preview_tex,
		"scroll_rect": scroll_preview1
	}
	_update_scroll_preview_order()

func _remove_parallax_layer(id: int) -> void:
	var d = parallax_data[id]
	d["row"].queue_free()
	d["scroll_rect"].queue_free()
	parallax_data.erase(id)

func _update_scroll_preview_order() -> void:
	# Ordena los hijos en preview_root basado en distance (mayor distancia = fondo = primer hijo)
	var keys = parallax_data.keys()
	keys.sort_custom(func(a, b): return parallax_data[a]["distance"] > parallax_data[b]["distance"])
	for i in range(keys.size()):
		var id = keys[i]
		parallax_data[id]["scroll_rect"].move_to_front()

func _on_btn_parallax_upload(layer: int) -> void:
	_upload_mode = "parallax"
	_current_parallax_layer = layer
	if OS.has_feature("web"):
		_open_web_file_picker()
	else:
		var fd = FileDialog.new()
		fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		fd.filters = ["*.png ; PNG", "*.jpg ; JPG", "*.jpeg ; JPEG"]
		add_child(fd)
		fd.popup_centered(Vector2(800, 600))
		fd.file_selected.connect(func(path: String):
			var img = Image.load_from_file(path)
			if img:
				_apply_parallax_image(img, _current_parallax_layer)
			fd.queue_free()
		)

func _on_parallax_dist_changed(value: float, layer: int) -> void:
	parallax_data[layer]["distance"] = value
	parallax_data[layer]["lbl_dist"].text = "Distancia: %.2f" % value
	_update_scroll_preview_order()

func _on_parallax_offset_changed(value: float, layer: int) -> void:
	parallax_data[layer]["y_offset"] = value

func _process_parallax_image(buffer: PackedByteArray, layer: int) -> void:
	var img = Image.new()
	if img.load_png_from_buffer(buffer) != OK:
		if img.load_jpg_from_buffer(buffer) != OK:
			return
	_apply_parallax_image(img, layer)

func _apply_parallax_image(img: Image, layer: int) -> void:
	if not parallax_data.has(layer): return
	parallax_data[layer]["img"] = img
	var tex = ImageTexture.create_from_image(img)
	parallax_data[layer]["preview"].texture = tex
	parallax_data[layer]["scroll_rect"].texture = tex


func _on_btn_flip_pressed(anim: String) -> void:
	var data = anims_data[anim]
	if data["img"] == null or data["frames"] == 0:
		return
	var img: Image = data["img"]
	var f_size: int = data["size"]
	var num_f: int = data["frames"]
	var flipped: Image = img.duplicate()
	flipped.fill(Color(0, 0, 0, 0))
	for i in range(num_f):
		var region = img.get_region(Rect2(i * f_size, 0, f_size, img.get_height()))
		region.flip_x()
		flipped.blit_rect(region, Rect2(0, 0, f_size, img.get_height()), Vector2(i * f_size, 0))
	_process_image(flipped, anim)

func _on_btn_test_pressed() -> void:
	margin_main.visible = false
	var level_scene = preload("res://level_1.tscn")
	var level = level_scene.instantiate()
	
	# Extract pure structured data for level setup (Godot Arrays, etc)
	var anim_pack = {}
	for anim in anims_data.keys():
		if anims_data[anim]["frames"] > 0:
			anim_pack[anim] = {
				"textures": anims_data[anim]["textures"],
				"fps": anims_data[anim]["fps"],
				"frames": anims_data[anim]["frames"]
			}
	
	# Build parallax pack (only layers with an image loaded)
	var parallax_pack = {}
	for i in parallax_data.keys():
		if parallax_data[i]["img"] != null:
			parallax_pack[i] = {
				"texture": ImageTexture.create_from_image(parallax_data[i]["img"]),
				"speed": 1.0 - parallax_data[i]["distance"],
				"y_offset": parallax_data[i]["y_offset"]
			}

	# If nothing loaded, level handles it or uses defaults
	level.setup(anim_pack, parallax_pack)
	add_child(level)
	level.tree_exited.connect(_on_level_exited)

func _on_level_exited() -> void:
	margin_main.visible = true

func _open_web_file_picker() -> void:
	var js := """
	(function() {
		var input = document.createElement('input');
		input.type  = 'file';
		input.accept = 'image/png,image/jpeg';
		input.onchange = function(e) {
			var file   = e.target.files[0];
			var reader = new FileReader();
			reader.onload = function(ev) {
				window._godot_file_cb(new Uint8Array(ev.target.result));
			};
			reader.readAsArrayBuffer(file);
		};
		input.click();
	})();
	"""
	JavaScriptBridge.get_interface("window")["_godot_file_cb"] = _js_callback
	JavaScriptBridge.eval(js)

func _on_file_received(args: Array) -> void:
	var buffer := JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])

	if _upload_mode == "parallax":
		_upload_mode = "anim"
		_process_parallax_image(buffer, _current_parallax_layer)
		return

	var img := Image.new()
	var err := img.load_png_from_buffer(buffer)
	if err != OK:
		err = img.load_jpg_from_buffer(buffer)

	if err == OK:
		_process_image(img, _current_upload_anim)
	else:
		_show_advice(_current_upload_anim, "❌ No se pudo cargar la imagen. Asegúrate de que es un PNG o JPG válido.")

func _process_image(img: Image, anim: String) -> void:
	var data = anims_data[anim]
	data["img"] = img
	data["animating"] = false
	data["textures"] = []
	btn_test.disabled = false

	var w := img.get_width()
	var h := img.get_height()

	var f_size = h
	var num_f = int(w / f_size) if f_size > 0 else 1
	if num_f == 0:
		f_size = w
		num_f = 1
	
	data["size"] = f_size
	data["frames"] = num_f
	data["current"] = 0

	data["lbl_advice"].visible = false
	if h > w:
		_show_advice(anim, "💡 Tu imagen es más alta que ancha. Los spritesheets van en horizontal.")
	elif num_f == 1:
		_show_advice(anim, "💡 Solo 1 frame detectado. Para animar, dibuja varios frames en horizontal.")
	elif w % h != 0:
		_show_advice(anim, "⚠ El ancho (%d px) no es múltiplo exacto de la altura (%d px)." % [w, h])

	data["lbl_dims"].text = "Imagen: %d×%d px" % [w, h]
	data["lbl_frame"].text = "Frame: %d×%d px" % [f_size, f_size]
	data["lbl_count"].text = "Nº Frames: %d" % num_f
	data["lbl_current"].text = "Actual: 1/%d" % num_f

	var sheet_tex = ImageTexture.create_from_image(img)
	data["texture_sheet"].texture = sheet_tex

	var arr: Array[ImageTexture] = []
	for i in range(num_f):
		var region := Rect2(i * f_size, 0, f_size, f_size)
		var frame_img := img.get_region(region)
		arr.append(ImageTexture.create_from_image(frame_img))
	
	data["textures"] = arr
	data["anim_frame"].texture = arr[0]

	data["highlight"].visible = true
	_update_highlight(anim)

	data["time_accum"] = 0.0
	data["animating"] = true

func _process(delta: float) -> void:
	for anim in anims_data.keys():
		var data = anims_data[anim]
		if not data["animating"] or data["frames"] == 0:
			continue

		data["time_accum"] += delta
		if data["time_accum"] >= 1.0 / data["fps"]:
			data["time_accum"] = 0.0
			data["current"] = (data["current"] + 1) % data["frames"]

			data["anim_frame"].texture = data["textures"][data["current"]]
			data["lbl_current"].text = "Actual: %d/%d" % [data["current"] + 1, data["frames"]]
			_update_highlight(anim)

	# Scroll Parallax Preview
	if MarginContainer and parallax_data.size() > 0:
		var preview_w = preview_root.size.x
		var preview_h = preview_root.size.y
		for key in parallax_data.keys():
			var d = parallax_data[key]
			if d.has("scroll_rect") and d["scroll_rect"] != null and is_instance_valid(d["scroll_rect"]):
				var speed = 1.0 - d["distance"]
				var move_px = speed * 100.0 * delta
				var r: TextureRect = d["scroll_rect"]
				if r.texture:
					var tw = float(r.texture.get_width())
					var th = float(r.texture.get_height())
					if tw > 0 and th > 0:
						var preview_scale = preview_h / th
						var sw = tw * preview_scale
						
						# Set unscaled internal size large enough to tile seamlessly
						r.size = Vector2((preview_w / preview_scale) + tw, th)
						r.scale = Vector2(preview_scale, preview_scale)
						
						var current_x = r.position.x
						current_x -= move_px
						if current_x <= -sw:
							current_x += sw
						
						r.position.x = current_x
						
						# Mapear los +-500 píxeles de offset del nivel inversamente al UI
						r.position.y = -d.get("y_offset", 0.0) * (preview_h / 648.0)

func _update_highlight(anim: String) -> void:
	var data = anims_data[anim]
	if data["texture_sheet"].texture == null or data["size"] == 0:
		return
		
	var tex_size = data["texture_sheet"].texture.get_size()
	var rect_size = data["texture_sheet"].size
	
	if tex_size.x == 0 or tex_size.y == 0:
		return
		
	var scale_factor = min(rect_size.x / tex_size.x, rect_size.y / tex_size.y)
	var drawn_size = tex_size * scale_factor
	var offset = (rect_size - drawn_size) / 2.0
	
	var fw_scaled = data["size"] * scale_factor

	data["highlight"].position = Vector2(offset.x + data["current"] * fw_scaled, offset.y)
	data["highlight"].size = Vector2(fw_scaled, drawn_size.y)

func _on_fps_changed(value: float, anim: String) -> void:
	anims_data[anim]["fps"] = value
	anims_data[anim]["lbl_fps"].text = "FPS: %d" % int(value)

func _show_advice(anim: String, msg: String) -> void:
	anims_data[anim]["lbl_advice"].text = msg
	anims_data[anim]["lbl_advice"].visible = true

# ─── ZIP EXPORT ───────────────────────────────────────────────
func _on_btn_export_pressed() -> void:
	# Build JSON config
	var config := {}
	for anim in anims_data.keys():
		var d = anims_data[anim]
		if d["img"] != null:
			config[anim] = { "fps": d["fps"], "frames": d["frames"], "size": d["size"] }

	# Add parallax config
	var px_config = {}
	for i in parallax_data.keys():
		if parallax_data[i]["img"] != null:
			px_config[str(i)] = {
				"distance": parallax_data[i]["distance"],
				"y_offset": parallax_data[i]["y_offset"]
			}
	if not px_config.is_empty():
		config["parallax"] = px_config
	
	if config.is_empty():
		push_warning("ZIP export: no hay spritesheets cargados.")
		return

	var json_bytes := JSON.stringify(config, "\t").to_utf8_buffer()

	var zip_path := "user://proyecto_export.zip"
	var zipper := ZIPPacker.new()
	if zipper.open(zip_path) != OK:
		push_error("No se pudo crear el ZIP en user://")
		return

	# Add each PNG
	for anim in anims_data.keys():
		var d = anims_data[anim]
		if d["img"] != null:
			var png_bytes: PackedByteArray = d["img"].save_png_to_buffer()
			zipper.start_file(anim + ".png")
			zipper.write_file(png_bytes)
			zipper.close_file()

	# Add parallax PNGs
	for i in parallax_data.keys():
		if parallax_data[i]["img"] != null:
			var png_bytes: PackedByteArray = parallax_data[i]["img"].save_png_to_buffer()
			zipper.start_file("parallax_%d.png" % i)
			zipper.write_file(png_bytes)
			zipper.close_file()

	# Add config.json
	zipper.start_file("config.json")
	zipper.write_file(json_bytes)
	zipper.close_file()
	zipper.close()

	# Read back the ZIP bytes and trigger browser download
	var zip_bytes := FileAccess.get_file_as_bytes(zip_path)
	if zip_bytes.is_empty():
		push_error("ZIP generado está vacío.")
		return

	var now := Time.get_datetime_dict_from_system()
	var filename := "%04d-%02d-%02d-%02d-%02d-JUEGO.zip" % [
		now["year"], now["month"], now["day"], now["hour"], now["minute"]
	]

	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(zip_bytes, filename)
	else:
		var desktop := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
		var dest := desktop + "/" + filename
		var f := FileAccess.open(dest, FileAccess.WRITE)
		if f:
			f.store_buffer(zip_bytes)
			f.close()
			print("ZIP guardado en: ", dest)

# ─── ZIP IMPORT ───────────────────────────────────────────────
func _on_btn_import_pressed() -> void:
	if OS.has_feature("web"):
		_open_web_zip_picker()
	else:
		print("[Editor] Importación ZIP solo disponible en web.")

func _open_web_zip_picker() -> void:
	var js := """
	(function() {
		var input = document.createElement('input');
		input.type  = 'file';
		input.accept = '.zip,application/zip';
		input.onchange = function(e) {
			var file   = e.target.files[0];
			var reader = new FileReader();
			reader.onload = function(ev) {
				window._godot_zip_cb(new Uint8Array(ev.target.result));
			};
			reader.readAsArrayBuffer(file);
		};
		input.click();
	})();
	"""
	JavaScriptBridge.get_interface("window")["_godot_zip_cb"] = _js_zip_callback
	JavaScriptBridge.eval(js)

func _on_zip_received(args: Array) -> void:
	var buffer := JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])
	
	# Save temporarily so ZIPReader can open it from path
	var tmp_path := "user://proyecto_import.zip"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if not f:
		push_error("No se pudo escribir el ZIP temporal.")
		return
	f.store_buffer(buffer)
	f.close()
	
	var reader := ZIPReader.new()
	if reader.open(tmp_path) != OK:
		push_error("No se pudo abrir el ZIP importado.")
		return
	
	# Read config.json first
	var json_txt := reader.read_file("config.json").get_string_from_utf8()
	var config = JSON.parse_string(json_txt)
	if config == null:
		push_error("config.json inválido o no encontrado en el ZIP.")
		reader.close()
		return
	
	# Restore each animation
	for anim in config.keys():
		if anim == "parallax":
			continue
		if not anims_data.has(anim):
			continue
		var cfg = config[anim]
		var png_bytes := reader.read_file(anim + ".png")
		if png_bytes.is_empty():
			continue
		var img := Image.new()
		if img.load_png_from_buffer(png_bytes) == OK:
			_process_image(img, anim)
			# Restore FPS after _process_image resets it
			var fps_val: float = float(cfg["fps"])
			anims_data[anim]["fps"] = fps_val
			anims_data[anim]["slider_fps"].value = fps_val
			anims_data[anim]["lbl_fps"].text = "FPS: %d" % int(fps_val)

	# Restore parallax layers
	if config.has("parallax"):
		var px = config["parallax"]
		for key in px.keys():
			var i = int(key)
			var png_bytes := reader.read_file("parallax_%d.png" % i)
			if png_bytes.is_empty(): continue
			var img := Image.new()
			if img.load_png_from_buffer(png_bytes) == OK:
				_add_parallax_layer()
				var new_id = _parallax_counter
				_apply_parallax_image(img, new_id)
				var dist: float
				if px[key].has("distance"):
					dist = float(px[key]["distance"])
				elif px[key].has("speed"):
					dist = 1.0 - float(px[key]["speed"]) # Retrocompatibilidad
				else:
					dist = 0.5
				parallax_data[new_id]["distance"] = dist
				parallax_data[new_id]["slider"].value = dist
				parallax_data[new_id]["lbl_dist"].text = "Distancia: %.2f" % dist
				
				var y_off: float = 0.0
				if px[key].has("y_offset"):
					y_off = float(px[key]["y_offset"])
				parallax_data[new_id]["y_offset"] = y_off
				var slider_off = parallax_data[new_id]["row"].get_node("VBoxOffset/SliderOffsetLayer")
				slider_off.value = y_off
				if parallax_data[new_id]["scroll_rect"]:
					parallax_data[new_id]["scroll_rect"].position.y = y_off
		_update_scroll_preview_order()
	
	reader.close()
