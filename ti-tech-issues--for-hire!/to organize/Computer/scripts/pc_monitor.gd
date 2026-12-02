class_name PCMonitor
extends Node3D
## Monitor do computador. Mostra o que o PCCase estiver "enviando":
## apagado, sem sinal, tela do POST (hardware detectado), erro de disco ou sistema iniciado.
##
## Coloque este script num Node3D na frente da tela. Opcionalmente, atribua 'screen_mesh'
## (a malha da tela) para ela mudar de cor. O texto é um Label3D criado automaticamente.

## Se vazio, usa o primeiro PCCase da cena (grupo "pc_case").
@export var pc: PCCase
@export var screen_mesh: MeshInstance3D
## Posição do texto em relação a este nó (tire-o um pouco para frente da tela).
@export var label_offset: Vector3 = Vector3(0.0, 0.0, 0.006)
@export var text_pixel_size: float = 0.0006
@export var text_font_size: int = 32
@export var text_width_px: float = 700.0

var _label: Label3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_label = Label3D.new()
	_label.position = label_offset
	_label.pixel_size = text_pixel_size
	_label.font_size = text_font_size
	_label.width = text_width_px
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.modulate = Color(0.85, 1.0, 0.85)
	add_child(_label)

	if screen_mesh != null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		screen_mesh.material_override = _mat

	if pc == null:
		pc = get_tree().get_first_node_in_group("pc_case") as PCCase
	if pc != null:
		pc.power_changed.connect(func(_is_on: bool) -> void: _refresh())
		pc.boot_finished.connect(func(_r: PCBootReport) -> void: _refresh())
		pc.setup_changed.connect(_refresh)
		pc.part_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var text := ""
	var color := Color.BLACK

	if pc == null or pc.power_state == PCCase.PowerState.OFF:
		pass  # monitor apagado
	elif not pc.has_video_signal():
		if pc.video_cable != PCCase.VideoCable.DISCONNECTED:
			text = "SEM SINAL\nVerifique o cabo de vídeo."
			color = Color(0.05, 0.05, 0.08)
	elif pc.power_state == PCCase.PowerState.BOOTING:
		text = "\n".join(pc.report.bios_lines)
		color = Color(0.02, 0.02, 0.02)
	else:
		match pc.report.screen:
			PCBootReport.Screen.DESKTOP:
				text = "Sistema operacional iniciado.\nBem-vindo!"
				color = Color(0.10, 0.30, 0.60)
			PCBootReport.Screen.NO_BOOT_DEVICE:
				text = "\n".join(pc.report.bios_lines)
				text += "\n\nNo bootable device.\nInsira um disco com sistema operacional."
				color = Color(0.02, 0.02, 0.02)

	_label.text = text
	if _mat != null:
		_mat.albedo_color = color
