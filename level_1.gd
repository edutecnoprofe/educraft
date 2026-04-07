extends Node2D

@onready var player = $Player
@onready var btn_back = $CanvasLayer/BtnBack

var _cached_textures: Array[ImageTexture] = []
var _cached_fps: float = 8.0
var _cached_frames: int = 0

func _ready():
	btn_back.pressed.connect(_on_btn_back_pressed)
	if _cached_frames > 0:
		player.set_frames(_cached_frames, _cached_textures, _cached_fps)

func setup(textures: Array[ImageTexture], fps: float, num_frames: int):
	_cached_textures = textures
	_cached_fps = fps
	_cached_frames = num_frames

func _on_btn_back_pressed():
	queue_free()
