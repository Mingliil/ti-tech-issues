extends Window

@onready var sectionButton: PackedScene = preload("uid://dl6aq24f52gcu")


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func redrawWindow() -> void:
	pass




func salvarConfigs()->void:
	pass

func _on_close_requested() -> void:
	queue_free()
	pass # Replace with function body.
