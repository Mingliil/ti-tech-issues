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

func LoadSave(SaveFilePath: String) ->void:
	var save
	if SaveFilePath == "latest":
		var allSaves = readSaves()
		var modifiedTime: int = 0
		var LatestSave:String
		print(allSaves)
		for i in allSaves.size():
			if modifiedTime < FileAccess.get_modified_time("user://saves/%s" %allSaves[i]):
				modifiedTime = FileAccess.get_modified_time("user://saves/%s" %allSaves[i])
				LatestSave = "user://saves/%s"%allSaves[i]
		
		SaveFilePath = LatestSave
		save = ResourceLoader.load(SaveFilePath).duplicate(true)
	else:
		save = ResourceLoader.load(SaveFilePath).duplicate(true)
	GeralGameHndl.currentSaveData = save
	SceneLoader.load_scene(GeralGameHndl.currentSaveData.current_scene_path, GeralGameHndl.currentSaveData.PlayerPos)
	


func deleteSave(SaveFilePath: String)-> void:
	var dir = DirAccess.open("user://saves/")
	dir.remove(SaveFilePath)
