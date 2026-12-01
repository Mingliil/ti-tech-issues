extends Window

@onready var HeaderModoDeJogoPreload: PackedScene = preload("uid://d0e37l0mjvyx1")
@export var gamemodes: Array[GamemodeDataResource]
@onready var CaixaModos: HBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/Modos
@onready var NomeDoSave: PackedScene = preload("uid://co1qva1ug8cyo")
func _ready() -> void:
	for i in gamemodes.size():
		var header: MarginContainer = HeaderModoDeJogoPreload.instantiate()
		header.get_node("PanelContainer/MarginContainer2/VBoxContainer/ModoNome").text = gamemodes[i-1].Gamemode
		header.get_node("PanelContainer/MarginContainer2/VBoxContainer/RichTextLabel").text = gamemodes[i-1].GamemodeDesc
		header.get_node("PanelContainer/MarginContainer2/VBoxContainer/Selecionar").connect("pressed",func(): self.createNewSave(gamemodes[i-1]))
		CaixaModos.add_child(header)
		pass

func createNewSave(gamemode: GamemodeDataResource)-> void:
	GeralGameHndl.currentSaveData = SaveDataResource.new()
	GeralGameHndl.currentSaveData.Gamemode = gamemode.Gamemode
	for i in CaixaModos.get_child_count():
		CaixaModos.get_child(i-1).queue_free()
	$PanelContainer/MarginContainer/VBoxContainer/Label.queue_free()
	var GetSaveName = NomeDoSave.instantiate()
	var playerText: LineEdit =GetSaveName.get_node("PanelContainer/VBoxContainer/ModoDeJogo/LineEdit")
	playerText.connect("text_submitted",Callable(self, "startGame"))
	add_child(GetSaveName)
	
func startGame(saveName: String)->void:
	GeralGameHndl.currentSaveData.SaveName = saveName
	SaveNLoadHndlr.saveSave()
	if GeralGameHndl.currentSaveData.Gamemode == "Aprendiz":
		pass
	else:
		SceneLoader.load_scene("uid://cg7f0of57tlju", Vector3(0,0,0))
	
	print(GeralGameHndl.currentSaveData.Gamemode)

func _on_close_requested() -> void:
	queue_free()
	pass # Replace with function body.
