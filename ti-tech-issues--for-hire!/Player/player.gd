extends CharacterBody3D
 
const WALK_SPEED: float = 5.0
const CROUCH_SPEED: float = 2.5
const RUN_SPEED: float = 8.0
const AIR_ACCEL: float = 12.0 # how fast the player can steer while in the air (m/s²)
const JUMP_VELOCITY: float = 4.5
const NORMAL_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = NORMAL_HEIGHT / 2
const BOB_BLEND_SPEED: float = 8.0 # quão rápido a tremida entra/sai (maior = mais rápido)
const LEAN_ATTACK_SPEED: float = 18.0 # how fast the camera moves toward the lean target
 
enum ActionType {Right, Left, ScrollUp, ScrollDown, F}
enum States {Interagindo, Normal, NoMenu}
 
@export var Inventory: InventoryData
@export var selectedInvSlot: int = 1
 
@export_group("Head Bob")
@export var bob_enabled: bool = true
## Altura da tremida em metros. Valores pequenos (0.02 a 0.05) ficam sutis.
@export_range(0.0, 0.15, 0.005) var bob_amplitude: float = 0.035
## Velocidade da tremida. Maior = passos mais rápidos.
@export_range(0.5, 6.0, 0.1) var bob_frequency: float = 2.4
 
@export_group("Move Lean")
@export var lean_enabled: bool = true
## How far (in meters) the camera shifts per m/s of speed gained when you start moving.
@export_range(0.0, 0.03, 0.001) var lean_strength: float = 0.008
## Maximum shift in meters.
@export_range(0.0, 0.15, 0.005) var lean_max: float = 0.06
## How slowly the camera drifts back to center. Lower = slower return.
@export_range(0.5, 10.0, 0.1) var lean_return_speed: float = 2.0
@export_group("")
 
# preload é resolvido em tempo de compilação, então const é o certo (não precisa de @onready)
const InvSlot: PackedScene = preload("uid://b7wrcxuqymh4u")
const flavourText: PackedScene = preload("uid://ch8xv1204camr")
const PauseMenu: PackedScene = preload("uid://c6258yrwafblg")
 
@onready var handSprite: MeshInstance3D = $Head/MeshInstance3D
@onready var head: Node3D = $Head
@onready var HUD: Control = $HUD
@onready var invNode: HBoxContainer = $HUD/Panel/Inv
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
 
var SPEED: float = WALK_SPEED
var currentState: States
var is_crouching: bool = false
var pause_menu_instance: Node = null
var state_before_pause = null # GeralGameHndl.GameState saved when pausing, restored on resume
 
# Head bob
var bob_time: float = 0.0
var bob_intensity: float = 0.0
var bob_offset: Vector3 = Vector3.ZERO
 
# Move lean
var lean_target: Vector3 = Vector3.ZERO   # where the camera wants to be (decays slowly to zero)
var lean_offset: Vector3 = Vector3.ZERO   # where the camera is (chases lean_target quickly)
var applied_lean: Vector3 = Vector3.ZERO  # what is currently added to head.position
var prev_intended_speed: float = 0.0
 
 
func _ready() -> void:
	currentState = States.Normal
	# A paused node doesn't receive _input, so the pause toggle listens at the window level
	# (this signal keeps firing while the tree is paused)
	get_window().window_input.connect(_on_window_input)
	# Run action: if it isn't in the Input Map yet, create it bound to Shift
	# (define "correr" in Project Settings > Input Map to use a different key)
	if not InputMap.has_action("correr"):
		InputMap.add_action("correr")
		var run_key := InputEventKey.new()
		run_key.physical_keycode = KEY_SHIFT
		InputMap.action_add_event("correr", run_key)
	# Duplica o shape para não alterar o recurso compartilhado ao agachar
	collision_shape.shape = collision_shape.shape.duplicate()
	for i in Inventory.Size:
		var slot = InvSlot.instantiate()
		invNode.add_child(slot)
		slot.setSlot(i + 1)
 
 
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
 
	# Durante interação o input é zerado, assim o player freia em vez de continuar deslizando
	var input_dir := Vector2.ZERO
	if currentState != States.Interagindo:
		if Input.is_action_just_pressed("pulo") and is_on_floor():
			velocity.y = JUMP_VELOCITY
		input_dir = Input.get_vector("esquerda", "direita", "frente", "tras")
 
	# Target speed: crouch > run > walk. Running needs movement input.
	if is_crouching:
		SPEED = CROUCH_SPEED
	elif input_dir != Vector2.ZERO and Input.is_action_pressed("correr"):
		SPEED = RUN_SPEED
	else:
		SPEED = WALK_SPEED
 
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if direction:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)
	elif direction:
		# In the air: steer gradually and never lose the speed the jump started with
		var h_vel := Vector2(velocity.x, velocity.z)
		var air_speed := maxf(SPEED, h_vel.length())
		var target := Vector2(direction.x, direction.z) * air_speed
		h_vel = h_vel.move_toward(target, AIR_ACCEL * delta)
		velocity.x = h_vel.x
		velocity.z = h_vel.y
	# In the air with no input: velocity.x/z are left untouched, so the momentum is kept
	_check_lean_kick()
	move_and_slide()
 
 
# _process (e não _physics_process) para a tremida ficar suave em qualquer taxa de FPS
func _process(delta: float) -> void:
	_update_head_bob(delta)
	_update_move_lean(delta)
 
 
func _update_head_bob(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := bob_enabled and currentState != States.Interagindo and is_on_floor() and speed > 0.1
 
	# Parado e já assentado: não mexe no Head (não briga com outros scripts que movam a câmera)
	if not moving and bob_intensity == 0.0:
		return
 
	bob_intensity = move_toward(bob_intensity, 1.0 if moving else 0.0, delta * BOB_BLEND_SPEED)
	if moving:
		bob_time += delta * speed # a fase avança com a velocidade: agachado = passos mais lentos
 
	var phase := bob_time * bob_frequency
	# Bobs a bit more when running and a bit less when crouching
	var amp := bob_amplitude * clampf(speed / WALK_SPEED, 0.5, 1.4)
	var new_offset := Vector3(
		cos(phase * 0.5) * amp * 0.5, # leve balanço lateral (1 ciclo a cada 2 passos)
		sin(phase) * amp,             # sobe e desce (1 ciclo por passo)
		0.0
	) * bob_intensity
 
	# Aplica só a diferença, então continua funcionando se outro script mudar a posição base do Head
	head.position += new_offset - bob_offset
	bob_offset = new_offset
 
 
# Called every physics tick, right before move_and_slide().
# When the player gains speed (starting to move), pushes the camera toward the movement direction.
# It uses the *intended* speed, so pressing against a wall doesn't re-trigger it every frame.
func _check_lean_kick() -> void:
	var h_vel := Vector3(velocity.x, 0.0, velocity.z)
	var speed := h_vel.length()
	var gained := speed - prev_intended_speed
	prev_intended_speed = speed
	if not lean_enabled or gained <= 0.1 or not is_on_floor():
		return
	# World direction -> player local space (the same space as head.position)
	var local_dir := global_basis.inverse() * (h_vel / speed)
	lean_target += local_dir * gained * lean_strength
	lean_target = lean_target.limit_length(lean_max)
 
 
func _update_move_lean(delta: float) -> void:
	if lean_target == Vector3.ZERO and lean_offset == Vector3.ZERO:
		return # idle: don't touch the Head
 
	# The target drifts back to center slowly; the camera chases it quickly (smooth start, slow return)
	lean_target = lean_target.lerp(Vector3.ZERO, 1.0 - exp(-lean_return_speed * delta))
	lean_offset = lean_offset.lerp(lean_target, 1.0 - exp(-LEAN_ATTACK_SPEED * delta))
 
	# Snap to exactly zero when negligible so we stop touching the Head
	if lean_target.length_squared() < 1e-8 and lean_offset.length_squared() < 1e-8:
		lean_target = Vector3.ZERO
		lean_offset = Vector3.ZERO
 
	# Apply only the difference, so it stacks with the head bob (and any other script moving the Head)
	head.position += lean_offset - applied_lean
	applied_lean = lean_offset
 
 
func _input(event: InputEvent) -> void:
	# Movimento do mouse é o evento mais frequente e não interessa aqui
	if event is InputEventMouseMotion:
		return
 
	# Seleção de slot pelas teclas 1..9 (e teclado numérico)
	if event is InputEventKey and event.pressed and not event.echo:
		_select_slot_from_key(event.physical_keycode)
 
	# Agachar (só mexe no shape quando o estado muda)
	if event.is_action_pressed("control"):
		set_crouch(true)
	elif event.is_action_released("control"):
		set_crouch(false)
 
	# Ações do item. Usa o próprio evento (event.is_action_pressed) em vez de
	# Input.is_action_just_pressed, que ficava true para todos os eventos do mesmo frame
	if event.is_action_pressed("ItemAction"):
		useItemFunction(Input.is_action_pressed("altAction"), ActionType.F)
	elif event.is_action_pressed("clickEsq"):
		useItemFunction(Input.is_action_pressed("altAction"), ActionType.Left)
	elif event.is_action_pressed("clickDir"):
		useItemFunction(Input.is_action_pressed("altAction"), ActionType.Right)
	elif event is InputEventMouseButton and event.pressed:
		# A roda do mouse gera "pressed" e "released"; só o pressed conta
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				useItemFunction(false, ActionType.ScrollUp)
			MOUSE_BUTTON_WHEEL_DOWN:
				useItemFunction(false, ActionType.ScrollDown)
 
	if event.is_action_pressed("soltar"):
		DropItem()
 
 
func _on_window_input(event: InputEvent) -> void:
	if not event.is_action_pressed("escape"):
		return
	if currentState == States.Normal:
		pause_game()
	elif currentState == States.NoMenu:
		resume_game()
 
 
# Freezes the whole game: every node with the default (Pausable) process mode stops
# _process/_physics_process/_input, and the physics server stops too (RigidBodies freeze).
func pause_game() -> void:
	if GeralGameHndl.CurrentGameState == GeralGameHndl.GameState.Loading:
		return # don't pause in the middle of a scene load
	state_before_pause = GeralGameHndl.CurrentGameState
	GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Paused
	currentState = States.NoMenu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 
	pause_menu_instance = PauseMenu.instantiate()
	# The menu is the only thing that must keep working while paused
	pause_menu_instance.process_mode = Node.PROCESS_MODE_ALWAYS
	HUD.add_child(pause_menu_instance)
 
	get_tree().paused = true
 
 
# Public on purpose: a "Resume" button in the pause menu can call this on the player
func resume_game() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(pause_menu_instance):
		pause_menu_instance.queue_free()
	pause_menu_instance = null
	currentState = States.Normal
	if state_before_pause != null:
		GeralGameHndl.CurrentGameState = state_before_pause
	else:
		GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Normal
	state_before_pause = null
 
 
func set_crouch(crouching: bool) -> void:
	if crouching == is_crouching:
		return
	is_crouching = crouching
	collision_shape.shape.height = CROUCH_HEIGHT if crouching else NORMAL_HEIGHT
 
 
func _select_slot_from_key(keycode: int) -> void:
	var slot := 0
	if keycode >= KEY_1 and keycode <= KEY_9:
		slot = keycode - KEY_1 + 1
	elif keycode >= KEY_KP_1 and keycode <= KEY_KP_9:
		slot = keycode - KEY_KP_1 + 1
	if slot >= 1 and slot <= Inventory.Size:
		selectedInvSlot = slot
 
 
func playFlavourText(NewText: String) -> void:
	# Guarda a instância em vez de procurar por nome (o nome muda se já existir um igual)
	var ft = flavourText.instantiate()
	HUD.add_child(ft)
	ft.get_node("MarginContainer/Label").text = NewText
 
 
# Slot preferido: o selecionado, se estiver livre. Senão, o primeiro livre. -1 se cheio.
func _find_free_slot() -> int:
	if not Inventory.ItenSlot.has(selectedInvSlot):
		return selectedInvSlot
	for s in range(1, Inventory.Size + 1):
		if not Inventory.ItenSlot.has(s):
			return s
	return -1
 
 
func getItemToInventory(Item: Node3D) -> void:
	if not ("itemVars" in Item):
		return
	var slot_number := _find_free_slot()
	if slot_number == -1:
		playFlavourText("Inventário cheio")
		return
	var itemvar: ItemData = Item.itemVars
	Inventory.InvItens.append(itemvar)
	Inventory.ItenSlot.append(slot_number)
	invNode.get_child(slot_number - 1).setIcon(itemvar.ItemSprite)
	Item.queue_free()
 
 
func DropItem() -> void:
	var i := getSelectedItem()
	if i == -1:
		return
	var resPath: String = Inventory.InvItens[i].resource_path
	var itemRealObjload: PackedScene = load(resPath.get_slice("::", 0))
	var item: Node3D = itemRealObjload.instantiate()
	get_tree().root.add_child(item)
	item.global_position = getMouseWorldPosReturn(get_viewport().get_mouse_position(), 1.0)
	Inventory.InvItens.remove_at(i)
	Inventory.ItenSlot.remove_at(i)
	invNode.get_child(selectedInvSlot - 1).setIcon(null)
 
 
# Índice do item no slot selecionado, ou -1
func getSelectedItem() -> int:
	var i: int = Inventory.ItenSlot.find(selectedInvSlot)
	if i == -1 or not Inventory.InvItens[i]:
		return -1
	return i
 
 
## true se o InteractHdlr está com um objeto do mundo na mão.
func _is_holding_world_object() -> bool:
	var handler = get_tree().get_first_node_in_group("interact_handler")
	return handler != null and handler.grabbed_object != null
 
 
func useItemFunction(alt: bool, button: ActionType) -> void:
	if currentState == States.Interagindo:
		return
	# Segurando um objeto: botão direito (girar) e scroll (zoom) pertencem ao InteractHdlr
	if _is_holding_world_object() and (button == ActionType.Right or button == ActionType.ScrollUp or button == ActionType.ScrollDown):
		return
	var o := getSelectedItem()
	if o == -1:
		return
	var item = Inventory.InvItens[o]
	var funcScript = null
	for f in item.Funtions:
		if f.FunctionType == button and f.alternativeFunction == alt:
			# Cria o script do item só uma vez e só se alguma função combinar
			if funcScript == null:
				funcScript = item.Itemfunction.new()
			funcScript.callv(f.FunctionName, f.FunctionVars)
 
 
func getMouseWorldPosReturn(mouse: Vector2, DIST: float) -> Vector3:
	# O raycast antigo era executado e o resultado descartado (retornava sempre params.to)
	return get_viewport().get_camera_3d().project_position(mouse, DIST)
 
