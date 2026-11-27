extends Node3D

@export var Backgrounds: Array[PackedScene]
var backGroundNode: Node3D = null
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	loadBG()
	pass # Replace with function body.
func loadBG()->void:
	var scene = Backgrounds[randi_range(-1,Backgrounds.size())].instantiate()
	add_child(scene)
	backGroundNode = get_node("BackGround")
	backGroundNode.get_node("Camera").current = true
