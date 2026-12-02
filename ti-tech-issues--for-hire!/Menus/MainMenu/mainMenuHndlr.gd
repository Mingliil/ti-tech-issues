extends Node3D

@export var Backgrounds: Array[PackedScene]
@export var ButtonsData: Array[ButtonData]
@onready var ButtonPreload: PackedScene=preload("uid://k8hywxh8sc6t")
@onready var MenuWindows: Control = $Control/MenuWindows
@export var buttonWindows: Array[PackedScene]

var backGroundNode: Node3D = null
@onready var hudMenu: Control = $Control
@onready var buttonSlots: VBoxContainer = $Control/MarginContainer/ButtonSlots

func _ready() -> void:
	loadBG()
	loadButtons()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func loadBG()->void:
	var scene = Backgrounds[randi_range(-1,Backgrounds.size()-1)].instantiate()
	add_child(scene)
	backGroundNode = get_node("BackGround")
	backGroundNode.get_node("Camera").current = true

func loadButtons()->void:
	var removeLoadandContinue = 0
	if SaveNLoadHndlr.readSaves().size() == 0:
		removeLoadandContinue = 2
	for i in ButtonsData.size()-removeLoadandContinue:
		var button = ButtonPreload.instantiate()
		var realbutton: Button = button.get_node("Int")
		realbutton.text = ButtonsData[i+removeLoadandContinue].ButtonName
		realbutton.connect("pressed",Callable(self, ButtonsData[i+removeLoadandContinue].ButtonFunc))
		buttonSlots.add_child(button)

func new_save()->void:
	quitOpenWindows()
	MenuWindows.add_child(buttonWindows[1].instantiate())
	

func load_save()->void:
	quitOpenWindows()
	var window = buttonWindows[2].instantiate()
	MenuWindows.add_child(window)
	pass
func continue_last_save()->void:
	quitOpenWindows()
	SaveNLoadHndlr.LoadSave("latest")
	pass
func options()->void:
	quitOpenWindows()
	var window = buttonWindows[3].instantiate()
	MenuWindows.add_child(window)
func creditos()->void:
	
	quitOpenWindows()
	pass
func quit_game()->void:
	quitOpenWindows()
	var window = buttonWindows[0].instantiate()
	MenuWindows.add_child(window)
	pass # Replace with function body.

func quitOpenWindows()->void:
	if MenuWindows.get_child_count()>0:
		for i in MenuWindows.get_child_count():
			MenuWindows.get_child(i).queue_free()
