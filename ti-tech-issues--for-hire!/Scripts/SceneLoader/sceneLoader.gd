extends Node
signal proguess_changed(progresss)
signal load_finished

var loading_screen: PackedScene = preload("uid://cr3xfj4qb61cd")
var loaded_resource: PackedScene
var scene_path: String
var proguess: Array = []
var use_sub_threads: bool = true
var SpawnPos: Vector3
var playerPreload: PackedScene = preload("res://Player/Player.tscn")

# Caminhos que NÃO devem ser salvos como "lugar atual"
const MAIN_MENU_PATH := ["res://Menus/MainMenu/mainMenuScene.tscn", "uid://blfcxi8ht4voj"]  # ajuste se o caminho real for diferente


func _ready() -> void:
	set_process(false)

func load_scene(_scene_path: String, Pos: Vector3) -> void:
	GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Loading
	scene_path = _scene_path

	# Salva inventário E posição do player atual (se existir)
	if get_tree().get_first_node_in_group("PLAYER"):
		var SCENEPLAYER: CharacterBody3D = get_tree().get_first_node_in_group("PLAYER")
		GeralGameHndl.currentSaveData.PlayerInv = SCENEPLAYER.Inventory.duplicate(true)
		GeralGameHndl.currentSaveData.PlayerPos = SCENEPLAYER.global_position
	var new_load_screen = loading_screen.instantiate()
	add_child(new_load_screen)
	proguess_changed.connect(new_load_screen._on_proguess_changed)
	load_finished.connect(new_load_screen._on_load_finished)

	await new_load_screen.loading_screen_ready
	SpawnPos = Pos
	start_load()

func start_load() -> void:
	var state = ResourceLoader.load_threaded_request(scene_path, "", use_sub_threads)
	if state == OK:
		set_process(true)

func _process(delta: float) -> void:
	var load_status = ResourceLoader.load_threaded_get_status(scene_path, proguess)
	proguess_changed.emit(proguess[0])

	match load_status:
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, ResourceLoader.THREAD_LOAD_FAILED:
			set_process(false)
		
		ResourceLoader.THREAD_LOAD_LOADED:
			if is_instance_valid(get_tree().get_first_node_in_group("PLAYER")):
				get_tree().get_first_node_in_group("PLAYER").queue_free()
			get_tree().paused = false
			loaded_resource = ResourceLoader.load_threaded_get(scene_path)
			get_tree().change_scene_to_packed(loaded_resource)
			# Só salva a cena se NÃO for o menu principal
			if _is_main_menu(scene_path):
				GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.MainMenu
			else:
				GeralGameHndl.currentSaveData.current_scene_path = scene_path
				GeralGameHndl.currentSaveData.CurrentPlace = scene_path
				GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Normal
				var player: CharacterBody3D = playerPreload.instantiate()
				if GeralGameHndl.currentSaveData.PlayerInv:
					player.Inventory = GeralGameHndl.currentSaveData.PlayerInv.duplicate()
				player.position = SpawnPos
				player.get_node("Head/Cam").current = true
				get_tree().root.add_child(player)
			SaveNLoadHndlr.saveSave()
			load_finished.emit()
			set_process(false)  # importante: desliga o process

func _is_main_menu(path: String) -> bool:
	for menu_path in MAIN_MENU_PATH:
		if path.ends_with(menu_path.get_file()) or path == menu_path:
			return true
	return false
