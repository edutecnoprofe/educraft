extends Control

@onready var btn_test: Button = $MarginContainer/VBox/TopBar/BtnTest
@onready var margin_main: MarginContainer = $MarginContainer
@onready var lbl_title: Label = $MarginContainer/VBox/TopBar/LblTitle

var _js_callback = null
var _current_upload_anim = "Idle"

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
		anims_data[anim]["slider_fps"].value_changed.connect(_on_fps_changed.bind(anim))
		
		anims_data[anim]["highlight"].visible = false
		anims_data[anim]["lbl_advice"].visible = false

	btn_test.pressed.connect(_on_btn_test_pressed)

	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(_on_file_received)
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
	_current_upload_anim = anim
	if OS.has_feature("web"):
		_open_web_file_picker()
	else:
		_load_editor_test(anim)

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
			
	# If nothing loaded, level handles it or uses defaults
	level.setup(anim_pack)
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

func _update_highlight(anim: String) -> void:
	var data = anims_data[anim]
	if data["texture_sheet"].texture == null or data["size"] == 0:
		return
	var tex_w: float = float(data["texture_sheet"].texture.get_width())
	var rect_w: float = data["texture_sheet"].size.x
	var scale_x: float = rect_w / tex_w if tex_w > 0 else 1.0
	var fw_scaled: float = data["size"] * scale_x

	data["highlight"].position = Vector2(data["current"] * fw_scaled, 0.0)
	data["highlight"].size = Vector2(fw_scaled, data["texture_sheet"].size.y)

func _on_fps_changed(value: float, anim: String) -> void:
	anims_data[anim]["fps"] = value
	anims_data[anim]["lbl_fps"].text = "FPS: %d" % int(value)

func _show_advice(anim: String, msg: String) -> void:
	anims_data[anim]["lbl_advice"].text = msg
	anims_data[anim]["lbl_advice"].visible = true
