extends Node
@onready var directory = DirAccess.open("user://")
var maxSavesSlots: int = 3
var allSaveFiles: Array[SaveDataResource]

func _ready() -> void:
	if !directory.dir_exists("saves"):
		directory.make_dir("saves")



func saveSave() ->void:
	
	if GeralGameHndl.currentSaveData.SaveSlot == -1:
		GeralGameHndl.currentSaveData.SaveSlot = DirAccess.get_files_at("user://saves").size()
	var SavePath = "user://saves/" + "SaveN%s" %GeralGameHndl.currentSaveData.SaveSlot +".tres"
	
	ResourceSaver.save(GeralGameHndl.currentSaveData, SavePath)
	

func readSaves() ->Array:
	return DirAccess.get_files_at("user://saves")
	
func LoadSave() ->void:
	pass
