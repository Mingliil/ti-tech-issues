extends Window

@export var playerCart: Array[StoreItemData]
@export var shopItems: Array[StoreItemData]


func _on_close_requested() -> void:
	queue_free()
	pass # Replace with function body.
