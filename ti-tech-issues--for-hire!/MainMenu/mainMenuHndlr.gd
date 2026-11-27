extends Node3D

@export var Backgrounds: Array[PackedScene]
@onready var MenuWindows: Control = $Control/MenuWindows
@export var buttonWindows: Array[PackedScene]

var backGroundNode: Node3D = null
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	loadBG()
	pass # Replace with function body.
func loadBG()->void:
	var scene = Backgrounds[randi_range(-1,Backgrounds.size()-1)].instantiate()
	add_child(scene)
	backGroundNode = get_node("BackGround")
	backGroundNode.get_node("Camera").current = true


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
