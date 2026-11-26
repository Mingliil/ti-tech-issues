extends Node
enum GameState {MainMenu, Loading, Normal, Paused, Interacting, Sleep}
@export var CurrentGameState: GameState = GameState.MainMenu
