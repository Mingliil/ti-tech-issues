extends MarginContainer


@onready var ButtonPreload: PackedScene = preload("uid://dl6aq24f52gcu")
@export var ButtonsData: Array[ButtonData]
@onready var buttonSlots: HBoxContainer = $PanelContainer/MarginContainer2/VBoxContainer/Buttons
@export var SaveFilePath: String
func _ready() -> void:
	for i in ButtonsData.size():
		var button = ButtonPreload.instantiate()
		
		var realbutton: Button = button.get_node("Int")
		realbutton.text = ButtonsData[i].ButtonName
		realbutton.connect("pressed",Callable(self, ButtonsData[i].ButtonFunc))
		buttonSlots.add_child(button)
		SaveFilePath = "user://saves/%s"%SaveFilePath



func carregar()->void:
	print(SaveFilePath)
	pass
func salvar()-> void:
	
	pass
func apagar()-> void:
	SaveNLoadHndlr.deleteSave(SaveFilePath)
	pass
