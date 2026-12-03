extends Node3D
 
var sensibilidade :=0.5
enum States{Interagindo, Normal, NoMenu}
 
@onready var player = get_parent()
@export var originalPos: Vector3
 
# InteractHdlr (grupo "interact_handler"), guardado para não procurar a cada movimento do mouse
var _interact_handler: Node = null
 
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
 
func _input(event: InputEvent) -> void:
	if player.currentState == player.States.Normal:
		if event is InputEventMouseMotion:
			# Segurando um objeto e girando ele (botão direito): a câmera fica parada
			if _is_rotating_item():
				return
			get_parent().rotate_y(deg_to_rad(-event.relative.x*sensibilidade))
			rotate_x(deg_to_rad(-event.relative.y * sensibilidade))
			rotation.x = clamp(rotation.x,deg_to_rad(-90), deg_to_rad(90))
			originalPos = $Cam.position
	
 
func returnCameraPos()->void:
	$Cam.position = originalPos
 
 
func _is_rotating_item() -> bool:
	if not is_instance_valid(_interact_handler):
		_interact_handler = get_tree().get_first_node_in_group("interact_handler")
	return _interact_handler != null and _interact_handler.has_method("is_rotating") and _interact_handler.is_rotating()
 
