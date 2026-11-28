extends Node3D

@export var Backgrounds: Array[PackedScene]
@export var ButtonsData: Array[ButtonData]
@onready var ButtonPreload: PackedScene=preload("uid://k8hywxh8sc6t")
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
