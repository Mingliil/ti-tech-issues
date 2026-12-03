extends Control

@export var main_menu_path: String = "res://Menus/MainMenu/mainMenuScene.tscn"
@export var min_time: float = 1.2

@onready var bar: ProgressBar = $BackGround/VBox/ProgressBar
@onready var status: Label = $BackGround/VBox/Status
@onready var fade: ColorRect = $Fade

var _progress: Array = []
var _elapsed: float = 0.0
var _done: bool = false

func _ready() -> void:
	GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Loading
	bar.value = 0.0
	fade.modulate.a = 0.0
	status.text = "Carregando..."
	ResourceLoader.load_threaded_request(main_menu_path)

func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta

	var status_code := ResourceLoader.load_threaded_get_status(main_menu_path, _progress)
	if status_code == ResourceLoader.THREAD_LOAD_FAILED or status_code == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		status.text = "Falha ao carregar o menu"
		set_process(false)
		return

	# O progresso do ResourceLoader quase nunca chega em 1.0 sozinho.
	var load_value = _progress[0] if _progress.size() > 0 else 0.0
	if status_code == ResourceLoader.THREAD_LOAD_LOADED:
		load_value = 1.0

	var time_value := clampf(_elapsed / min_time, 0.0, 1.0)
	var target := minf(load_value, time_value) * 100.0
	var speed := 180.0 if target >= 100.0 else 60.0
	bar.value = move_toward(bar.value, target, speed * delta)

	if status_code == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= min_time and bar.value >= 99.9:
		_done = true
		bar.value = 100.0
		_go_to_menu()

func _go_to_menu() -> void:
	var packed: PackedScene = ResourceLoader.load_threaded_get(main_menu_path)
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.MainMenu
	get_tree().change_scene_to_packed(packed)
