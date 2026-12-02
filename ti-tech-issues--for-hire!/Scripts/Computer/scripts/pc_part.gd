class_name PCPart
extends RigidBody3D
## Uma peça de computador: pode ser pega, encaixada, removida e pode estar com defeito.
## Raiz da cena da peça = RigidBody3D com este script. Malha e colisão são opcionais:
## se a cena não tiver, um bloco colorido de teste (com o nome da peça) é criado.

enum Fault {
	NONE,          # funciona normalmente
	DEAD,          # queimada: nunca funciona
	INTERMITTENT,  # falha às vezes (sorteado toda vez que o PC é ligado)
}

@export var data: PCPartData
@export var fault: Fault = Fault.NONE
## Só para defeito intermitente: chance (0 a 1) de falhar a cada vez que o PC liga.
@export_range(0.0, 1.0, 0.05) var intermittent_chance: float = 0.5

## Lido pelo InteractHdlr.gd (pickable / interactble / FunctionName).
var obj_vars := ObjectVariables.new()
var current_slot: PCSlot = null
var works_this_boot: bool = true


func _ready() -> void:
	add_to_group("pc_part")
	obj_vars.pickable = true
	_refresh_interaction()
	_build_placeholder()


func display_name() -> String:
	return data.part_name if data != null else String(name)


## Chamado pelo PCCase a cada tentativa de ligar (sorteia o defeito intermitente).
func roll_boot() -> void:
	match fault:
		Fault.NONE:
			works_this_boot = true
		Fault.DEAD:
			works_this_boot = false
		Fault.INTERMITTENT:
			works_this_boot = randf() >= intermittent_chance


## A peça está funcionando agora?
func is_functional() -> bool:
	match fault:
		Fault.DEAD:
			return false
		Fault.INTERMITTENT:
			return works_this_boot
	return true


## Chamada pelo InteractHdlr (tecla "interagir") quando a peça está encaixada.
func pull_out() -> void:
	if current_slot != null:
		current_slot.eject()


# --- chamados pelo PCSlot -------------------------------------------------------

func on_installed(slot: PCSlot) -> void:
	current_slot = slot
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(slot.global_transform.basis.orthonormalized(), slot.global_position)
	_refresh_interaction()


func on_removed() -> void:
	current_slot = null
	freeze = false
	sleeping = false
	_refresh_interaction()


# --------------------------------------------------------------------------------

func _refresh_interaction() -> void:
	# Encaixada: dá para puxar com "interagir" (ou pegando, se o InteractHdlr for detectado).
	obj_vars.interactble = current_slot != null
	obj_vars.FunctionName = "pull_out" if current_slot != null else ""


func _build_placeholder() -> void:
	if data == null:
		return
	var has_mesh := false
	var has_shape := false
	for c in get_children():
		if c is MeshInstance3D:
			has_mesh = true
		elif c is CollisionShape3D:
			has_shape = true
	var size := PCPartData.default_size(data.part_type)
	if not has_mesh:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PCPartData.default_color(data.part_type)
		mi.material_override = mat
		add_child(mi)
		var label := Label3D.new()
		label.text = data.part_name
		label.font_size = 24
		label.pixel_size = 0.0008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(0.0, size.y * 0.5 + 0.03, 0.0)
		add_child(label)
	if not has_shape:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		add_child(cs)
