extends Control

# ── Nodos UI (paths deben coincidir con main.tscn) ────────────────────────────
@onready var btn_upload       : Button      = $VBox/TopBar/BtnUpload
@onready var btn_test         : Button      = $VBox/TopBar/BtnTest
@onready var vbox_main        : VBoxContainer = $VBox
@onready var lbl_title        : Label       = $VBox/TopBar/LblTitle
@onready var texture_sheet    : TextureRect = $VBox/Content/PanelSprite/TextureSheet
@onready var highlight_rect   : ColorRect   = $VBox/Content/PanelSprite/TextureSheet/HighlightRect
@onready var anim_frame       : TextureRect = $VBox/Content/PanelAnim/AnimFrame
@onready var slider_fps       : HSlider     = $VBox/Controls/SliderFPS
@onready var lbl_fps          : Label       = $VBox/Controls/LblFPS
@onready var lbl_dims         : Label       = $VBox/InfoBar/LblDims
@onready var lbl_frame_size   : Label       = $VBox/InfoBar/LblFrame
@onready var lbl_num_frames   : Label       = $VBox/InfoBar/LblCount
@onready var lbl_current      : Label       = $VBox/InfoBar/LblCurrent
@onready var lbl_advice       : Label       = $VBox/LblAdvice

# ── Estado ────────────────────────────────────────────────────────────────────
var _loaded_image     : Image                  = null
var _frame_size       : int                    = 0
var _num_frames       : int                    = 0
var _current_frame    : int                    = 0
var _fps              : float                  = 8.0
var _time_accum       : float                  = 0.0
var _animating        : bool                   = false
var _frame_textures   : Array[ImageTexture]    = []

# JavaScriptBridge callback (solo web exportado)
var _js_callback      = null

# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	btn_upload.pressed.connect(_on_btn_upload_pressed)
	btn_test.pressed.connect(_on_btn_test_pressed)
	slider_fps.value_changed.connect(_on_fps_changed)

	highlight_rect.visible = false
	lbl_advice.visible     = false

	# Crear callback JS solo en entorno web
	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(_on_file_received)
	else:
		# En el editor: carga automática del spritesheet de prueba si existe
		_load_editor_test()

# ── Test en editor ────────────────────────────────────────────────────────────
func _load_editor_test() -> void:
	var test_path := "res://spritesheet1.png"
	if ResourceLoader.exists(test_path):
		var img := Image.load_from_file(test_path)
		if img:
			_process_image(img)
			return
	lbl_advice.text = (
		"[Editor] Pulsa '📂 Cargar Spritesheet' para cargar.\n" +
		"La carga de archivos del usuario solo funciona en HTML5 exportado.\n" +
		"Pon un spritesheet en res://spritesheet1.png para previsualizarlo aquí."
	)
	lbl_advice.visible = true

# ── Botón subida ──────────────────────────────────────────────────────────────
func _on_btn_upload_pressed() -> void:
	if OS.has_feature("web"):
		_open_web_file_picker()
	else:
		_load_editor_test()

# ── Web: selector de archivo ──────────────────────────────────────────────────
func _on_btn_test_pressed() -> void:
	vbox_main.visible = false
	var level_scene = preload("res://level_1.tscn")
	var level = level_scene.instantiate()
	add_child(level)
	level.setup(_frame_textures, _fps, _num_frames)
	level.tree_exited.connect(_on_level_exited)

func _on_level_exited() -> void:
	vbox_main.visible = true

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

# ── Web: recibe datos del archivo ─────────────────────────────────────────────
func _on_file_received(args: Array) -> void:
	var buffer := JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])

	var img := Image.new()
	var err := img.load_png_from_buffer(buffer)
	if err != OK:
		err = img.load_jpg_from_buffer(buffer)

	if err == OK:
		_process_image(img)
	else:
		_show_advice("❌ No se pudo cargar la imagen. Asegúrate de que es un PNG o JPG válido.")

# ── Procesar imagen cargada ───────────────────────────────────────────────────
func _process_image(img: Image) -> void:
	_loaded_image   = img
	_animating      = false
	_frame_textures = []
	btn_test.disabled = false

	var w := img.get_width()
	var h := img.get_height()

	# Frames cuadrados: tamaño = altura; número = ancho / altura
	_frame_size  = h
	_num_frames  = int(w / _frame_size) if _frame_size > 0 else 1
	if _num_frames == 0:
		_frame_size = w
		_num_frames = 1
	_current_frame = 0

	# ── Feedback pedagógico ──
	lbl_advice.visible = false
	if h > w:
		_show_advice("💡 Tu imagen es más alta que ancha. Los spritesheets van en horizontal: dibuja los frames de izquierda a derecha.")
	elif _num_frames == 1:
		_show_advice("💡 Solo 1 frame detectado. Para animar, dibuja varios frames en horizontal (ej: 4 × 64px → imagen 256×64).")
	elif w % h != 0:
		_show_advice("⚠ El ancho (%d px) no es múltiplo exacto de la altura (%d px). Se usarán %d frames y se ignorarán los píxeles sobrantes." % [w, h, _num_frames])

	# ── Info bar ──
	lbl_dims.text        = "Imagen: %d×%d px" % [w, h]
	lbl_frame_size.text  = "Frame: %d×%d px"  % [_frame_size, _frame_size]
	lbl_num_frames.text  = "Nº Frames: %d"     % _num_frames
	lbl_current.text     = "Actual: 1/%d"       % _num_frames

	# ── Spritesheet completo en panel izquierdo ──
	texture_sheet.texture = ImageTexture.create_from_image(img)

	# ── Pre-extraer frames ──
	for i in range(_num_frames):
		var region    := Rect2(i * _frame_size, 0, _frame_size, _frame_size)
		var frame_img := img.get_region(region)
		_frame_textures.append(ImageTexture.create_from_image(frame_img))

	# Mostrar primer frame
	anim_frame.texture = _frame_textures[0]

	# Activar highlight
	highlight_rect.visible = true
	_update_highlight()

	_time_accum = 0.0
	_animating  = true

# ── Loop de animación ─────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if not _animating or _num_frames == 0:
		return

	_time_accum += delta
	if _time_accum >= 1.0 / _fps:
		_time_accum   = 0.0
		_current_frame = (_current_frame + 1) % _num_frames

		# Actualizar frame en panel derecho
		anim_frame.texture = _frame_textures[_current_frame]

		# Actualizar info
		lbl_current.text = "Actual: %d/%d" % [_current_frame + 1, _num_frames]

		# Mover highlight
		_update_highlight()

# ── Highlight sobre el frame activo en el spritesheet ────────────────────────
func _update_highlight() -> void:
	if texture_sheet.texture == null or _frame_size == 0:
		return
	var tex_w     : float = float(texture_sheet.texture.get_width())
	var rect_w    : float = texture_sheet.size.x
	var scale_x   : float = rect_w / tex_w if tex_w > 0 else 1.0
	var fw_scaled : float = _frame_size * scale_x

	highlight_rect.position = Vector2(_current_frame * fw_scaled, 0.0)
	highlight_rect.size     = Vector2(fw_scaled, texture_sheet.size.y)

# ── Control FPS ──────────────────────────────────────────────────────────────
func _on_fps_changed(value: float) -> void:
	_fps         = value
	lbl_fps.text = "FPS: %d" % int(_fps)

# ── Helpers ───────────────────────────────────────────────────────────────────
func _show_advice(msg: String) -> void:
	lbl_advice.text    = msg
	lbl_advice.visible = true
