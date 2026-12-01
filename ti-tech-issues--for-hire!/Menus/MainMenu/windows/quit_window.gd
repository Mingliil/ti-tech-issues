extends Window



func _on_sim() -> void:
	get_tree().quit()
	pass # Replace with function body.


func _on_não() -> void:
	queue_free()
	pass # Replace with function body.


func _on_close_requested() -> void:
	queue_free()
	pass # Replace with function body.
