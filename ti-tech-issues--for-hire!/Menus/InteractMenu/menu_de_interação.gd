extends Control

@export var parentNode: Node
@export var ButtonsData: Array[InteractButtonData]
@export var buttonPreload := preload("uid://k8hywxh8sc6t")

func drawButtons(obj_vars: ObjectVariables)-> void:
	var buttonSlots = $MarginContainer/HBoxContainer/ButtonSlots
	for i in ButtonsData.size():
		var buttonInst: MarginContainer = buttonPreload.instantiate()
		if obj_vars.pickable or obj_vars.interactble or obj_vars.grabbable:
			buttonInst.get_child(0).text = ButtonsData[i].ButtonText
			buttonSlots.add_child(buttonInst)
