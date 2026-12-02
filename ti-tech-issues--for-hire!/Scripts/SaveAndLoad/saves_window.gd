extends Window

var SaveHeaderPreload: PackedScene = preload("uid://bpaqr8duxwdmt")
@onready var Saves: HBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/SavesSpot
func _ready() -> void:
	redrawSaves()

func redrawSaves()->void:
	for i in Saves.get_child_count():
		Saves.get_child(i).queue_free()
	var saves = SaveNLoadHndlr.readSaves()
	if saves.size() == 0:
		var label: Label = Label.new()
		label.text = "Nenhum Save Aqui!"
		label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0))
		Saves.add_child(label)
	else:
		for i in saves.size():
			var saveHeader = SaveHeaderPreload.instantiate()
			var saveSlot: String= saves[i].replace('.tres', '')
			var filepath: String = "user://saves/%s" %saves[i]
			saveHeader.get_node("PanelContainer/MarginContainer2/VBoxContainer/SaveSlot").text = saveSlot.replace("N"," ")
			var savefile: SaveDataResource = ResourceLoader.load(filepath)#FileAccess.open(filepath,FileAccess.READ)
			saveHeader.get_node("PanelContainer/MarginContainer2/VBoxContainer/SaveName").text = savefile.SaveName
			saveHeader.get_node("PanelContainer/MarginContainer2/VBoxContainer/Gamemode").text = savefile.Gamemode
			var desc: RichTextLabel = saveHeader.get_node("PanelContainer/MarginContainer2/VBoxContainer/RichTextLabel")
			desc.text = "Tempo de Jogo: %s\n" %savefile.SaveTime + "Lugar Atual: %s\n" %savefile.CurrentPlace + "Dinheiro: %s\n" %savefile.MoneyAmount + "Horário: %s\n" %savefile.InGameTime
			saveHeader.SaveFilePath = saves[i]
			saveHeader.WindowRoot = self
			Saves.add_child(saveHeader)

func _on_close_requested() -> void:
	queue_free()
	pass # Replace with function body.
