class_name PCCase
extends RigidBody3D
## O computador. Reúne os encaixes (PCSlot), guarda o estado (tomada, painel lateral,
## cabo de vídeo, energia), aplica as regras de montagem e roda a simulação de boot.
##
## Sinais úteis para missões/desafios:
##   boot_finished(report)  -> report.is_ok() / report.result / report.culprit
##   part_changed           -> algo foi instalado ou removido
##   power_changed(is_on)   -> ligou / desligou
@export var obj_vars: ObjectVariables
signal message(text: String)
signal part_changed
signal setup_changed
signal power_changed(is_on: bool)
signal boot_finished(report: PCBootReport)

enum PowerState { OFF, BOOTING, ON }
enum VideoCable { DISCONNECTED, GPU_PORT, MOTHERBOARD_PORT }

@export var computer_name: String = "Computador"

@export_group("Estado inicial")
@export var plugged_in: bool = false
@export var panel_open: bool = true
@export var video_cable: VideoCable = VideoCable.GPU_PORT

@export_group("Cena")
## (Opcional) tampa lateral: some quando o painel está aberto; fechada, bloqueia o acesso.
@export var side_panel: Node3D

@export_group("Regras")
## Não deixa instalar/remover peças com o computador ligado.
@export var block_hotswap: bool = true
## Fantasma verde/laranja nos encaixes mostrando se a peça segurada é compatível.
## Desligue para o jogador ter que descobrir a compatibilidade sozinho.
@export var show_compatibility_hints: bool = true
@export_range(0.5, 10.0, 0.1) var post_time: float = 2.5
## Mostra as mensagens (ex.: "Instale antes: Placa-mãe") com o playFlavourText do player.
@export var forward_messages_to_player: bool = true
## Mostra defeitos e diagnóstico reais na interface (para testar).
@export var debug_show_faults: bool = false
## Sorteia uma peça instalada para quebrar assim que a cena começa (desafio aleatório).
@export var random_fault_on_start: bool = false
@export var random_fault_type: PCPart.Fault = PCPart.Fault.DEAD

var power_state: PowerState = PowerState.OFF
var report: PCBootReport = null
var slots: Array[PCSlot] = []

var _boot_id: int = 0
var _last_msg: String = ""
var _last_msg_ms: int = 0
var _handler: Node = null
var _next_scan_ms: int = 0
var _inspector: Node = null


func _ready() -> void:
	add_to_group("pc_case")
	for n in find_children("*", "Area3D", true, false):
		if n is PCSlot:
			slots.append(n as PCSlot)
	_apply_panel()
	message.connect(_forward_message)
	if random_fault_on_start:
		_inject_after_assembly()


func _physics_process(_delta: float) -> void:
	if slots.is_empty():
		return
	var held := get_held_part()
	for s in slots:
		s.tick(held)


# ==== Consulta de peças ============================================================

func get_part(type: PCPartData.PartType) -> PCPart:
	for s in slots:
		if s.part != null and s.part.data != null and s.part.data.part_type == type:
			return s.part
	return null


func get_installed_parts() -> Array[PCPart]:
	var out: Array[PCPart] = []
	for s in slots:
		if s.part != null:
			out.append(s.part)
	return out


## Quebra uma peça instalada que esteja boa (para desafios). Devolve a peça sorteada.
func inject_random_fault(fault: PCPart.Fault = PCPart.Fault.DEAD) -> PCPart:
	var healthy: Array[PCPart] = []
	for p in get_installed_parts():
		if p.fault == PCPart.Fault.NONE:
			healthy.append(p)
	if healthy.is_empty():
		return null
	var victim: PCPart = healthy.pick_random()
	victim.fault = fault
	return victim


# ==== Regras de montagem (usadas pelos PCSlot) =======================================

func check_access(_slot: PCSlot) -> String:
	if not panel_open:
		return "Abra o painel lateral do gabinete primeiro."
	if block_hotswap and power_state != PowerState.OFF:
		return "Desligue o computador antes de mexer nas peças!"
	return ""


func check_compatibility(_slot: PCSlot, p: PCPart) -> String:
	var d := p.data
	var mb := get_part(PCPartData.PartType.MOTHERBOARD)
	match d.part_type:
		PCPartData.PartType.CPU:
			if mb != null and not mb.data.supports_socket(d.socket):
				return "O soquete da CPU (%s) não é o mesmo da placa-mãe (%s)." % [d.socket, mb.data.socket]
		PCPartData.PartType.RAM:
			if mb != null and mb.data.memory_type != "" and d.memory_type != mb.data.memory_type:
				return "Esta memória é %s, mas a placa-mãe usa %s." % [d.memory_type, mb.data.memory_type]
		PCPartData.PartType.COOLER:
			var cpu := get_part(PCPartData.PartType.CPU)
			if cpu != null and not d.supports_socket(cpu.data.socket):
				return "Este cooler não é compatível com o soquete %s." % cpu.data.socket
	return ""


## Entre os encaixes que aceitam a peça e estão sobrepondo ela, o mais próximo.
func best_slot_for(p: PCPart) -> PCSlot:
	var best: PCSlot = null
	var best_d := INF
	for s in slots:
		if s.part != null or not s.has_candidate(p):
			continue
		if s.check_install(p) != "":
			continue
		var d := s.global_position.distance_squared_to(p.global_position)
		if d < best_d:
			best_d = d
			best = s
	return best


func on_part_installed(slot: PCSlot, p: PCPart, silent: bool = false) -> void:
	if power_state == PowerState.OFF:
		report = null
	if not silent:
		notify("%s instalado em %s." % [p.display_name(), slot.slot_name])
	part_changed.emit()


func on_part_removed(slot: PCSlot, p: PCPart) -> void:
	if power_state == PowerState.OFF:
		report = null
	notify("%s removido de %s." % [p.display_name(), slot.slot_name])
	part_changed.emit()


# ==== Controles (chamados pelos PCControl e pela interface) ===========================

func press_power() -> void:
	match power_state:
		PowerState.BOOTING:
			return
		PowerState.ON:
			_power_off()
			notify("Computador desligado.")
			setup_changed.emit()
		PowerState.OFF:
			_start_boot()


func toggle_power_cable() -> void:
	plugged_in = not plugged_in
	notify("Cabo de energia conectado na tomada." if plugged_in else "Cabo de energia desconectado da tomada.")
	if not plugged_in and power_state != PowerState.OFF:
		_power_off()
	setup_changed.emit()


func toggle_side_panel() -> void:
	set_panel_open(not panel_open)
	notify("Painel lateral aberto." if panel_open else "Painel lateral fechado.")


func set_panel_open(open: bool) -> void:
	panel_open = open
	_apply_panel()
	setup_changed.emit()


## Desconectado -> placa de vídeo -> placa-mãe -> desconectado...
func cycle_video_cable() -> void:
	video_cable = (((video_cable as int) + 1) % 3) as VideoCable
	match video_cable:
		VideoCable.DISCONNECTED:
			notify("Cabo de vídeo desconectado.")
		VideoCable.GPU_PORT:
			notify("Cabo de vídeo conectado na placa de vídeo.")
		VideoCable.MOTHERBOARD_PORT:
			notify("Cabo de vídeo conectado na placa-mãe.")
	setup_changed.emit()


func open_inspector() -> void:
	if is_instance_valid(_inspector):
		return
	var ui := PCInspectorUI.new()
	add_child(ui)
	ui.open(self)
	_inspector = ui


## O monitor está recebendo imagem agora?
func has_video_signal() -> bool:
	if power_state == PowerState.OFF or report == null:
		return false
	match video_cable:
		VideoCable.GPU_PORT:
			return report.video_gpu
		VideoCable.MOTHERBOARD_PORT:
			return report.video_onboard
	return false


func notify(text: String) -> void:
	var now := Time.get_ticks_msec()
	if text == _last_msg and now - _last_msg_ms < 1500:
		return
	_last_msg = text
	_last_msg_ms = now
	message.emit(text)


# ==== Boot ==================================================================================

func _start_boot() -> void:
	var parts := get_installed_parts()
	for p in parts:
		p.roll_boot()
	report = PCSimulator.simulate(parts, plugged_in)

	if not report.powers_on:
		notify("Você apertou o botão de ligar, mas nada aconteceu.")
		boot_finished.emit(report)
		setup_changed.emit()
		return

	_boot_id += 1
	var id := _boot_id
	power_state = PowerState.BOOTING
	power_changed.emit(true)
	setup_changed.emit()

	# Desliga antes de terminar o POST (ex.: fonte fraca demais)
	if not report.stays_on and report.shutdown_delay <= post_time:
		await _wait(report.shutdown_delay)
		if id != _boot_id:
			return
		_power_off()
		boot_finished.emit(report)
		setup_changed.emit()
		return

	await _wait(post_time)
	if id != _boot_id:
		return
	power_state = PowerState.ON
	boot_finished.emit(report)
	setup_changed.emit()

	if not report.stays_on:
		await _wait(maxf(report.shutdown_delay - post_time, 0.0))
		if id != _boot_id:
			return
		_power_off()
		notify("O computador desligou sozinho.")
		setup_changed.emit()


func _power_off() -> void:
	_boot_id += 1  # cancela qualquer boot em andamento
	power_state = PowerState.OFF
	power_changed.emit(false)


func _wait(seconds: float) -> void:
	# process_always = false: congela junto com o jogo quando estiver pausado
	await get_tree().create_timer(seconds, false).timeout


func _inject_after_assembly() -> void:
	await get_tree().create_timer(0.5, false).timeout
	inject_random_fault(random_fault_type)


# ==== Painel lateral ==========================================================================

func _apply_panel() -> void:
	if side_panel == null:
		return
	side_panel.visible = not panel_open
	_set_collisions(side_panel, not panel_open)


func _set_collisions(node: Node, enabled: bool) -> void:
	if node is CollisionShape3D:
		(node as CollisionShape3D).set_deferred("disabled", not enabled)
	for c in node.get_children():
		_set_collisions(c, enabled)


# ==== Integração com o InteractHdlr e o player =================================================

## Peça que o jogador está segurando (lê 'grabbed_object' do InteractHdlr.gd).
## O InteractHdlr é detectado sozinho (pelo nome do arquivo) ou pelo grupo "interact_handler".
func get_held_part() -> PCPart:
	var h := _get_handler()
	if h == null:
		return null
	var g = h.get("grabbed_object")
	if is_instance_valid(g):
		return g as PCPart
	return null


func _get_handler() -> Node:
	if is_instance_valid(_handler):
		return _handler
	_handler = get_tree().get_first_node_in_group("interact_handler")
	if _handler == null and Time.get_ticks_msec() >= _next_scan_ms:
		_next_scan_ms = Time.get_ticks_msec() + 2000
		for n in get_tree().root.find_children("*", "Node3D", true, false):
			var s = n.get_script()
			if s != null and s.resource_path.get_file() == "InteractHdlr.gd":
				_handler = n
				n.add_to_group("interact_handler")
				break
	return _handler


func _forward_message(text: String) -> void:
	if not forward_messages_to_player:
		return
	var player = get_tree().get_first_node_in_group("PLAYER")
	if player != null and player.has_method("playFlavourText"):
		player.playFlavourText(text)
