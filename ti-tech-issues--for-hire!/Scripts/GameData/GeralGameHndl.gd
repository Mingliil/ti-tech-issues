extends Node
enum GameState {MainMenu, Loading, Normal, Paused, Interacting, Sleep}

var CurrentGameState: GameState = GameState.MainMenu
var currentSaveData: SaveDataResource
