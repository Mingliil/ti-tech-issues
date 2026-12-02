extends Control


@onready var exitButton: Button=$SairDoJogo




func _on_sair_do_jogo_pressed() -> void:
	SceneLoader.load_scene("res://Menus/MainMenu/mainMenuScene.tscn", Vector3(0,0,0))
	get_tree().paused = false
	queue_free()
	pass # Replace with function body.
