extends SpotLight3D

@onready var flickerRandTime =$FlickerTimer
@onready var anims: AnimationPlayer = $LampAnims
@onready var soundEffects: AudioStreamPlayer3D =$"SoundEffects"
@export var flickers: Array[AudioStreamOggVorbis]
@export var AnimationName : Array[String]
func _ready() -> void:
	_on_flicker()

func _on_flicker() -> void:
	flickerRandTime.start(randi_range(10,30))
	soundEffects.stream = flickers[randi_range(0,2)]
	soundEffects.pitch_scale = randf_range(1,1.3)
	soundEffects.play()
	anims.play(AnimationName[randi_range(0,2)])
