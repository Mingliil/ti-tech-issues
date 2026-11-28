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

func loadBG()->void:
	var scene = Backgrounds[randi_range(-1,Backgrounds.size()-1)].instantiate()
	add_child(scene)
	backGroundNode = get_node("BackGround")
	backGroundNode.get_node("Camera").current = true

func loadButtons()->void:
	for i in ButtonsData.size():
		var button = ButtonPreload.instantiate()
		button.get_node("PanelContainer/Int").text = ButtonsData[i].ButtonName
		buttonSlots.add_child(button)

func new_save()->void:
	
	pass
func load_save()->void:
	
	pass
func continue_last_save()->void:
	
	pass
func options()->void:
	
	pass
func quit_game()->void:
	
	pass


func _on_sair_pressed() -> void:
	var window = buttonWindows[0].instantiate()
	add_child(window)
	pass # Replace with function body.
