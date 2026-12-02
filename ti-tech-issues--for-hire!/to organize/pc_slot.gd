class_name PCSlot
extends Area3D
## Um encaixe do gabinete (placa-mãe, soquete da CPU, slot de RAM, baia da fonte...).
## Coloque como filho (em qualquer profundidade) de um PCCase e posicione onde a peça
## deve ficar. Se não tiver um CollisionShape3D, um é criado automaticamente.
##
## Como funciona para o jogador:
##  - segurando uma peça compatível, o encaixe mostra um "fantasma" (verde = serve);
##  - soltar a peça perto do encaixe faz ela encaixar sozinha;
##  - pegar uma peça encaixada (ou apertar "interagir" nela) puxa ela para fora.

signal part_installed(part: PCPart)
signal part_removed(part: PCPart)

@export var slot_name: String = "Encaixe"
@export var accepted_type: PCPartData.PartType = PCPartData.PartType.CPU
## Encaixes que precisam estar ocupados antes (ex.: o da CPU exige o da placa-mãe).
## Caminhos relativos a este nó, ex.: "../SlotPlacaMae".
@export var requires: Array[NodePath] = []
## Tamanho do fantasma. (0,0,0) = usa o tamanho padrão do tipo da peça.
@export var slot_size: Vector3 = Vector3.ZERO
## Folga (em metros) ao redor do encaixe em que soltar a peça faz ela encaixar.
@export var snap_margin: float = 0.04
## Força do "empurrãozinho" ao remover a peça.
@export var eject_impulse: float = 1.0

@export_group("Peça inicial (opcional)")
## Cena de uma peça (raiz PCPart) que já começa encaixada. Útil para PCs pré-montados.
@export var initial_part: PackedScene
## Se diferente de NONE, define o defeito dessa peça inicial.
@export var initial_fault: PCPart.Fault = PCPart.Fault.NONE

var part: PCPart = null
var pc: PCCase = null

var _candidates: Array[PCPart] = []   # peças sobrepondo a área do encaixe
var _required: Array[PCSlot] = []
var _warned: Dictionary = {}          # instance_id -> true (avisa só uma vez por peça)
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _next_eject_try_ms: int = 0


func _ready() -> void:
	add_to_group("pc_slot")
	monitoring = true
	monitorable = false
	pc = _find_case()
	if slot_size == Vector3.ZERO:
		slot_size = PCPartData.default_size(accepted_type)
	_setup_detection()
	_setup_ghost()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_late_setup.call_deferred()


func _late_setup() -> void:
	for path in requires:
		var s := get_node_or_null(path) as PCSlot
		if s != null:
			_required.append(s)
	_spawn_initial_part()


func is_empty() -> bool:
	return part == null


func has_candidate(p: PCPart) -> bool:
	return _candidates.has(p)


## Devolve "" se a peça pode ser encaixada aqui, ou o motivo (em português) se não puder.
func check_install(p: PCPart) -> String:
	if p.data == null:
		return "Esta peça não tem dados (PCPartData)."
	if part != null:
		return "%s já está ocupado." % slot_name
	if p.data.part_type != accepted_type:
		return "%s não encaixa em %s." % [p.display_name(), slot_name]
	if pc != null:
		var err := pc.check_access(self)
		if err != "":
			return err
	for s in _required:
		if s.is_empty():
			return "Instale antes: %s." % s.slot_name
	if pc != null:
		return pc.check_compatibility(self, p)
	return ""


## Devolve "" se a peça instalada pode ser removida agora, ou o motivo.
func check_eject() -> String:
	if part == null:
		return ""
	if pc != null:
		var err := pc.check_access(self)
		if err != "":
			return err
		for s in pc.slots:
			if s != self and s.part != null and s._required.has(self):
				return "Remova antes: %s." % s.slot_name
	return ""


## Encaixa a peça (sem checar regras: use check_install antes).
func install(p: PCPart, silent: bool = false) -> void:
	part = p
	p.on_installed(self)
	part_installed.emit(p)
	if pc != null:
		pc.on_part_installed(self, p, silent)


## Remove a peça. Devolve true se removeu.
func eject(force: bool = false) -> bool:
	if part == null:
		return false
	if not force:
		var err := check_eject()
		if err != "":
			_say(err)
			return false
	var p := part
	part = null
	p.on_removed()
	p.apply_central_impulse(global_transform.basis.y * eject_impulse * p.mass)
	part_removed.emit(p)
	if pc != null:
		pc.on_part_removed(self, p)
	return true


## Chamado todo frame de física pelo PCCase. 'held' = peça que o jogador está segurando.
func tick(held: PCPart) -> void:
	# 1) Encaixe ocupado: a peça acompanha o encaixe e pode ser puxada.
	if part != null:
		_ghost.visible = false
		var t := Transform3D(global_transform.basis.orthonormalized(), global_position)
		if not part.global_transform.is_equal_approx(t):
			part.global_transform = t
		if held == part:
			var now := Time.get_ticks_msec()
			if now >= _next_eject_try_ms and not eject():
				_next_eject_try_ms = now + 700
		return

	# 2) Encaixe vazio: fantasma quando o jogador segura uma peça do tipo certo.
	_update_ghost(held)

	# 3) Peças soltas por perto encaixam sozinhas.
	for p in _candidates:
		if not is_instance_valid(p) or p.current_slot != null:
			continue
		if p == held:
			_warned.erase(p.get_instance_id())
			continue
		var err := check_install(p)
		if err != "":
			_warn_once(p, err)
		elif pc == null or pc.best_slot_for(p) == self:
			install(p)
			return


# --------------------------------------------------------------------------------

func _find_case() -> PCCase:
	var n := get_parent()
	while n != null:
		if n is PCCase:
			return n as PCCase
		n = n.get_parent()
	return null


func _setup_detection() -> void:
	for c in get_children():
		if c is CollisionShape3D:
			return
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = slot_size + Vector3.ONE * snap_margin * 2.0
	cs.shape = box
	add_child(cs)


func _setup_ghost() -> void:
	_ghost = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = slot_size
	_ghost.mesh = box
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(0.3, 0.9, 1.0, 0.35)
	_ghost.material_override = _ghost_mat
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)


func _update_ghost(held: PCPart) -> void:
	var visible_now := false
	if held != null and held.data != null and held.data.part_type == accepted_type:
		visible_now = pc == null or pc.panel_open
		if visible_now:
			var color := Color(0.3, 0.9, 1.0, 0.35)  # neutro: tipo certo
			if pc == null or pc.show_compatibility_hints:
				if check_install(held) == "":
					color = Color(0.2, 1.0, 0.4, 0.40)  # verde: serve
				else:
					color = Color(1.0, 0.55, 0.15, 0.40)  # laranja: não serve (ainda)
			_ghost_mat.albedo_color = color
	_ghost.visible = visible_now


func _spawn_initial_part() -> void:
	if initial_part == null or part != null:
		return
	var p := initial_part.instantiate() as PCPart
	if p == null:
		push_warning("%s: 'initial_part' precisa ser uma cena com PCPart na raiz." % slot_name)
		return
	if initial_fault != PCPart.Fault.NONE:
		p.fault = initial_fault
	var host: Node = get_parent()
	if pc != null and pc.get_parent() != null:
		host = pc.get_parent()
	host.add_child(p)
	install(p, true)


func _warn_once(p: PCPart, text: String) -> void:
	# Só reclama se a peça for do tipo deste encaixe (evita spam com peças passando).
	if p.data == null or p.data.part_type != accepted_type:
		return
	var id := p.get_instance_id()
	if _warned.has(id):
		return
	_warned[id] = true
	_say(text)


func _say(text: String) -> void:
	if pc != null:
		pc.notify(text)


func _on_body_entered(body: Node3D) -> void:
	var p := body as PCPart
	if p != null and not _candidates.has(p):
		_candidates.append(p)


func _on_body_exited(body: Node3D) -> void:
	var p := body as PCPart
	if p != null:
		_candidates.erase(p)
		_warned.erase(p.get_instance_id())
