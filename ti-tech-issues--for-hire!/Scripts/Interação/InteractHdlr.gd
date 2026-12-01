extends Node3D

var grabbed_object = null
var obj_looking = null
var mouse = Vector2()
var last_obj_looking = null
var IntOptPreload = preload("uid://co8futgwdr5dd")
var objOptName: NodePath = "IntOptionsRoot"
var player: CharacterBody3D
@export var grab_distance = 3
var pegar_obj = false
const DIST = 50 #Ray Max distance
var I = 300.0 #influence #export to make adjustable
var S = 20.0 #stiffness #export to make adjustable
var hold_counter: float = 0.0
var hold_time:float = 0.8
var loading = false
func _ready() -> void:
	player = get_tree().get_first_node_in_group("PLAYER")
	

func _process(delta: float) -> void:
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		loading = true
		await SceneLoader.load_finished
		loading = false
		return
	if grabbed_object:
		if grabbed_object is RigidBody3D:
			lift_item(grabbed_object,get_grab_position(),delta)
		else:
			grabbed_object.position = get_grab_position()
	if !obj_looking:
		if last_obj_looking:
			if last_obj_looking.get_node(objOptName):
				last_obj_looking.get_node(objOptName).queue_free()
	
	
	if Input.is_action_just_released("Pegar-segurar") and !GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Interacting:
		if hold_counter >= hold_time:
			if obj_looking:
				player.getItemToInventory(obj_looking)
		elif !pegar_obj:
			if obj_looking:
				grabbed_object = obj_looking
				if grabbed_object.get_node(objOptName):
					grabbed_object.get_node(objOptName).queue_free()
				if "obj_vars" in grabbed_object:
					if !obj_looking.obj_vars.pickable:
						grabbed_object = null
						pegar_obj = false
					else:
						pegar_obj = true
				else:
					grabbed_object = null
					pegar_obj = false
		else:
			grabbed_object = null
			pegar_obj = false
	if Input.is_action_just_pressed("interagir") and !GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Interacting and !grabbed_object:
		if obj_looking:
			if "obj_vars" in obj_looking:
				if obj_looking.obj_vars.interactble:
					var functionName = obj_looking.obj_vars.FunctionName
					if functionName:
						obj_looking.call(functionName)
	if Input.is_action_pressed("Pegar-segurar"):
		hold_counter += delta*3
	else:
		hold_counter = 0.0

func _input(event: InputEvent) -> void:
	if loading:
		await SceneLoader.load_finished
		loading = false
		return
	if !player:
		player = get_tree().get_first_node_in_group("PLAYER")
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Normal or GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.MainMenu:
		if event is InputEventMouseMotion:
			mouse = event.position
			get_mouse_world_pos(mouse)


func get_mouse_world_pos(mouse:Vector2):
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		return
	#The physics state of the world
	var space = get_world_3d().direct_space_state
	#start and end world positions for the ray
	var start = get_viewport().get_camera_3d().project_ray_origin(mouse)
	var end = get_viewport().get_camera_3d().project_position(mouse,DIST)
	#Params for 3D raycast
	#Alt var params = PhysicsRayQueryParameters3D.create(start,end)
	var params = PhysicsRayQueryParameters3D.new()
	params.from = start
	params.to = end
	#cast the ray using the space and return the results as a Dictionary
	var result = space.intersect_ray(params)
	if result.is_empty() == false:
		obj_looking = result.collider
		if "obj_vars" in obj_looking and !grabbed_object:
			if obj_looking.obj_vars.pickable or obj_looking.obj_vars.interactble:
				show_interact_options()
				last_obj_looking = obj_looking
		

func show_interact_options() -> void:
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Normal:
		if !obj_looking.get_node(objOptName) and GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Normal or GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.MainMenu:
			var i: Node = IntOptPreload.instantiate()
			obj_looking.add_child(i)
			objOptName = i.get_path()
		elif player.currentState == player.States.Interagindo:
			if obj_looking and obj_looking.get_node(objOptName):
				obj_looking.get_node(objOptName).queue_free()
		else:
			if last_obj_looking:
				if last_obj_looking != obj_looking:
					if last_obj_looking.get_node(objOptName):
						last_obj_looking.get_node(objOptName).queue_free()

#Get the position in the world you want to object to follow
func get_grab_position():
	return get_viewport().get_camera_3d().project_position(mouse,grab_distance)

func lift_item(item:RigidBody3D,target_position:Vector3,delta):
		#attach to objects to move
		var P = target_position - item.global_position
		var M = item.mass
		var V = item.linear_velocity
		var impulse = (I*P) - (S*M*V)
		item.apply_central_impulse(impulse * delta)

#func _process(delta: float) -> void:
	#if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		#loading = true
		#await SceneLoader.load_finished
		#loading = false
		#return
	#else:
		#loading = false
		#return
	#if grabbed_object:
		#if grabbed_object is RigidBody3D:
			#lift_item(grabbed_object,get_grab_position(),delta)
		#else:
			#grabbed_object.position = get_grab_position()
	#if !obj_looking:
		#if last_obj_looking:
			#if last_obj_looking.get_node(objOptName):
				#last_obj_looking.get_node(objOptName).queue_free()
	#
	#
	#if Input.is_action_just_released("Pegar-segurar") and player.currentState != player.States.Interagindo:
		#if hold_counter >= hold_time:
			#if obj_looking:
				#player.getItemToInventory(obj_looking)
		#elif !pegar_obj:
			#if obj_looking:
				#grabbed_object = obj_looking
				#if grabbed_object.get_node(objOptName):
					#grabbed_object.get_node(objOptName).queue_free()
				#if "obj_vars" in grabbed_object:
					#if !obj_looking.obj_vars.pickable:
						#grabbed_object = null
						#pegar_obj = false
					#else:
						#pegar_obj = true
				#else:
					#grabbed_object = null
					#pegar_obj = false
		#else:
			#grabbed_object = null
			#pegar_obj = false
	#if Input.is_action_just_pressed("interagir") and player.currentState != player.States.Interagindo and !grabbed_object:
		#if obj_looking:
			#if "obj_vars" in obj_looking:
				#if obj_looking.obj_vars.interactble:
					#var functionName = obj_looking.obj_vars.FunctionName
					#if functionName:
						#obj_looking.call(functionName)
	#if Input.is_action_pressed("Pegar-segurar"):
		#hold_counter += delta*3
	#else:
		#hold_counter = 0.0
#
#func _input(event: InputEvent) -> void:
	#if loading:
		#await SceneLoader.load_finished
		#loading = false
		#return
	#if !player:
		#player = get_tree().get_first_node_in_group("PLAYER")
	#if player.currentState == player.States.Normal: 
		#if event is InputEventMouseMotion:
			#mouse = event.position
			#get_mouse_world_pos(mouse)
	#elif obj_looking:
		#show_interact_options()
		#if obj_looking:
				#if obj_looking.get_node(objOptName):
					#obj_looking.get_node(objOptName).queue_free()
#
#func get_mouse_world_pos(mouse:Vector2):
	##The physics state of the world
	#var space = get_world_3d().direct_space_state
	##start and end world positions for the ray
	#var start = get_viewport().get_camera_3d().project_ray_origin(mouse)
	#var end = get_viewport().get_camera_3d().project_position(mouse,DIST)
	##Params for 3D raycast
	##Alt var params = PhysicsRayQueryParameters3D.create(start,end)
	#var params = PhysicsRayQueryParameters3D.new()
	#params.from = start
	#params.to = end
	##cast the ray using the space and return the results as a Dictionary
	#var result = space.intersect_ray(params)
	#if result.is_empty() == false:
		#obj_looking = result.collider
		#if "obj_vars" in obj_looking and !grabbed_object:
			#if obj_looking.obj_vars.pickable or obj_looking.obj_vars.interactble:
				#show_interact_options()
				#if last_obj_looking != obj_looking and last_obj_looking:
					#if last_obj_looking.get_node(objOptName):
						#last_obj_looking.get_node(objOptName).queue_free()
				#last_obj_looking = obj_looking
		#else:
			#obj_looking = null
			#if last_obj_looking:
				#if last_obj_looking.get_node(objOptName):
					#last_obj_looking.get_node(objOptName).queue_free()
	#elif last_obj_looking:
		#if last_obj_looking.get_node(objOptName):
			#last_obj_looking.get_node(objOptName).queue_free()
#
#func show_interact_options() -> void:
#
		#if !obj_looking.get_node(objOptName) and player.currentState == player.States.Normal:
			#obj_looking.add_child(IntOptPreload.instantiate())
		#elif player.currentState == player.States.Interagindo:
			#if obj_looking and obj_looking.get_node(objOptName):
				#obj_looking.get_node(objOptName).queue_free()
		#else:
			#if last_obj_looking:
				#if last_obj_looking != obj_looking:
					#if last_obj_looking.get_node(objOptName):
						#last_obj_looking.get_node(objOptName).queue_free()
			#pass
#
##Get the position in the world you want to object to follow
#func get_grab_position():
	#return get_viewport().get_camera_3d().project_position(mouse,grab_distance)
#
#func lift_item(item:RigidBody3D,target_position:Vector3,delta):
		##attach to objects to move
		#var P = target_position - item.global_position
		#var M = item.mass
		#var V = item.linear_velocity
		#var impulse = (I*P) - (S*M*V)
		#item.apply_central_impulse(impulse * delta)
