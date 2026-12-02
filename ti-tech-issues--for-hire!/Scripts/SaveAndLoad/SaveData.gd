extends Resource
class_name SaveDataResource

@export_group("FileHeader")
@export var SaveSlot: int = -1
@export var SaveName: String
@export var SaveTime: String
@export var CurrentPlace: String
@export var MoneyAmount: float = 0
@export var Reputation: float = 0
@export var Gamemode: String
@export var InGameTime: String = "00:00:00"

@export_group("FileHiddenData")
@export var LastTimePlayed: String
@export var LastPlayedSave: bool = true
@export var SaveDataDateCreated: String 
@export var PlayerPos: Vector3
@export var PlayerInv: InventoryData
@export var PlayerSanity: float = 100.00
@export var ConfigData: GameConfigurationData
@export var current_scene_path: String
