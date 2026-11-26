extends Node
const SAVE_PATH = "user://TIForHireSaveFile.json"

var saveNodes
var Player
func save():
	var save_dict = {
		"fileShowInfo":[
			{
				"SaveSlot":0,
				"SaveName":"",
				"SaveHours":0,
				"CurrentPlace":"",
				"MoneyAmount":0
			}],
		"filename" : get_scene_file_path(),
		"parent" : get_parent().get_path(),
		"pos_x" : Player.position.x, # Vector2 is not supported by JSON
		"pos_y" : Player.position.y
		
	}
	return save_dict
