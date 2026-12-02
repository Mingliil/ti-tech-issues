extends MarginContainer


@onready var ButtonPreload: PackedScene = preload("uid://dl6aq24f52gcu")
@export var ButtonsData: Array[ButtonData]
@onready var buttonSlots: HBoxContainer = $PanelContainer/MarginContainer2/VBoxContainer/Buttons
@export var SaveFilePath: String
@export var WindowRoot: Node
func _ready() -> void:
	
	for i in ButtonsData.size():
		if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.MainMenu and ButtonsData[i].ButtonName == "Salvar":
			pass
		else:
			var button = ButtonPreload.instantiate()
			var realbutton: Button = button.get_node("Int")
			
			realbutton.text = ButtonsData[i].ButtonName
			
			realbutton.connect("pressed",Callable(self, ButtonsData[i].ButtonFunc))
			buttonSlots.add_child(button)

func carregar()->void:
	print("user://saves/%s"%SaveFilePath)
	
	SaveNLoadHndlr.LoadSave("user://saves/%s"%SaveFilePath)
	
func salvar()-> void:
	
	pass
func apagar()-> void:
	SaveNLoadHndlr.deleteSave(SaveFilePath)
	WindowRoot.redrawSaves()
	pass
