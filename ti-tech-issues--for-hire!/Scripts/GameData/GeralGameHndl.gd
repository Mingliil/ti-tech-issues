extends Node
enum GameState {MainMenu, Loading, Normal, Paused, Interacting, Sleep}

@export var CurrentGameState: GameState = GameState.MainMenu
@export var currentSaveData: SaveDataResource
@export var currentConfigData: GameConfigurationData
