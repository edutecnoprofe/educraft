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
var _upload_mode = "anim"  # "anim" | "parallax" | "platform"
var _current_parallax_layer = 1
var parallax_data = {}
var _parallax_counter = 0
var parallax_color_top: Color = Color(0,0,0,0)
var parallax_color_bot: Color = Color(0,0,0,0)

# ── Plataformas ───────────────────────────────────────────────
var platform_textures: Dictionary = {}   # id(int) -> {img, tex}
var platform_textures_counter: int = 0
var platform_active_tex_id: int = -1
var platform_grid: Dictionary = {}       # "x,y" -> tex_id (int)
var platform_grid_size := Vector2i(50, 30)
var platform_spawn := Vector2i(10, 10)
var platform_cell_px := 16

# Moving platforms
var moving_plat_img: Image = null
var moving_plat_scale: float = 1.0      # alto de la plataforma móvil en casillas
var _web_boot := false                  # true si el Creator Hub web lanzó el juego
var moving_plat_tex: ImageTexture = null
var moving_platforms: Array = []         # [{pos_a: Vector2i, pos_b: Vector2i}]
var platform_paint_mode: String = "tile" # "tile" | "moving"
var _mp_drag_idx: int = -1
var _mp_dragging_b: bool = false
var _plat_tex_list_vbox: VBoxContainer = null
var _tex_mp_preview: TextureRect = null
var _mp_frame: PanelContainer = null      # marco de la textura móvil (resalta si está activa)

# ── Personaje ─────────────────────────────────────────────────
var player_max_health: int = 3

# ── Objetos (Frutas) ──────────────────────────────────────────
var fruits_data = {}
var fruits_map = {}
var fruits_counter = 0
var paint_mode = "spawn" # "spawn" o id en string de la fruta
var _current_fruit_layer = ""

# ── Icons de tabs (se colorean en runtime para visibilidad) ───
var _tab_icons_raw: Array[Texture2D] = []

# Atlas coords base-0 (0..2) para el tileset custom 3x3
const P_TL = Vector2i(0, 0)
const P_T  = Vector2i(1, 0)
const P_TR = Vector2i(2, 0)
const P_L  = Vector2i(0, 1)
const P_C  = Vector2i(1, 1)
const P_R  = Vector2i(2, 1)
const P_BL = Vector2i(0, 2)
const P_B  = Vector2i(1, 2)
const P_BR = Vector2i(2, 2)

@onready var layers_list = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/ScrollLayers/LayersList
@onready var layer_template = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/ScrollLayers/LayersList/LayerRowTemplate
@onready var btn_add_layer = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/LeftCol/BtnAddLayer
@onready var preview_root = $MarginContainer/VBox/TabContainer/Fondo/HSplitContainer/RightCol/ParallaxPreview/PreviewRoot

@onready var btn_upload_platform = $MarginContainer/VBox/TabContainer/Plataformas/TopBarPlataformas/BtnUploadPlatform
@onready var btn_clear_platform = $MarginContainer/VBox/TabContainer/Plataformas/TopBarPlataformas/BtnClearMap
@onready var tex_platform_tileset = $MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset/PanelTex/TexTileset
@onready var map_canvas = $MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/ScrollEditor/MapCanvas


@onready var btn_expand_left = $MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls/BtnExpandLeft
@onready var btn_expand_right = $MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls/BtnExpandRight

# ── Nodos de Objetos ──────────────────────────────────────────
@onready var map_canvas_frutas = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/PanelEditor/ScrollEditorFrutas/MapCanvasFrutas
@onready var vbox_fruits = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/LeftCol/ScrollFruits/VBoxFruits
@onready var fruit_row_template = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/LeftCol/ScrollFruits/VBoxFruits/FruitRowTemplate
@onready var btn_add_fruit = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/LeftCol/TopBarObjetos/BtnAddFruit
@onready var btn_clear_fruits = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/LeftCol/TopBarObjetos/BtnClearFruits
@onready var btn_spawn_tool = $MarginContainer/VBox/TabContainer/Objetos/HSplitObjetos/LeftCol/ScrollFruits/VBoxFruits/BtnSpawnTool

# ── Nodos de Música ───────────────────────────────────────────
@onready var music_tab_node = $MarginContainer/VBox/TabContainer/Música

# ── Nodos de Sonidos ──────────────────────────────────────────
@onready var sounds_tab_node = $MarginContainer/VBox/TabContainer/Sonidos

# ── Nodos de Eventos ──────────────────────────────────────────
@onready var eventos_tab_node = $MarginContainer/VBox/TabContainer/Eventos

var anims_data = {
	"Idle": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Walk": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Jump": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 },
	"Crouch": { "textures": [], "fps": 8.0, "frames": 0, "current": 0, "img": null, "animating": false, "time_accum": 0.0, "size": 0 }
}

# ── Coloriza una textura al color dado manteniendo el alpha ───────────────
func _colorize_icon(tex: Texture2D, col: Color) -> ImageTexture:
	var img := tex.get_image().duplicate()
	for y in img.get_height():
		for x in img.get_width():
			var a: float = img.get_pixel(x, y).a
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)

# Actualiza los iconos de los tabs con el color correcto según si están seleccionados
func _update_tab_icon_colors(selected_tab: int) -> void:
	if _tab_icons_raw.is_empty(): return
	var tabs = $MarginContainer/VBox/TabContainer
	# Gris claro = no seleccionado (mismo tono que texto no-focus)
	# Gris oscuro = seleccionado
	var col_normal   := Color(0.45, 0.45, 0.5, 1.0)
	var col_selected := Color(0.12, 0.12, 0.18, 1.0)
	for i in _tab_icons_raw.size():
		var col = col_selected if i == selected_tab else col_normal
		tabs.set_tab_icon(i, _colorize_icon(_tab_icons_raw[i], col))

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
	btn_normal.content_margin_left = 16
	btn_normal.content_margin_right = 16
	theme.set_stylebox("normal", "Button", btn_normal)

	var btn_hover = btn_normal.duplicate()
	btn_hover.bg_color = primary_color.lightened(0.1)
	theme.set_stylebox("hover", "Button", btn_hover)
	
	var btn_pressed = btn_normal.duplicate()
	btn_pressed.bg_color = primary_color.darkened(0.1)
	theme.set_stylebox("pressed", "Button", btn_pressed)

	theme.set_color("font_color", "Button", on_primary)
	theme.set_color("font_color", "Label", text_color)

	# PanelContainer card style (used by animation cards in Personaje tab)
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = card_color
	card_style.corner_radius_top_left = 12
	card_style.corner_radius_top_right = 12
	card_style.corner_radius_bottom_left = 12
	card_style.corner_radius_bottom_right = 12
	card_style.border_width_left = 1
	card_style.border_width_right = 1
	card_style.border_width_top = 1
	card_style.border_width_bottom = 1
	card_style.border_color = outline_color
	card_style.content_margin_left = 12
	card_style.content_margin_right = 12
	card_style.content_margin_top = 10
	card_style.content_margin_bottom = 10
	theme.set_stylebox("panel", "PanelContainer", card_style)

	# Setup background color
	RenderingServer.set_default_clear_color(bg_color)
	
	var icon_title = $MarginContainer/VBox/TopBar/IconTitle
	if icon_title:
		icon_title.self_modulate = text_color

func _ready() -> void:
	_apply_theme()
	btn_test.focus_mode = Control.FOCUS_NONE
	
	_tab_icons_raw = [
		preload("res://Assets/icons/personaje.png"),
		preload("res://Assets/icons/fondo.png"),
		preload("res://Assets/icons/plataformas.png"),
		preload("res://Assets/icons/objeto.png"),
		preload("res://Assets/icons/music.png"),
		preload("res://Assets/icons/sounds.png"),
		preload("res://Assets/icons/jugar.png"),
	]
	var tabs = $MarginContainer/VBox/TabContainer
	for i in _tab_icons_raw.size():
		tabs.set_tab_icon_max_width(i, 20)
	_update_tab_icon_colors(tabs.current_tab)
	tabs.tab_changed.connect(_update_tab_icon_colors)

	for anim in anims_data.keys():
		# New unified Personaje tab: Card{anim}/VBox{anim} hierarchy
		var card_path = "MarginContainer/VBox/TabContainer/Personaje/ScrollPersonaje/AnimGrid/Card" + anim + "/VBox" + anim + "/"
		anims_data[anim]["btn_upload"] = get_node(card_path + "TopBar" + anim + "/BtnUpload" + anim)
		anims_data[anim]["btn_upload"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["btn_flip"] = get_node(card_path + "TopBar" + anim + "/BtnFlip" + anim)
		anims_data[anim]["btn_flip"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["texture_sheet"] = get_node(card_path + "Content" + anim + "/PanelSprites/PanelSheet/TextureSheet" + anim)
		anims_data[anim]["highlight"] = get_node(card_path + "Content" + anim + "/PanelSprites/PanelSheet/TextureSheet" + anim + "/HighlightRect" + anim)
		anims_data[anim]["anim_frame"] = get_node(card_path + "Content" + anim + "/PanelSprites/PanelAnim/AnimFrame" + anim)
		anims_data[anim]["slider_fps"] = get_node(card_path + "Controls" + anim + "/SliderFPS" + anim)
		anims_data[anim]["slider_fps"].focus_mode = Control.FOCUS_NONE
		anims_data[anim]["lbl_fps"] = get_node(card_path + "Controls" + anim + "/LblFPS" + anim)
		anims_data[anim]["lbl_dims"] = get_node(card_path + "InfoBar" + anim + "/LblDims" + anim)
		anims_data[anim]["lbl_frame"] = get_node(card_path + "InfoBar" + anim + "/LblFrame" + anim)
		anims_data[anim]["lbl_count"] = get_node(card_path + "InfoBar" + anim + "/LblCount" + anim)
		anims_data[anim]["lbl_current"] = get_node(card_path + "InfoBar" + anim + "/LblCurrent" + anim)
		anims_data[anim]["lbl_advice"] = get_node(card_path + "LblAdvice" + anim)
		
		anims_data[anim]["btn_upload"].pressed.connect(_on_btn_upload_pressed.bind(anim))
		anims_data[anim]["btn_flip"].pressed.connect(_on_btn_flip_pressed.bind(anim))
		anims_data[anim]["slider_fps"].value_changed.connect(_on_fps_changed.bind(anim))
		
		anims_data[anim]["highlight"].visible = false
		anims_data[anim]["lbl_advice"].visible = false

	# Health config row at the bottom of the Personaje tab
	var personaje_tab = $MarginContainer/VBox/TabContainer/Personaje
	var hbox_health := HBoxContainer.new()
	hbox_health.add_theme_constant_override("separation", 8)
	var lbl_health := Label.new()
	lbl_health.text = "Vida máx.:"
	var le_health := LineEdit.new()
	le_health.text = "3"
	le_health.custom_minimum_size = Vector2(60, 0)
	le_health.expand_to_text_length = false
	le_health.text_changed.connect(func(new_text: String):
		var digits: String = ""
		for c in new_text:
			if c >= "0" and c <= "9":
				digits += c
		if digits != new_text:
			le_health.text = digits
			le_health.caret_column = digits.length()
		player_max_health = max(1, int(digits) if digits != "" else 1)
	)
	hbox_health.add_child(lbl_health)
	hbox_health.add_child(le_health)
	personaje_tab.add_child(hbox_health)

	btn_test.pressed.connect(_on_btn_test_pressed)
	btn_export.pressed.connect(_on_btn_export_pressed)
	btn_export.focus_mode = Control.FOCUS_NONE
	btn_import.pressed.connect(_on_btn_import_pressed)
	btn_import.focus_mode = Control.FOCUS_NONE

	# ── Parallax tab nodes ────────────────────────────────────
	btn_add_layer.pressed.connect(_add_parallax_layer)
	
	var hbox_top = HBoxContainer.new()
	hbox_top.add_theme_constant_override("separation", 8)
	btn_add_layer.get_parent().add_child(hbox_top)
	
	var lbl_top = Label.new()
	lbl_top.text = "Cielo:"
	hbox_top.add_child(lbl_top)
	
	var cp_top = ColorPickerButton.new()
	cp_top.custom_minimum_size = Vector2(32, 32)
	cp_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cp_top.color = parallax_color_top
	var _update_cp_top_style = func(c: Color):
		parallax_color_top = c
		var sb = StyleBoxFlat.new()
		sb.bg_color = c if c.a > 0 else Color(0.2, 0.2, 0.2, 1.0)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		cp_top.add_theme_stylebox_override("normal", sb)
		cp_top.add_theme_stylebox_override("hover", sb)
		cp_top.add_theme_stylebox_override("pressed", sb)
		
	_update_cp_top_style.call(parallax_color_top)
	cp_top.color_changed.connect(_update_cp_top_style)
	
	var p_top = cp_top.get_picker()
	p_top.color_modes_visible = false
	p_top.sliders_visible = false
	p_top.hex_visible = false
	p_top.presets_visible = false
	cp_top.tooltip_text = "Color del relleno superior. Transparente (A=0) = automático."
	hbox_top.add_child(cp_top)
	
	var hbox_bot = HBoxContainer.new()
	hbox_bot.add_theme_constant_override("separation", 8)
	btn_add_layer.get_parent().add_child(hbox_bot)
	
	var lbl_bot = Label.new()
	lbl_bot.text = "Suelo:"
	hbox_bot.add_child(lbl_bot)
	
	var cp_bot = ColorPickerButton.new()
	cp_bot.custom_minimum_size = Vector2(32, 32)
	cp_bot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cp_bot.color = parallax_color_bot
	var _update_cp_bot_style = func(c: Color):
		parallax_color_bot = c
		var sb = StyleBoxFlat.new()
		sb.bg_color = c if c.a > 0 else Color(0.2, 0.2, 0.2, 1.0)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		cp_bot.add_theme_stylebox_override("normal", sb)
		cp_bot.add_theme_stylebox_override("hover", sb)
		cp_bot.add_theme_stylebox_override("pressed", sb)
		
	_update_cp_bot_style.call(parallax_color_bot)
	cp_bot.color_changed.connect(_update_cp_bot_style)
	
	var p_bot = cp_bot.get_picker()
	p_bot.color_modes_visible = false
	p_bot.sliders_visible = false
	p_bot.hex_visible = false
	p_bot.presets_visible = false
	cp_bot.tooltip_text = "Color del relleno inferior. Transparente (A=0) = automático."
	hbox_bot.add_child(cp_bot)

	layer_template.visible = false

	# ── Plataformas tab nodes ─────────────────────────────────

	var img_pm_clear = preload("res://Assets/icons/borrar_todas.png").get_image().duplicate()
	img_pm_clear.resize(28, 28, Image.INTERPOLATE_BILINEAR)
	btn_clear_platform.icon = _colorize_icon(ImageTexture.create_from_image(img_pm_clear), Color(1, 0.4, 0.4, 1))
	btn_clear_platform.expand_icon = false

	btn_upload_platform.text = " + Textura"
	btn_upload_platform.pressed.connect(func():
		_upload_mode = "platform"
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
					_add_platform_texture(img)
				fd.queue_free()
			)
	)
	btn_clear_platform.pressed.connect(func():
		platform_grid.clear()
		moving_platforms.clear()
		map_canvas.queue_redraw()
	)
	map_canvas.gui_input.connect(_on_map_gui_input)
	map_canvas.draw.connect(_on_map_draw)
	map_canvas.custom_minimum_size = Vector2(platform_grid_size.x * platform_cell_px, platform_grid_size.y * platform_cell_px)

	# Texture list in PanelTileset
	var panel_tileset = $MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset
	panel_tileset.get_node("LblTileset").text = "Texturas Estáticas"

	var scroll_tex = ScrollContainer.new()
	scroll_tex.custom_minimum_size = Vector2(0, 90)
	scroll_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plat_tex_list_vbox = VBoxContainer.new()
	_plat_tex_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_tex.add_child(_plat_tex_list_vbox)
	panel_tileset.add_child(scroll_tex)
	panel_tileset.move_child(scroll_tex, 1)  # after LblTileset

	var lbl_mp = Label.new()
	lbl_mp.text = "Textura Móvil:"
	lbl_mp.add_theme_font_size_override("font_size", 12)
	panel_tileset.add_child(lbl_mp)

	_tex_mp_preview = TextureRect.new()
	_tex_mp_preview.custom_minimum_size = Vector2(80, 24)
	_tex_mp_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_mp_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_mp_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_tex_mp_preview.tooltip_text = "Pulsa para pintar plataformas móviles"
	_tex_mp_preview.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			platform_paint_mode = "moving"
			_update_platform_selection_ui()
	)
	_mp_frame = PanelContainer.new()
	_mp_frame.add_child(_tex_mp_preview)
	panel_tileset.add_child(_mp_frame)
	_update_platform_selection_ui()

	# Moving platform texture upload bar
	var plataformas_vbox = $MarginContainer/VBox/TabContainer/Plataformas
	var mode_bar = HBoxContainer.new()
	mode_bar.add_theme_constant_override("separation", 8)
	plataformas_vbox.add_child(mode_bar)
	plataformas_vbox.move_child(mode_bar, 3)  # after TopBarPlataformas

	var btn_upload_moving = Button.new()
	btn_upload_moving.text = "+ Textura movil"
	btn_upload_moving.focus_mode = Control.FOCUS_NONE

	mode_bar.add_child(btn_upload_moving)

	btn_upload_moving.pressed.connect(func():
		_upload_mode = "platform_moving"
		if OS.has_feature("web"):
			_open_web_file_picker()
		else:
			var fd2 = FileDialog.new()
			fd2.file_mode = FileDialog.FILE_MODE_OPEN_FILE
			fd2.filters = ["*.png ; PNG", "*.jpg ; JPG", "*.jpeg ; JPEG"]
			add_child(fd2)
			fd2.popup_centered(Vector2(800, 600))
			fd2.file_selected.connect(func(path2: String):
				var img2 = Image.load_from_file(path2)
				if img2:
					moving_plat_img = img2
					moving_plat_tex = ImageTexture.create_from_image(img2)
					if _tex_mp_preview:
						_tex_mp_preview.texture = moving_plat_tex
					platform_paint_mode = "moving"
					_update_platform_selection_ui()
				fd2.queue_free()
			)
	)

	var img_left = preload("res://Assets/icons/izquierda.png").get_image().duplicate()
	img_left.resize(28, 28, Image.INTERPOLATE_BILINEAR)
	btn_expand_left.icon = _colorize_icon(ImageTexture.create_from_image(img_left), Color.WHITE)
	btn_expand_left.expand_icon = false

	var img_right = preload("res://Assets/icons/derecha.png").get_image().duplicate()
	img_right.resize(28, 28, Image.INTERPOLATE_BILINEAR)
	btn_expand_right.icon = _colorize_icon(ImageTexture.create_from_image(img_right), Color.WHITE)
	btn_expand_right.expand_icon = false

	btn_expand_right.pressed.connect(func(): platform_grid_size.x += 10; _update_canvas_size())
	btn_expand_left.pressed.connect(func():
		platform_grid_size.x += 10
		var n_grid = {}
		for k in platform_grid.keys():
			var parts = k.split(",")
			n_grid["%d,%d" % [int(parts[0]) + 10, int(parts[1])]] = platform_grid[k]
		platform_grid = n_grid
		platform_spawn.x += 10
		_update_canvas_size()
	)


	# ── Objetos tab nodes ─────────────────────────────────────
	fruit_row_template.visible = false
	btn_add_fruit.text = " Añadir Objeto"
	var img_add = preload("res://Assets/icons/objeto.png").get_image().duplicate()
	img_add.resize(28, 28, Image.INTERPOLATE_BILINEAR)
	btn_add_fruit.icon = _colorize_icon(ImageTexture.create_from_image(img_add), Color.WHITE)
	btn_add_fruit.expand_icon = false
	
	var img_clr = preload("res://Assets/icons/borrar_todas.png").get_image().duplicate()
	img_clr.resize(28, 28, Image.INTERPOLATE_BILINEAR)
	btn_clear_fruits.icon = _colorize_icon(ImageTexture.create_from_image(img_clr), Color(1, 0.4, 0.4, 1))
	btn_clear_fruits.expand_icon = false
	btn_add_fruit.pressed.connect(_add_fruit_and_pick)
	btn_clear_fruits.pressed.connect(func():
		fruits_map.clear()
		map_canvas_frutas.queue_redraw()
	)
	
	btn_spawn_tool.pressed.connect(func():
		if btn_spawn_tool.button_pressed:
			paint_mode = "spawn"
			_unpress_all_fruit_buttons()
			_highlight_active_tool()
		else:
			btn_spawn_tool.button_pressed = true
	)
	_highlight_active_tool() # Highlight inicial
	
	map_canvas_frutas.gui_input.connect(_on_map_frutas_gui_input)
	map_canvas_frutas.draw.connect(_on_map_frutas_draw)
	map_canvas_frutas.custom_minimum_size = Vector2(platform_grid_size.x * platform_cell_px, platform_grid_size.y * platform_cell_px)

	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(_on_file_received)
		_js_zip_callback = JavaScriptBridge.create_callback(_on_zip_received)
		_boot_from_web()   # si la web dejó un proyecto, cárgalo y juega directamente
	else:
		_load_editor_test("Idle")

# Arranque directo desde la web: lee el ZIP (base64) que dejó el Creator Hub en
# sessionStorage, lo importa y lanza el nivel sin pasar por la UI de configuración.
func _boot_from_web() -> void:
	var b64 := str(JavaScriptBridge.eval("window.sessionStorage.getItem('educraft_zip_b64') || ''"))
	if b64 == "":
		return
	var bytes := Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		return
	# Evita recargar el mismo proyecto si se reinicia el nivel
	JavaScriptBridge.eval("window.sessionStorage.removeItem('educraft_zip_b64')")
	_web_boot = true
	_import_zip_from_bytes(bytes)
	_on_btn_test_pressed()
	# Si en la web había una placa conectada, el juego se conecta solo a ese mismo puerto
	var placa := str(JavaScriptBridge.eval("window.sessionStorage.getItem('educraft_placa_auto') || ''"))
	if placa != "" and eventos_tab_node:
		eventos_tab_node.call_deferred("auto_conectar", placa)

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
	btn_up.text = " Capa " + str(id)
	btn_up.icon = preload("res://Assets/icons/cargar2.png")
	btn_up.expand_icon = true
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

	# Checkboxes Rep.H / Rep.V
	var vbox_chk := VBoxContainer.new()
	var chk_h := CheckBox.new()
	chk_h.text = "Rep. H"
	chk_h.button_pressed = true
	var chk_v := CheckBox.new()
	chk_v.text = "Rep. V"
	chk_v.button_pressed = false
	vbox_chk.add_child(chk_h)
	vbox_chk.add_child(chk_v)
	row.add_child(vbox_chk)

	# Size slider (vertical)
	var vbox_size := VBoxContainer.new()
	var lbl_size_top := Label.new()
	lbl_size_top.text = "Tam."
	var slider_size := VSlider.new()
	slider_size.min_value = 0.2
	slider_size.max_value = 3.0
	slider_size.value = 1.0
	slider_size.step = 0.05
	slider_size.custom_minimum_size = Vector2(30, 70)
	var lbl_size_val := Label.new()
	lbl_size_val.text = "1.00"
	vbox_size.add_child(lbl_size_top)
	vbox_size.add_child(slider_size)
	vbox_size.add_child(lbl_size_val)
	row.add_child(vbox_size)

	# Keep remove button at the end
	row.move_child(btn_rm, row.get_child_count() - 1)

	chk_h.toggled.connect(_on_parallax_repeat_h_changed.bind(id))
	chk_v.toggled.connect(_on_parallax_repeat_v_changed.bind(id))
	slider_size.value_changed.connect(_on_parallax_size_changed.bind(id))

	# Create scrolling preview inside the PreviewRoot
	var scroll_preview1 = TextureRect.new()
	scroll_preview1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scroll_preview1.stretch_mode = TextureRect.STRETCH_TILE
	preview_root.add_child(scroll_preview1)

	parallax_data[id] = {
		"distance": 0.5,
		"y_offset": 0.0,
		"repeat_h": true,
		"repeat_v": false,
		"size_scale": 1.0,
		"img": null,
		"row": row,
		"slider": slider,
		"lbl_dist": lbl_dist,
		"preview": preview_tex,
		"scroll_rect": scroll_preview1,
		"chk_h": chk_h,
		"chk_v": chk_v,
		"slider_size": slider_size,
		"lbl_size_val": lbl_size_val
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

func _on_parallax_repeat_h_changed(value: bool, layer: int) -> void:
	parallax_data[layer]["repeat_h"] = value

func _on_parallax_repeat_v_changed(value: bool, layer: int) -> void:
	parallax_data[layer]["repeat_v"] = value

func _on_parallax_size_changed(value: float, layer: int) -> void:
	parallax_data[layer]["size_scale"] = value
	if parallax_data[layer].has("lbl_size_val"):
		parallax_data[layer]["lbl_size_val"].text = "%.2f" % value

func _process_parallax_image(buffer: PackedByteArray, layer: int) -> void:
	var img = Image.new()
	if img.load_png_from_buffer(buffer) != OK:
		if img.load_jpg_from_buffer(buffer) != OK:
			return
	_apply_parallax_image(img, layer)

func _apply_parallax_image(img: Image, layer: int) -> void:
	if not parallax_data.has(layer): return
	var w = img.get_width()
	var h = img.get_height()
	var final_img = img
	# Sprites muy anchos (ratio > 4:3) se incrustan centrados en un canvas 4:3 transparente
	# para evitar que el preview los muestre a escala enorme
	if h > 0 and float(w) / float(h) > 4.0 / 3.0:
		var new_h := int(ceil(float(w) * 3.0 / 4.0))
		var canvas := Image.create(w, new_h, true, Image.FORMAT_RGBA8)
		canvas.fill(Color(0.0, 0.0, 0.0, 0.0))
		canvas.blit_rect(img, Rect2(0, 0, w, h), Vector2i(0, (new_h - h) / 2))
		final_img = canvas
	parallax_data[layer]["img"] = final_img
	var tex = ImageTexture.create_from_image(final_img)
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
	Events.test_level_pressed.emit()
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
				"y_offset": parallax_data[i]["y_offset"],
				"repeat_h": parallax_data[i].get("repeat_h", true),
				"repeat_v": parallax_data[i].get("repeat_v", false),
				"size_scale": parallax_data[i].get("size_scale", 1.0)
			}
			
	# Añadimos config global dentro del dict del parallax bajo una clave string (las num son las capas)
	parallax_pack["_global_colors"] = {
		"top": parallax_color_top,
		"bot": parallax_color_bot
	}

	# Build platform pack
	var p_pack = {}
	var _has_grid = not platform_grid.is_empty()
	var _has_textures = not platform_textures.is_empty()
	var _has_moving = not moving_platforms.is_empty()
	if _has_textures or _has_grid or _has_moving or platform_spawn != Vector2i(10, 10):
		var grid_converted = {}
		for k in platform_grid.keys():
			var parts = k.split(",")
			var tex_id = platform_grid[k]
			grid_converted[k] = {
				"atlas": _get_autotile(int(parts[0]), int(parts[1])),
				"source": tex_id if platform_textures.has(tex_id) else -1
			}
		var textures_imgs = {}
		var first_ts = 16
		if _has_textures:
			var first_key = platform_textures.keys()[0]
			first_ts = platform_textures[first_key]["img"].get_width() / 3
			for tid in platform_textures.keys():
				textures_imgs[int(tid)] = platform_textures[tid]["img"]
		p_pack = {
			"textures": textures_imgs,
			"grid": grid_converted,
			"spawn": platform_spawn,
			"floor_y": platform_grid_size.y - 2,
			"tile_size": first_ts,
			"display_px": 19
		}
		if _has_moving:
			p_pack["moving_platforms"] = moving_platforms.duplicate(true)
			if moving_plat_img != null:
				p_pack["moving_plat_img"] = moving_plat_img
			p_pack["moving_scale"] = moving_plat_scale
		
	# Build fruits pack
	var f_pack = {
		"data": {},
		"grid": fruits_map.duplicate()
	}
	for i in fruits_data.keys():
		if fruits_data[i]["img"] != null:
			f_pack["data"][str(i)] = {
				"texture": fruits_data[i]["tex"],
				"points": fruits_data[i]["points"],
				"is_hazard": fruits_data[i].get("is_hazard", false),
				"damage": fruits_data[i].get("damage", 1),
				"is_healer": fruits_data[i].get("is_healer", false),
				"heal_amount": fruits_data[i].get("heal_amount", 1),
				"fps": fruits_data[i].get("fps", 8.0)
			}

	# If nothing loaded, level handles it or uses defaults
	# Build sounds pack
	var s_pack = {}
	if sounds_tab_node:
		for skey in ["jump", "coin", "damage"]:
			var buf = sounds_tab_node.get_sound_buffer(skey)
			if not buf.is_empty():
				s_pack[skey] = buf

	# Build music pack
	var m_pack = {}
	if music_tab_node:
		m_pack = music_tab_node.get_music_data()

	var player_cfg: Dictionary = {"max_health": player_max_health}
	level.setup(anim_pack, parallax_pack, p_pack, f_pack, s_pack, m_pack, player_cfg)
	add_child(level)
	level.tree_exited.connect(_on_level_exited)

## Carga una imagen de un ZIP aunque no sea PNG (JPG o WebP renombrados a .png).
func _load_img_any(img: Image, bytes: PackedByteArray) -> bool:
	if bytes.is_empty(): return false
	if img.load_png_from_buffer(bytes) == OK: return true
	if img.load_jpg_from_buffer(bytes) == OK: return true
	return img.load_webp_from_buffer(bytes) == OK

## Normaliza un id de objeto ("2", 2, 2.0) a texto entero ("2").
func _fruit_key(v) -> String:
	var t := str(v)
	return str(int(float(t))) if t.is_valid_float() else t

func _on_level_exited() -> void:
	if _web_boot and OS.has_feature("web"):
		# Lanzado desde el Creator Hub: no mostrar el editor antiguo; avisar a la web para que cierre el juego
		# Suelta la placa (para que la web pueda volver a usarla) y avisa a la web
		JavaScriptBridge.eval("""
			Promise.resolve(window.desconectarPlaca && window.placaConectada && window.placaConectada() ? window.desconectarPlaca() : null)
			.finally(function () {
				if (window.parent !== window) window.parent.postMessage({type: 'educraft:exit'}, window.location.origin);
				else if (history.length > 1) history.back();
			});
		""")
		return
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
	elif _upload_mode == "platform":
		_upload_mode = "anim"
		var pimg := Image.new()
		if pimg.load_png_from_buffer(buffer) == OK or pimg.load_jpg_from_buffer(buffer) == OK:
			_add_platform_texture(pimg)
		return
	elif _upload_mode == "platform_moving":
		_upload_mode = "anim"
		var pimg := Image.new()
		if pimg.load_png_from_buffer(buffer) == OK or pimg.load_jpg_from_buffer(buffer) == OK:
			moving_plat_img = pimg
			moving_plat_tex = ImageTexture.create_from_image(pimg)
			if _tex_mp_preview:
				_tex_mp_preview.texture = moving_plat_tex
			platform_paint_mode = "moving"
			_update_platform_selection_ui()
		return
	elif _upload_mode.begins_with("fruit_"):
		var fid = _upload_mode.split("_")[1]
		_upload_mode = "anim"
		var fimg := Image.new()
		if fimg.load_png_from_buffer(buffer) == OK or fimg.load_jpg_from_buffer(buffer) == OK:
			_process_fruit_image(fimg, fid)
			# Auto-seleccionar el objeto recién cargado
			paint_mode = fid
			_unpress_all_fruit_buttons()
			if fruits_data.has(fid):
				fruits_data[fid]["row"].get_node("BtnSelectFruit").button_pressed = true
			_highlight_active_tool()
		return

	var img := Image.new()
	var err := img.load_png_from_buffer(buffer)
	if err != OK:
		err = img.load_jpg_from_buffer(buffer)

	if err == OK:
		_process_image(img, _current_upload_anim)
	else:
		_show_advice(_current_upload_anim, "❌ No se pudo cargar la imagen. Asegúrate de que es un PNG o JPG válido.")

func _update_canvas_size():
	map_canvas.custom_minimum_size = Vector2(platform_grid_size.x * platform_cell_px, platform_grid_size.y * platform_cell_px)
	map_canvas_frutas.custom_minimum_size = Vector2(platform_grid_size.x * platform_cell_px, platform_grid_size.y * platform_cell_px)
	map_canvas.queue_redraw()
	map_canvas_frutas.queue_redraw()

func _add_platform_texture(img: Image) -> void:
	platform_textures_counter += 1
	var id = platform_textures_counter
	var tex = ImageTexture.create_from_image(img)
	platform_textures[id] = {"img": img, "tex": tex}
	_create_platform_tex_row(id)
	_select_platform_texture(id)

func _select_platform_texture(id: int) -> void:
	platform_active_tex_id = id
	if platform_textures.has(id):
		tex_platform_tileset.texture = platform_textures[id]["tex"]
	_update_platform_selection_ui()

## Resalta qué se está pintando: una textura estática ("En uso") o la plataforma móvil.
func _update_platform_selection_ui() -> void:
	var primary := Color("#005da4")
	var accent := Color("#06a77d")
	if _plat_tex_list_vbox:
		for row in _plat_tex_list_vbox.get_children():
			if not row.has_meta("tex_id"): continue
			# El botón está anidado (row > vbox_info > hbox_btns > BtnSel)
			var btn_s: Button = row.find_child("BtnSel", true, false)
			if btn_s == null: continue
			var activo: bool = platform_paint_mode == "tile" and int(row.get_meta("tex_id")) == platform_active_tex_id
			btn_s.set_pressed_no_signal(activo)
			btn_s.text = "En uso" if activo else "Usar"
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(24)
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
			var fc: Color = Color.WHITE if activo else primary
			if activo:
				sb.bg_color = accent
			else:
				sb.bg_color = Color.WHITE
				sb.set_border_width_all(2)
				sb.border_color = primary
			for fname in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
				btn_s.add_theme_color_override(fname, fc)
			for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				btn_s.add_theme_stylebox_override(st, sb)
	if _mp_frame:
		var fr := StyleBoxFlat.new()
		fr.set_corner_radius_all(8)
		fr.set_content_margin_all(4)
		fr.set_border_width_all(3)
		if platform_paint_mode == "moving":
			fr.bg_color = Color(accent, 0.15)
			fr.border_color = accent
		else:
			fr.bg_color = Color(1, 1, 1)
			fr.border_color = Color("#d0d8ee")
		_mp_frame.add_theme_stylebox_override("panel", fr)

func _remove_platform_texture(id: int) -> void:
	platform_textures.erase(id)
	var to_erase: Array = []
	for k in platform_grid.keys():
		if platform_grid[k] == id:
			to_erase.append(k)
	for k in to_erase:
		platform_grid.erase(k)
	if platform_active_tex_id == id:
		if not platform_textures.is_empty():
			_select_platform_texture(platform_textures.keys()[0])
		else:
			platform_active_tex_id = -1
			tex_platform_tileset.texture = null
	map_canvas.queue_redraw()

func _create_platform_tex_row(id: int) -> void:
	if _plat_tex_list_vbox == null: return
	var row = HBoxContainer.new()
	row.name = "TexRow_%d" % id
	row.set_meta("tex_id", id)
	row.add_theme_constant_override("separation", 4)

	var thumb = TextureRect.new()
	thumb.texture = platform_textures[id]["tex"]
	thumb.custom_minimum_size = Vector2(40, 40)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(thumb)

	var vbox_info = VBoxContainer.new()
	vbox_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var img = platform_textures[id]["img"]
	var lbl = Label.new()
	lbl.text = "%dx%d" % [img.get_width(), img.get_height()]
	lbl.add_theme_font_size_override("font_size", 11)
	vbox_info.add_child(lbl)

	var hbox_btns = HBoxContainer.new()
	hbox_btns.add_theme_constant_override("separation", 4)

	var btn_sel = Button.new()
	btn_sel.name = "BtnSel"
	btn_sel.text = "Usar"
	btn_sel.toggle_mode = true
	btn_sel.button_pressed = true
	btn_sel.focus_mode = Control.FOCUS_NONE
	btn_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_sel.pressed.connect(func():
		platform_paint_mode = "tile"
		_select_platform_texture(id)
	)

	var btn_del = Button.new()
	btn_del.text = "X"
	btn_del.focus_mode = Control.FOCUS_NONE
	btn_del.pressed.connect(func():
		row.queue_free()
		_remove_platform_texture(id)
	)

	hbox_btns.add_child(btn_sel)
	hbox_btns.add_child(btn_del)
	vbox_info.add_child(hbox_btns)
	row.add_child(vbox_info)
	_plat_tex_list_vbox.add_child(row)

func _get_autotile(gx: int, gy: int) -> Vector2i:
	var l = platform_grid.has("%d,%d" % [gx - 1, gy])
	var r = platform_grid.has("%d,%d" % [gx + 1, gy])
	var t = platform_grid.has("%d,%d" % [gx, gy - 1])
	var b = platform_grid.has("%d,%d" % [gx, gy + 1])
	
	# Completamente rodeado
	if t and b and l and r: return P_C

	# 3 lados
	if not t and b and l and r: return P_T
	if t and not b and l and r: return P_B
	if t and b and not l and r: return P_L
	if t and b and l and not r: return P_R

	# Esquinas interiores / 2 lados adyacentes
	if not t and b and not l and r: return P_TL
	if not t and b and l and not r: return P_TR
	if t and not b and not l and r: return P_BL
	if t and not b and l and not r: return P_BR
	
	# Columna suelta (ancho 1)
	if not l and not r:
		# Exploramos arriba y abajo para ver si pertenece al lado derecho o izquierdo de un cuerpo mayor
		var side = 0
		var cy = gy
		while platform_grid.has("%d,%d" % [gx, cy]):
			if platform_grid.has("%d,%d" % [gx - 1, cy]):
				side = 1
				break
			if platform_grid.has("%d,%d" % [gx + 1, cy]):
				side = -1
				break
			cy -= 1
		if side == 0:
			cy = gy
			while platform_grid.has("%d,%d" % [gx, cy]):
				if platform_grid.has("%d,%d" % [gx - 1, cy]):
					side = 1
					break
				if platform_grid.has("%d,%d" % [gx + 1, cy]):
					side = -1
					break
				cy += 1
		
		if t and b:
			if side == 1: return P_R
			elif side == -1: return P_L
			else: return P_C # Columna aislada
		elif t and not b:
			if side == 1: return P_BR
			elif side == -1: return P_BL
			else: return P_B
		elif not t and b:
			if side == 1: return P_TR
			elif side == -1: return P_TL
			else: return P_T
		elif not t and not b:
			return P_T

	# Fila suelta (alto 1)
	if not t and not b:
		if not l and r: return P_TL
		if l and not r: return P_TR
		if l and r: return P_T
	
	# Fallback (no debería alcanzarse con las reglas completas)
	return P_T
	
func _find_near_mp_b_point(mx: float, my: float) -> int:
	var threshold = platform_cell_px * 0.8
	for i in moving_platforms.size():
		var pb = moving_platforms[i]["pos_b"]
		var bx = (pb.x + 0.5) * platform_cell_px
		var by = (pb.y + 0.5) * platform_cell_px
		if Vector2(mx - bx, my - by).length() <= threshold:
			return i
	return -1

func _find_near_mp_a_point(mx: float, my: float) -> int:
	var threshold = platform_cell_px * 1.5
	for i in moving_platforms.size():
		var pa = moving_platforms[i]["pos_a"]
		var ax = (pa.x + 0.5) * platform_cell_px
		var ay = (pa.y + 0.5) * platform_cell_px
		if Vector2(mx - ax, my - ay).length() <= threshold:
			return i
	return -1

func _on_map_gui_input(event: InputEvent) -> void:
	if platform_paint_mode == "tile":
		if event is InputEventMouseMotion or event is InputEventMouseButton:
			var mask = Input.get_mouse_button_mask()
			if mask & MOUSE_BUTTON_MASK_LEFT or mask & MOUSE_BUTTON_MASK_RIGHT:
				var gx = int(event.position.x / platform_cell_px)
				var gy = int(event.position.y / platform_cell_px)
				if gx >= 0 and gx < platform_grid_size.x and gy >= 0 and gy < platform_grid_size.y:
					var k = "%d,%d" % [gx, gy]
					if mask & MOUSE_BUTTON_MASK_LEFT:
						platform_grid[k] = platform_active_tex_id
					else:
						platform_grid.erase(k)
					map_canvas.queue_redraw()
					map_canvas_frutas.queue_redraw()

	elif platform_paint_mode == "moving":
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					var near_b = _find_near_mp_b_point(event.position.x, event.position.y)
					if near_b >= 0:
						_mp_drag_idx = near_b
						_mp_dragging_b = true
					else:
						var gx = int(event.position.x / platform_cell_px)
						var gy = int(event.position.y / platform_cell_px)
						moving_platforms.append({
							"pos_a": Vector2i(gx, gy),
							"pos_b": Vector2i(gx + 5, gy)
						})
						map_canvas.queue_redraw()
				else:
					_mp_drag_idx = -1
					_mp_dragging_b = false
			elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				var near = _find_near_mp_a_point(event.position.x, event.position.y)
				if near >= 0:
					moving_platforms.remove_at(near)
					map_canvas.queue_redraw()

		elif event is InputEventMouseMotion:
			if _mp_dragging_b and _mp_drag_idx >= 0 and _mp_drag_idx < moving_platforms.size():
				var gx = int(event.position.x / platform_cell_px)
				var gy = int(event.position.y / platform_cell_px)
				moving_platforms[_mp_drag_idx]["pos_b"] = Vector2i(gx, gy)
				map_canvas.queue_redraw()

func _on_map_frutas_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_I:
		var mpos = map_canvas_frutas.get_local_mouse_position()
		var gx = int(mpos.x / platform_cell_px)
		var gy = int(mpos.y / platform_cell_px)
		platform_spawn = Vector2i(gx, gy)
		map_canvas.queue_redraw()
		map_canvas_frutas.queue_redraw()

	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var mask = Input.get_mouse_button_mask()
		if mask & MOUSE_BUTTON_MASK_LEFT or mask & MOUSE_BUTTON_MASK_RIGHT:
			var gx = int(event.position.x / platform_cell_px)
			var gy = int(event.position.y / platform_cell_px)
			if gx >= 0 and gx < platform_grid_size.x and gy >= 0 and gy < platform_grid_size.y:
				var k = "%d,%d" % [gx, gy]
				if mask & MOUSE_BUTTON_MASK_LEFT:
					if paint_mode == "spawn":
						platform_spawn = Vector2i(gx, gy)
						map_canvas.queue_redraw()
						map_canvas_frutas.queue_redraw()
					elif paint_mode != "":
						fruits_map[k] = paint_mode
						map_canvas_frutas.queue_redraw()
				else:
					# Click derecho borra spawn? No, lo ignoramos o borramos fruta.
					fruits_map.erase(k)
					map_canvas_frutas.queue_redraw()

func _on_map_draw() -> void:
	_draw_map_common(map_canvas, false)

func _on_map_frutas_draw() -> void:
	_draw_map_common(map_canvas_frutas, true)

func _draw_map_common(c: Control, is_objetos: bool) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.custom_minimum_size), Color(0.1, 0.1, 0.15))

	var grid_col = Color(1, 1, 1, 0.1)
	for x in range(platform_grid_size.x + 1):
		c.draw_line(Vector2(x * platform_cell_px, 0), Vector2(x * platform_cell_px, platform_grid_size.y * platform_cell_px), grid_col)
	for y in range(platform_grid_size.y + 1):
		c.draw_line(Vector2(0, y * platform_cell_px), Vector2(platform_grid_size.x * platform_cell_px, y * platform_cell_px), grid_col)

	var floor_px = (platform_grid_size.y - 2) * platform_cell_px
	c.draw_line(Vector2(0, floor_px), Vector2(platform_grid_size.x * platform_cell_px, floor_px), Color(1, 0, 0, 0.6), 4.0)

	var mod_color = Color(1, 1, 1, 0.5) if is_objetos else Color.WHITE
	for k in platform_grid.keys():
		var parts = k.split(",")
		var gx = int(parts[0])
		var gy = int(parts[1])
		var tex_id = platform_grid[k]
		var at = _get_autotile(gx, gy)
		var dst_rect = Rect2(gx * platform_cell_px, gy * platform_cell_px, platform_cell_px, platform_cell_px)
		if platform_textures.has(tex_id):
			var pimg = platform_textures[tex_id]["img"]
			var ptex = platform_textures[tex_id]["tex"]
			var part_w = pimg.get_width() / 3.0
			var part_h = pimg.get_height() / 3.0
			var src_rect = Rect2(at.x * part_w, at.y * part_h, part_w, part_h)
			c.draw_texture_rect_region(ptex, dst_rect, src_rect, mod_color)
		else:
			c.draw_rect(dst_rect, Color(0.5, 0.5, 0.6, 0.7 if not is_objetos else 0.35))

	# Moving platforms
	var mp_alpha = 0.35 if is_objetos else 1.0
	for i in moving_platforms.size():
		var mp = moving_platforms[i]
		var pa = mp["pos_a"]
		var pb = mp["pos_b"]
		var ax = pa.x * platform_cell_px
		var ay = pa.y * platform_cell_px
		var acx = (pa.x + 0.5) * platform_cell_px
		var acy = (pa.y + 0.5) * platform_cell_px
		var bcx = (pb.x + 0.5) * platform_cell_px
		var bcy = (pb.y + 0.5) * platform_cell_px
		if moving_plat_tex != null and moving_plat_img != null:
			var ph = moving_plat_img.get_height()
			var pw = moving_plat_img.get_width()
			var scale_h = float(platform_cell_px) / float(ph) if ph > 0 else 1.0
			var draw_w = int(pw * scale_h)
			c.draw_texture_rect(moving_plat_tex, Rect2(ax, ay, draw_w, platform_cell_px), false, Color(1, 1, 1, mp_alpha))
		else:
			c.draw_rect(Rect2(ax, ay, platform_cell_px * 3, platform_cell_px), Color(0.3, 0.6, 1.0, mp_alpha))
		c.draw_line(Vector2(acx, acy), Vector2(bcx, bcy), Color(0.3, 0.8, 1.0, mp_alpha), 2.0)
		c.draw_circle(Vector2(bcx, bcy), platform_cell_px * 0.4, Color(0.3, 0.8, 1.0, mp_alpha))
		var font2 = ThemeDB.fallback_font
		c.draw_string(font2, Vector2(bcx + 4, bcy - 2), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, mp_alpha))

	var sp_pos = Vector2(platform_spawn.x * platform_cell_px + platform_cell_px/2.0, platform_spawn.y * platform_cell_px + platform_cell_px/2.0)
	c.draw_circle(sp_pos, platform_cell_px/2.0, Color(1.0, 0.5, 0.0, 0.8))
	var font = ThemeDB.fallback_font
	var font_size = 12
	c.draw_string(font, sp_pos - Vector2(18, -18), "INICIO", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)

	if is_objetos:
		for k in fruits_map.keys():
			var f_id = fruits_map[k]
			if fruits_data.has(f_id):
				var fdata = fruits_data[f_id]
				if fdata["textures"].size() > 0:
					var cur_tex = fdata["textures"][fdata["current"]]
					var parts = k.split(",")
					var gx = int(parts[0])
					var gy = int(parts[1])
					var dst_rect = Rect2(gx * platform_cell_px, gy * platform_cell_px, platform_cell_px, platform_cell_px)
					c.draw_texture_rect(cur_tex, dst_rect, false)

# ── Manejo de Frutas ────────────────────────────────────────────────────────
func _add_fruit() -> String:
	fruits_counter += 1
	var id = str(fruits_counter)
	var row = fruit_row_template.duplicate()
	row.visible = true
	vbox_fruits.add_child(row)
	
	fruits_data[id] = {
		"img": null,
		"tex": null,
		"textures": [], # For animation
		"frames": 0,
		"fps": 8.0,
		"current": 0,
		"time_accum": 0.0,
		"points": 100,
		"is_hazard": false,
		"damage": 1,
		"is_healer": false,
		"heal_amount": 1,
		"row": row
	}

	var btn_up: Button = row.get_node("VBoxInfo/BtnUploadFruit")
	btn_up.pressed.connect(_on_btn_fruit_upload.bind(id))
	btn_up.visible = false

	# Hide original CheckHazard; replace with OptionButton
	var chk_orig: CheckBox = row.get_node("VBoxInfo/CheckHazard")
	chk_orig.hide()

	var hbox_pts: Control = row.get_node("VBoxInfo/HBoxPoints")
	var vbox_info: VBoxContainer = row.get_node("VBoxInfo")

	var opt_type := OptionButton.new()
	opt_type.add_item("Normal")
	opt_type.add_item("Peligroso")
	opt_type.add_item("Curador")
	opt_type.select(0)
	vbox_info.add_child(opt_type)
	vbox_info.move_child(opt_type, 2)  # after BtnUploadFruit + CheckHazard, before HBoxPoints
	fruits_data[id]["opt_type"] = opt_type

	# Damage field (Peligroso)
	var hbox_dmg := HBoxContainer.new()
	hbox_dmg.visible = false
	var lbl_dmg := Label.new()
	lbl_dmg.text = "Daño:"
	lbl_dmg.add_theme_font_size_override("font_size", 12)
	var spin_dmg := SpinBox.new()
	spin_dmg.min_value = 1
	spin_dmg.max_value = 10
	spin_dmg.value = 1
	spin_dmg.step = 1
	spin_dmg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_dmg.add_child(lbl_dmg)
	hbox_dmg.add_child(spin_dmg)
	vbox_info.add_child(hbox_dmg)
	fruits_data[id]["hbox_dmg"] = hbox_dmg

	# Heal field (Curador)
	var hbox_heal := HBoxContainer.new()
	hbox_heal.visible = false
	var lbl_heal := Label.new()
	lbl_heal.text = "Cura:"
	lbl_heal.add_theme_font_size_override("font_size", 12)
	var spin_heal := SpinBox.new()
	spin_heal.min_value = 1
	spin_heal.max_value = 10
	spin_heal.value = 1
	spin_heal.step = 1
	spin_heal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_heal.add_child(lbl_heal)
	hbox_heal.add_child(spin_heal)
	vbox_info.add_child(hbox_heal)
	fruits_data[id]["hbox_heal"] = hbox_heal

	opt_type.item_selected.connect(func(idx: int):
		fruits_data[id]["is_hazard"] = (idx == 1)
		fruits_data[id]["is_healer"] = (idx == 2)
		hbox_pts.visible = (idx == 0)
		hbox_dmg.visible = (idx == 1)
		hbox_heal.visible = (idx == 2)
	)
	spin_dmg.value_changed.connect(func(v: float): fruits_data[id]["damage"] = int(v))
	spin_heal.value_changed.connect(func(v: float): fruits_data[id]["heal_amount"] = int(v))

	var spin: SpinBox = row.get_node("VBoxInfo/HBoxPoints/SpinPoints")
	spin.value_changed.connect(func(v): fruits_data[id]["points"] = int(v))
	
	var btn_sel: Button = row.get_node("BtnSelectFruit")
	btn_sel.pressed.connect(func():
		paint_mode = id
		_unpress_all_fruit_buttons()
		btn_sel.button_pressed = true
		_highlight_active_tool()
	)
	
	var btn_rm: Button = row.get_node("BtnRemoveFruit")
	btn_rm.pressed.connect(_remove_fruit.bind(id))

	# Slider de velocidad de animación
	var hbox_vel := HBoxContainer.new()
	hbox_vel.add_theme_constant_override("separation", 4)
	var lbl_vel := Label.new()
	lbl_vel.text = "Vel: 8"
	lbl_vel.add_theme_font_size_override("font_size", 12)
	var slider_vel := HSlider.new()
	slider_vel.min_value = 1
	slider_vel.max_value = 24
	slider_vel.step = 1
	slider_vel.value = 8
	slider_vel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_vel.focus_mode = Control.FOCUS_NONE
	hbox_vel.add_child(lbl_vel)
	hbox_vel.add_child(slider_vel)
	row.get_node("VBoxInfo").add_child(hbox_vel)
	fruits_data[id]["slider_vel"] = slider_vel
	fruits_data[id]["lbl_vel"] = lbl_vel
	slider_vel.value_changed.connect(func(v: float):
		fruits_data[id]["fps"] = v
		lbl_vel.text = "Vel: %d" % int(v)
	)

	return id

func _add_fruit_and_pick() -> void:
	var id = _add_fruit()
	# Abrir file picker inmediatamente
	_on_btn_fruit_upload(id)

func _remove_fruit(id: String) -> void:
	if fruits_data.has(id):
		fruits_data[id]["row"].queue_free()
		fruits_data.erase(id)
	var keys = fruits_map.keys()
	for k in keys:
		if fruits_map[k] == id:
			fruits_map.erase(k)
	if paint_mode == id:
		paint_mode = "spawn"
		btn_spawn_tool.button_pressed = true
	map_canvas_frutas.queue_redraw()
	_highlight_active_tool()

func _unpress_all_fruit_buttons() -> void:
	btn_spawn_tool.button_pressed = false
	for k in fruits_data.keys():
		var row = fruits_data[k]["row"]
		row.get_node("BtnSelectFruit").button_pressed = false

func _highlight_active_tool() -> void:
	# Estilo activo: borde naranja brillante
	var active_style = StyleBoxFlat.new()
	active_style.bg_color = Color("#ff8c00")
	active_style.corner_radius_top_left = 8
	active_style.corner_radius_top_right = 8
	active_style.corner_radius_bottom_left = 8
	active_style.corner_radius_bottom_right = 8
	active_style.border_width_left = 3
	active_style.border_width_right = 3
	active_style.border_width_top = 3
	active_style.border_width_bottom = 3
	active_style.border_color = Color.WHITE
	active_style.content_margin_left = 6
	active_style.content_margin_right = 6
	active_style.content_margin_top = 6
	active_style.content_margin_bottom = 6

	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color("#2a2a3a")
	normal_style.corner_radius_top_left = 8
	normal_style.corner_radius_top_right = 8
	normal_style.corner_radius_bottom_left = 8
	normal_style.corner_radius_bottom_right = 8
	normal_style.content_margin_left = 6
	normal_style.content_margin_right = 6
	normal_style.content_margin_top = 6
	normal_style.content_margin_bottom = 6

	if paint_mode == "spawn":
		btn_spawn_tool.add_theme_stylebox_override("normal", active_style)
		btn_spawn_tool.add_theme_stylebox_override("pressed", active_style)
	else:
		btn_spawn_tool.add_theme_stylebox_override("normal", normal_style)
		btn_spawn_tool.add_theme_stylebox_override("pressed", normal_style)

	for k in fruits_data.keys():
		var btn_sel: Button = fruits_data[k]["row"].get_node("BtnSelectFruit")
		if str(paint_mode) == str(k):
			btn_sel.add_theme_stylebox_override("normal", active_style)
			btn_sel.add_theme_stylebox_override("pressed", active_style)
		else:
			btn_sel.add_theme_stylebox_override("normal", normal_style)
			btn_sel.add_theme_stylebox_override("pressed", normal_style)

func _on_btn_fruit_upload(id: String) -> void:
	_upload_mode = "fruit_" + id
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
				_process_fruit_image(img, id)
				# Auto-seleccionar el objeto recién cargado
				paint_mode = id
				_unpress_all_fruit_buttons()
				fruits_data[id]["row"].get_node("BtnSelectFruit").button_pressed = true
				_highlight_active_tool()
			fd.queue_free()
		)

func _process_fruit_image(img: Image, id: String) -> void:
	if not fruits_data.has(id): return
	fruits_data[id]["img"] = img
	var tex = ImageTexture.create_from_image(img)
	fruits_data[id]["tex"] = tex
	# Calculate frames
	var w = img.get_width()
	var h = img.get_height()
	var f_size = h
	var num_f = int(round(float(w) / float(f_size))) if f_size > 0 else 1
	if num_f == 0:
		f_size = w
		num_f = 1

	fruits_data[id]["frames"] = num_f
	fruits_data[id]["current"] = 0
	fruits_data[id]["time_accum"] = 0.0

	var arr: Array[ImageTexture] = []
	for i in range(num_f):
		var x_off: int = i * f_size
		var avail_w: int = min(f_size, w - x_off)
		var region := Rect2(x_off, 0, avail_w, h)
		var frame_img := img.get_region(region)
		if avail_w < f_size:
			var padded := Image.create(f_size, h, true, Image.FORMAT_RGBA8)
			padded.blit_rect(frame_img, Rect2(0, 0, avail_w, h), Vector2i(0, 0))
			frame_img = padded
		arr.append(ImageTexture.create_from_image(frame_img))

	fruits_data[id]["textures"] = arr

	var trect: TextureRect = fruits_data[id]["row"].get_node("BtnSelectFruit/TexFruit")

	# Create crop for first frame inside the button
	trect.texture = arr[0]
	map_canvas_frutas.queue_redraw()


func _process_image(img: Image, anim: String) -> void:
	var data = anims_data[anim]
	data["img"] = img
	data["animating"] = false
	data["textures"] = []
	btn_test.disabled = false

	var w := img.get_width()
	var h := img.get_height()

	var f_size = h
	var num_f = int(round(float(w) / float(f_size))) if f_size > 0 else 1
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
		var x_off: int = i * f_size
		var avail_w: int = min(f_size, w - x_off)
		var region := Rect2(x_off, 0, avail_w, h)
		var frame_img := img.get_region(region)
		if avail_w < f_size:
			var padded := Image.create(f_size, h, true, Image.FORMAT_RGBA8)
			padded.blit_rect(frame_img, Rect2(0, 0, avail_w, h), Vector2i(0, 0))
			frame_img = padded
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

	# Animar frutas en map_canvas_frutas y los botones
	var redraw_fruits = false
	for fid in fruits_data.keys():
		var fdata = fruits_data[fid]
		if fdata["frames"] > 1:
			fdata["time_accum"] += delta
			if fdata["time_accum"] >= 1.0 / fdata["fps"]:
				fdata["time_accum"] = 0.0
				fdata["current"] = (fdata["current"] + 1) % fdata["frames"]
				var trect: TextureRect = fdata["row"].get_node("BtnSelectFruit/TexFruit")
				trect.texture = fdata["textures"][fdata["current"]]
				redraw_fruits = true
	
	if redraw_fruits:
		map_canvas_frutas.queue_redraw()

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
					if tw > 0 and th > 0 and preview_h > 0:
						var size_scale: float = d.get("size_scale", 1.0)
						var preview_scale: float = (preview_h / th) * size_scale
						if preview_scale <= 0.0:
							continue
						var sw: float = tw * preview_scale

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
				"y_offset": parallax_data[i]["y_offset"],
				"repeat_h": parallax_data[i].get("repeat_h", true),
				"repeat_v": parallax_data[i].get("repeat_v", false),
				"size_scale": parallax_data[i].get("size_scale", 1.0)
			}
	px_config["_global_colors"] = {
		"top": parallax_color_top.to_html(),
		"bot": parallax_color_bot.to_html()
	}
	config["parallax"] = px_config

	# Add platform config to main config
	config["platform"] = {
		"spawn_x": platform_spawn.x,
		"spawn_y": platform_spawn.y,
		"grid_w": platform_grid_size.x,
		"grid_h": platform_grid_size.y,
		"texture_ids": platform_textures.keys(),
		"grid": platform_grid.duplicate()
	}
	if not moving_platforms.is_empty():
		var mp_export = []
		for mp in moving_platforms:
			mp_export.append({
				"ax": mp["pos_a"].x, "ay": mp["pos_a"].y,
				"bx": mp["pos_b"].x, "by": mp["pos_b"].y
			})
		config["platform"]["moving"] = mp_export
	if config.has("platform"):
		config["platform"]["moving_scale"] = moving_plat_scale

	# Add fruits config
	var f_config = {}
	for i in fruits_data.keys():
		if fruits_data[i]["img"] != null:
			f_config[str(i)] = {
				"points": fruits_data[i]["points"],
				"is_hazard": fruits_data[i].get("is_hazard", false),
				"damage": fruits_data[i].get("damage", 1),
				"is_healer": fruits_data[i].get("is_healer", false),
				"heal_amount": fruits_data[i].get("heal_amount", 1),
				"fps": fruits_data[i].get("fps", 8.0)
			}
	if not f_config.is_empty() or not fruits_map.is_empty():
		config["fruits"] = {
			"data": f_config,
			"map": fruits_map.duplicate()
		}

	# Add player config
	config["player"] = {"max_health": player_max_health}

	# Add music config
	if music_tab_node:
		config["music"] = music_tab_node.get_music_data()

	# Add sounds config
	if sounds_tab_node:
		var s_config = sounds_tab_node.get_sounds_data()
		if not s_config.is_empty():
			config["sounds"] = s_config

	# Add eventos config
	if eventos_tab_node:
		config["eventos"] = eventos_tab_node.get_eventos_data()

	if config.is_empty():
		push_warning("ZIP export: no hay datos cargados.")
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

	# Add platform PNGs (one per texture)
	for tid in platform_textures.keys():
		var png_bytes: PackedByteArray = platform_textures[tid]["img"].save_png_to_buffer()
		zipper.start_file("platform_%d.png" % tid)
		zipper.write_file(png_bytes)
		zipper.close_file()
	if moving_plat_img != null:
		var png_bytes: PackedByteArray = moving_plat_img.save_png_to_buffer()
		zipper.start_file("platform_moving.png")
		zipper.write_file(png_bytes)
		zipper.close_file()

	# Add fruits PNGs
	for i in fruits_data.keys():
		if fruits_data[i]["img"] != null:
			var png_bytes: PackedByteArray = fruits_data[i]["img"].save_png_to_buffer()
			zipper.start_file("fruit_%s.png" % str(i))
			zipper.write_file(png_bytes)
			zipper.close_file()

	# Add sound files
	if sounds_tab_node:
		for skey in ["jump", "coin", "damage"]:
			var sbuf = sounds_tab_node.get_sound_buffer(skey)
			if not sbuf.is_empty():
				var sfmt = sounds_tab_node.sounds_data[skey]["format"]
				zipper.start_file("sound_%s.%s" % [skey, sfmt])
				zipper.write_file(sbuf)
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
	_import_zip_from_bytes(buffer)

# Importa un proyecto desde los bytes de un ZIP (usado por el picker y por el arranque web)
func _import_zip_from_bytes(buffer: PackedByteArray) -> void:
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
		if _load_img_any(img, png_bytes):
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
			if key == "_global_colors":
				parallax_color_top = Color(px[key].get("top", "00000000"))
				parallax_color_bot = Color(px[key].get("bot", "00000000"))
				# UI update
				var topbar = btn_add_layer.get_parent()
				for child in topbar.get_children():
					if child is HBoxContainer:
						for sub in child.get_children():
							if sub is ColorPickerButton:
								if sub.tooltip_text.find("superior") != -1:
									sub.color = parallax_color_top
									sub.color_changed.emit(parallax_color_top)
								if sub.tooltip_text.find("inferior") != -1:
									sub.color = parallax_color_bot
									sub.color_changed.emit(parallax_color_bot)
				continue
				
			var i = int(key)
			var png_bytes := reader.read_file("parallax_%d.png" % i)
			if png_bytes.is_empty(): continue
			var img := Image.new()
			if _load_img_any(img, png_bytes):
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

				var rep_h: bool = bool(px[key].get("repeat_h", true))
				var rep_v: bool = bool(px[key].get("repeat_v", false))
				var size_sc: float = float(px[key].get("size_scale", 1.0))
				parallax_data[new_id]["repeat_h"] = rep_h
				parallax_data[new_id]["repeat_v"] = rep_v
				parallax_data[new_id]["size_scale"] = size_sc
				if parallax_data[new_id].has("chk_h"):
					parallax_data[new_id]["chk_h"].button_pressed = rep_h
				if parallax_data[new_id].has("chk_v"):
					parallax_data[new_id]["chk_v"].button_pressed = rep_v
				if parallax_data[new_id].has("slider_size"):
					parallax_data[new_id]["slider_size"].value = size_sc
				if parallax_data[new_id].has("lbl_size_val"):
					parallax_data[new_id]["lbl_size_val"].text = "%.2f" % size_sc
		_update_scroll_preview_order()

	# Restore platform
	if config.has("platform"):
		var pc = config["platform"]
		platform_spawn = Vector2i(int(pc.get("spawn_x", 10)), int(pc.get("spawn_y", 10)))
		platform_grid_size = Vector2i(int(pc.get("grid_w", 50)), int(pc.get("grid_h", 30)))
		platform_grid.clear()
		var g = pc.get("grid", {})

		# Load textures: use saved texture_ids list if present, else fall back to old platform.png
		var id_remap: Dictionary = {}
		var found_any_tex = false
		var saved_ids = pc.get("texture_ids", [])
		if saved_ids.is_empty():
			# Probe sequentially for older ZIPs that stored texture_ids
			var try_id = 1
			while try_id <= 32:
				if not reader.get_files().has("platform_%d.png" % try_id):
					break
				saved_ids.append(try_id)
				try_id += 1
		for raw_id in saved_ids:
			var old_id = int(raw_id)
			var plat_png = reader.read_file("platform_%d.png" % old_id)
			if plat_png.is_empty(): continue
			var pimg := Image.new()
			if _load_img_any(pimg, plat_png):
				_add_platform_texture(pimg)
				id_remap[old_id] = platform_textures_counter
				found_any_tex = true
		if not found_any_tex:
			var plat_png = reader.read_file("platform.png")
			if not plat_png.is_empty():
				var pimg := Image.new()
				if _load_img_any(pimg, plat_png):
					_add_platform_texture(pimg)
					id_remap[0] = platform_textures_counter
					id_remap[1] = platform_textures_counter
					found_any_tex = true

		var first_tex_id = platform_textures.keys()[0] if not platform_textures.is_empty() else -1
		for k in g.keys():
			var val = g[k]
			if val is bool:
				platform_grid[k] = first_tex_id
			else:
				var old_id = int(val)
				platform_grid[k] = id_remap.get(old_id, old_id)

		moving_plat_scale = clampf(float(pc.get("moving_scale", 1.0)), 0.25, 8.0)
		# Restore moving platforms
		if pc.has("moving"):
			moving_platforms.clear()
			for m in pc["moving"]:
				moving_platforms.append({
					"pos_a": Vector2i(int(m["ax"]), int(m["ay"])),
					"pos_b": Vector2i(int(m["bx"]), int(m["by"]))
				})
			var mov_png = reader.read_file("platform_moving.png")
			if not mov_png.is_empty():
				var mimg := Image.new()
				if _load_img_any(mimg, mov_png):
					moving_plat_img = mimg
					moving_plat_tex = ImageTexture.create_from_image(mimg)
					if _tex_mp_preview:
						_tex_mp_preview.texture = moving_plat_tex

		_update_canvas_size()
		map_canvas.queue_redraw()
		map_canvas_frutas.queue_redraw()

	# Restore fruits
	if config.has("fruits"):
		var f_config = config["fruits"]
		if f_config.has("map"):
			fruits_map = f_config["map"].duplicate()
		var fruit_id_map := {}   # id del ZIP (texto entero) -> id nuevo
		if f_config.has("data"):
			for k in f_config["data"].keys():
				var png_bytes := reader.read_file("fruit_%s.png" % k)
				if png_bytes.is_empty(): continue
				var img := Image.new()
				if _load_img_any(img, png_bytes):
					_add_fruit()
					var new_id = str(fruits_counter)
					fruit_id_map[_fruit_key(k)] = new_id
					_process_fruit_image(img, new_id)
					fruits_data[new_id]["points"] = f_config["data"][k].get("points", 100)
					var spin = fruits_data[new_id]["row"].get_node("VBoxInfo/HBoxPoints/SpinPoints")
					spin.value = fruits_data[new_id]["points"]

					var fps_val := float(f_config["data"][k].get("fps", 8.0))
					fruits_data[new_id]["fps"] = fps_val
					if fruits_data[new_id].has("slider_vel"):
						fruits_data[new_id]["slider_vel"].value = fps_val
						fruits_data[new_id]["lbl_vel"].text = "Vel: %d" % int(fps_val)

					var hazard: bool = bool(f_config["data"][k].get("is_hazard", false))
					var healer: bool = bool(f_config["data"][k].get("is_healer", false))
					fruits_data[new_id]["is_hazard"] = hazard
					fruits_data[new_id]["is_healer"] = healer
					var ftype_idx: int = 0
					if hazard: ftype_idx = 1
					elif healer: ftype_idx = 2
					if fruits_data[new_id].has("opt_type"):
						fruits_data[new_id]["opt_type"].select(ftype_idx)
					fruits_data[new_id]["row"].get_node("VBoxInfo/HBoxPoints").visible = (ftype_idx == 0)
					if fruits_data[new_id].has("hbox_dmg"):
						fruits_data[new_id]["hbox_dmg"].visible = (ftype_idx == 1)
					if fruits_data[new_id].has("hbox_heal"):
						fruits_data[new_id]["hbox_heal"].visible = (ftype_idx == 2)

					var dmg_val: int = int(f_config["data"][k].get("damage", 1))
					fruits_data[new_id]["damage"] = dmg_val
					if fruits_data[new_id].has("hbox_dmg"):
						var spin_dmg: SpinBox = fruits_data[new_id]["hbox_dmg"].get_child(1)
						if spin_dmg: spin_dmg.value = dmg_val

					var heal_val: int = int(f_config["data"][k].get("heal_amount", 1))
					fruits_data[new_id]["heal_amount"] = heal_val
					if fruits_data[new_id].has("hbox_heal"):
						var spin_heal: SpinBox = fruits_data[new_id]["hbox_heal"].get_child(1)
						if spin_heal: spin_heal.value = heal_val

		# Reasignar el mapa una sola vez. El JSON puede traer los ids como "2", 2 o 2.0
		# (Godot exporta texto; la web, números), así que se comparan como entero.
		var new_map := {}
		for map_key in fruits_map.keys():
			var old_key := _fruit_key(fruits_map[map_key])
			if fruit_id_map.has(old_key):
				new_map[map_key] = fruit_id_map[old_key]
		fruits_map = new_map

		map_canvas_frutas.queue_redraw()

	# Restore player config
	if config.has("player"):
		player_max_health = int(config["player"].get("max_health", 3))
		# Update the LineEdit in the Personaje tab if it exists
		var personaje_tab = $MarginContainer/VBox/TabContainer/Personaje
		var last = personaje_tab.get_child_count() - 1
		if last >= 0:
			var hbox = personaje_tab.get_child(last)
			if hbox is HBoxContainer and hbox.get_child_count() >= 2:
				var le = hbox.get_child(1)
				if le is LineEdit:
					le.text = str(player_max_health)

	# Restore music
	if config.has("music") and music_tab_node:
		music_tab_node.load_music_data(config["music"])

	# Restore sounds
	if config.has("sounds") and sounds_tab_node:
		for skey in config["sounds"].keys():
			var sfmt = config["sounds"][skey].get("format", "wav")
			var sfile = "sound_%s.%s" % [skey, sfmt]
			var sbytes = reader.read_file(sfile)
			if not sbytes.is_empty():
				sounds_tab_node.load_sound_from_buffer(skey, sbytes, sfmt)

	# Restore eventos
	if config.has("eventos") and eventos_tab_node:
		eventos_tab_node.load_eventos_data(config["eventos"])

	reader.close()

