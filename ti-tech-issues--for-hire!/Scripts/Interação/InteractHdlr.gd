extends Node3D
 
var grabbed_object = null
var obj_looking = null
var mouse = Vector2()
var IntOptPreload = preload("uid://co8futgwdr5dd")
var player: CharacterBody3D
 
@export_group("Grab")
## Distance (in meters) the object starts at when you grab it.
@export var grab_distance: float = 3.0
@export var min_grab_distance: float = 1.0
@export var max_grab_distance: float = 6.0
## How much each mouse wheel notch changes the distance.
@export var zoom_step: float = 0.3
## How fast the object glides to the new distance (higher = snappier).
@export var zoom_smoothing: float = 12.0
 
@export_group("Rotation")
## Radians of rotation per pixel of mouse movement (while holding right click).
@export var rotation_sensitivity: float = 0.01
## Cap on the spin speed (rad/s) so a fast flick doesn't send the object spinning wildly.
@export var max_rotation_speed: float = 20.0
@export_group("")
 
var pegar_obj = false
const DIST = 50 #Ray Max distance
var I = 300.0 #influence #export to make adjustable
var S = 20.0 #stiffness #export to make adjustable
var hold_counter: float = 0.0
var hold_time: float = 0.8
var loading = false
 
# Instância atual do IntOptions. Só existe uma por vez, presa ao objeto que está sendo olhado.
var options_node: Node = null
 
# Zoom do objeto segurado: _zoom_target é o que o scroll define, _zoom_distance é o valor suavizado
var _zoom_distance: float = 3.0
var _zoom_target: float = 3.0
 
# Rotação do objeto segurado (botão direito + mover o mouse)
var _rot_accum: Vector2 = Vector2.ZERO
var _rotating_body: RigidBody3D = null
 
 
func _ready() -> void:
	add_to_group("interact_handler")
	player = get_tree().get_first_node_in_group("PLAYER")
	_reset_zoom()
 
 
func _process(delta: float) -> void:
	# Enquanto carrega, não faz nada (sem await a cada frame)
	loading = GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading
	if loading:
		hide_interact_options()
		return
 
	# Se o objeto olhado foi apagado (ex.: foi pro inventário ou trocou de cena), limpa
	if not is_instance_valid(obj_looking):
		obj_looking = null
 
	if grabbed_object:
		_zoom_distance = lerpf(_zoom_distance, _zoom_target, 1.0 - exp(-zoom_smoothing * delta))
		if grabbed_object is RigidBody3D:
			lift_item(grabbed_object, get_grab_position(), delta)
		else:
			grabbed_object.position = get_grab_position()
 
	# Mostra/esconde o IntOptions todo frame de acordo com o estado atual
	update_interact_options()
 
	if Input.is_action_just_released("Pegar-segurar") and GeralGameHndl.CurrentGameState != GeralGameHndl.GameState.Interacting:
		if hold_counter >= hold_time:
			if obj_looking:
				player.getItemToInventory(obj_looking)
		elif !pegar_obj:
			if obj_looking and obj_looking.obj_vars.pickable:
				grabbed_object = obj_looking
				pegar_obj = true
				_reset_zoom()
		else:
			grabbed_object = null
			pegar_obj = false
 
	if Input.is_action_just_pressed("interagir") and GeralGameHndl.CurrentGameState != GeralGameHndl.GameState.Interacting and !grabbed_object:
		if obj_looking:
			if obj_looking.obj_vars.interactble:
				var functionName = obj_looking.obj_vars.FunctionName
				if functionName:
					obj_looking.call(functionName)
 
	if Input.is_action_pressed("Pegar-segurar"):
		hold_counter += delta * 3
	else:
		hold_counter = 0.0
 
 
func _input(event: InputEvent) -> void:
	if loading:
		return
	if !player:
		player = get_tree().get_first_node_in_group("PLAYER")
	var state = GeralGameHndl.CurrentGameState
	if state == GeralGameHndl.GameState.Normal or state == GeralGameHndl.GameState.MainMenu:
		if event is InputEventMouseMotion:
			# Girando o objeto: o movimento do mouse vira rotação (aplicada no _physics_process)
			# e o objeto fica parado no lugar (não atualiza a posição do mouse).
			if is_rotating():
				_rot_accum += event.relative
				get_viewport().set_input_as_handled()
				return
			mouse = event.position
			get_mouse_world_pos(mouse)
		elif grabbed_object and event is InputEventMouseButton and event.pressed:
			# Scroll com o objeto na mão: aproxima / afasta
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_target = clampf(_zoom_target + zoom_step, min_grab_distance, max_grab_distance)
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_target = clampf(_zoom_target - zoom_step, min_grab_distance, max_grab_distance)
				get_viewport().set_input_as_handled()
 
 
## true enquanto o jogador segura um objeto e mantém o botão direito apertado.
## Útil para o script de olhar com o mouse (câmera) não girar junto:
##   if handler.is_rotating(): return
func is_rotating() -> bool:
	return grabbed_object != null and Input.is_action_pressed("clickDir")
 
 
func _physics_process(delta: float) -> void:
	if loading:
		return
	if is_rotating() and is_instance_valid(grabbed_object):
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var rel := _rot_accum
			_rot_accum = Vector2.ZERO
			# Mouse para a direita gira em torno do "cima" da câmera; para baixo, em torno da "direita".
			# O vetor resultante tem a direção do eixo e o tamanho do ângulo (rad).
			var cam_basis := camera.global_transform.basis
			var axis_angle: Vector3 = (cam_basis.y * rel.x + cam_basis.x * rel.y) * rotation_sensitivity
			if grabbed_object is RigidBody3D:
				# Usa velocidade angular: a física respeita colisões enquanto gira
				_rotating_body = grabbed_object
				_rotating_body.angular_velocity = (axis_angle / delta).limit_length(max_rotation_speed)
			else:
				var angle := axis_angle.length()
				if angle > 0.0001:
					grabbed_object.global_rotate(axis_angle / angle, angle)
	else:
		_rot_accum = Vector2.ZERO
		# Parou de girar (soltou o botão ou largou o objeto): zera o giro que sobrou
		if is_instance_valid(_rotating_body):
			_rotating_body.angular_velocity = Vector3.ZERO
		_rotating_body = null
 
 
func _reset_zoom() -> void:
	_zoom_target = clampf(grab_distance, min_grab_distance, max_grab_distance)
	_zoom_distance = _zoom_target
 
 
func get_mouse_world_pos(mouse_pos: Vector2) -> void:
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		return
	var camera = get_viewport().get_camera_3d()
	if camera == null:
		return
	#The physics state of the world
	var space = get_world_3d().direct_space_state
	#start and end world positions for the ray
	var start = camera.project_ray_origin(mouse_pos)
	var end = camera.project_position(mouse_pos, DIST)
	var params = PhysicsRayQueryParameters3D.create(start, end)
	#cast the ray using the space and return the results as a Dictionary
	var result = space.intersect_ray(params)
 
	# obj_looking só guarda objetos "usáveis" (com obj_vars). Qualquer outra coisa vira null.
	if result.is_empty():
		obj_looking = null
		return
	var collider = result.collider
	if "obj_vars" in collider and collider.obj_vars != null:
		obj_looking = collider
	else:
		obj_looking = null
 
 
func can_interact_with(obj) -> bool:
	return obj.obj_vars.pickable or obj.obj_vars.interactble
 
 
func update_interact_options() -> void:
	var state = GeralGameHndl.CurrentGameState
	var state_ok = state == GeralGameHndl.GameState.Normal or state == GeralGameHndl.GameState.MainMenu
	if state_ok and obj_looking != null and grabbed_object == null and can_interact_with(obj_looking) and state != GeralGameHndl.GameState.MainMenu:
		show_interact_options(obj_looking)
	else:
		hide_interact_options()
 
 
func show_interact_options(target: Node) -> void:
	# Já está mostrando nesse mesmo objeto, não faz nada
	if is_instance_valid(options_node) and options_node.get_parent() == target:
		return
	# Estava em outro objeto: remove antes de criar o novo
	hide_interact_options()
	hide_interact_options()
	options_node = IntOptPreload.instantiate()
	var interactGUI = options_node.get_node("Sprite3D/SubViewport/InteractMenu")
	if target.obj_vars:
		interactGUI.drawButtons(target.obj_vars)
	
	target.add_child(options_node)
 
 
func hide_interact_options() -> void:
	if is_instance_valid(options_node):
		options_node.queue_free()
	options_node = null
 
 
#Get the position in the world you want to object to follow
func get_grab_position():
	return get_viewport().get_camera_3d().project_position(mouse, _zoom_distance)
 
 
func lift_item(item: RigidBody3D, target_position: Vector3, delta):
	#attach to objects to move
	var P = target_position - item.global_position
	var M = item.mass
	var V = item.linear_velocity
	var impulse = (I * P) - (S * M * V)
	item.apply_central_impulse(impulse * delta)
 
#extends Node3D
#
#var grabbed_object = null
#var obj_looking = null
#var mouse: Vector2
#var IntOptPreload = preload("uid://co8futgwdr5dd")
#var player: CharacterBody3D
#@export var grab_distance = 3
#var pegar_obj = false
#const DIST = 50 #Ray Max distance
#var I = 300.0 #influence #export to make adjustable
#var S = 20.0 #stiffness #export to make adjustable
#var hold_counter: float = 0.0
#var hold_time: float = 0.8
#var loading = false
#
## Instância atual do IntOptions. Só existe uma por vez, presa ao objeto que está sendo olhado.
#var options_node: Node = null
#
#
#func _ready() -> void:
	#player = get_tree().get_first_node_in_group("PLAYER")
#
#
#func _process(delta: float) -> void:
	## Enquanto carrega, não faz nada (sem await a cada frame)
	#loading = GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading
	#if loading:
		#hide_interact_options()
		#return
#
	## Se o objeto olhado foi apagado (ex.: foi pro inventário ou trocou de cena), limpa
	#if not is_instance_valid(obj_looking):
		#obj_looking = null
#
	#if grabbed_object:
		#if grabbed_object is RigidBody3D:
			#lift_item(grabbed_object, get_grab_position(), delta)
		#else:
			#grabbed_object.position = get_grab_position()
#
	## Mostra/esconde o IntOptions todo frame de acordo com o estado atual
	#if GeralGameHndl.CurrentGameState != GeralGameHndl.GameState.MainMenu:
		#update_interact_options()
	#
#
	#if Input.is_action_just_released("Pegar-segurar") and GeralGameHndl.CurrentGameState != GeralGameHndl.GameState.Interacting:
		#if hold_counter >= hold_time:
			#if obj_looking:
				#player.getItemToInventory(obj_looking)
		#elif !pegar_obj:
			#if obj_looking and obj_looking.obj_vars.pickable:
				#grabbed_object = obj_looking
				#pegar_obj = true
		#else:
			#grabbed_object = null
			#pegar_obj = false
#
	#if Input.is_action_just_pressed("interagir") and GeralGameHndl.CurrentGameState != GeralGameHndl.GameState.Interacting and !grabbed_object:
		#if obj_looking:
			#if obj_looking.obj_vars.interactble:
				#var functionName = obj_looking.obj_vars.FunctionName
				#if functionName:
					#obj_looking.call(functionName)
#
	#if Input.is_action_pressed("Pegar-segurar"):
		#hold_counter += delta * 3
	#else:
		#hold_counter = 0.0
#
#
#func _input(event: InputEvent) -> void:
	#if loading:
		#return
	#if !player:
		#player = get_tree().get_first_node_in_group("PLAYER")
	#var state = GeralGameHndl.CurrentGameState
	#if state == GeralGameHndl.GameState.Normal or state == GeralGameHndl.GameState.MainMenu:
		#if event is InputEventMouseMotion:
			#mouse = event.position
			#get_mouse_world_pos(mouse)
#
#
#func get_mouse_world_pos(mouse_pos: Vector2) -> void:
	#if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		#return
	#var camera = get_viewport().get_camera_3d()
	#if camera == null:
		#return
	##The physics state of the world
	#var space = get_world_3d().direct_space_state
	##start and end world positions for the ray
	#var start = camera.project_ray_origin(mouse_pos)
	#var end = camera.project_position(mouse_pos, DIST)
	#var params = PhysicsRayQueryParameters3D.create(start, end)
	##cast the ray using the space and return the results as a Dictionary
	#var result = space.intersect_ray(params)
#
	## obj_looking só guarda objetos "usáveis" (com obj_vars). Qualquer outra coisa vira null.
	#if result.is_empty():
		#obj_looking = null
		#return
	#var collider = result.collider
	#if "obj_vars" in collider and collider.obj_vars != null:
		#obj_looking = collider
	#else:
		#obj_looking = null
#
#
#func can_interact_with(obj) -> bool:
	#return obj.obj_vars.pickable or obj.obj_vars.interactble
#
#
#func update_interact_options() -> void:
	#var state = GeralGameHndl.CurrentGameState
	#var state_ok = state == GeralGameHndl.GameState.Normal or state == GeralGameHndl.GameState.MainMenu
	#if state_ok and obj_looking != null and grabbed_object == null and can_interact_with(obj_looking):
		#show_interact_options(obj_looking)
	#else:
		#hide_interact_options()
#
#
#func show_interact_options(target: Node) -> void:
	## Já está mostrando nesse mesmo objeto, não faz nada
	#if is_instance_valid(options_node) and options_node.get_parent() == target:
		#return
	## Estava em outro objeto: remove antes de criar o novo

#
#
#func hide_interact_options() -> void:
	#if is_instance_valid(options_node):
		#options_node.queue_free()
	#options_node = null
#
#
##Get the position in the world you want to object to follow
#func get_grab_position():
	#return get_viewport().get_camera_3d().project_position(mouse, grab_distance)
#
#
#func lift_item(item: RigidBody3D, target_position: Vector3, delta):
	##attach to objects to move
	#var P = target_position - item.global_position
	#var M = item.mass
	#var V = item.linear_velocity
	#var impulse = (I * P) - (S * M * V)
	#item.apply_central_impulse(impulse * delta)
