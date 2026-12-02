class_name PCInspectorUI
extends CanvasLayer
## Tela de inspeção do computador, montada inteiramente por código (nenhuma cena extra).
## Mostra o estado, as peças instaladas e os SINTOMAS observados na última tentativa de ligar,
## com botões para ligar, mexer na tomada, no painel lateral e no cabo de vídeo.
## Fecha com Esc ou com o botão "Fechar".
##
## Enquanto aberta, marca GeralGameHndl como Interacting e o player como Interagindo
## (o player para de andar) e libera o mouse; ao fechar, restaura tudo.

var _pc: PCCase
var _active: bool = false
var _prev_game_state = null
var _prev_player_state = null

var _status: Label
var _parts: Label
var _obs: Label
var _msg: Label
var _btn_power: Button
var _btn_plug: Button
var _btn_panel: Button
var _btn_video: Button


func open(pc: PCCase) -> void:
	_pc = pc
	layer = 50
	_build()
	_enter_interaction()
	pc.setup_changed.connect(_refresh)
	pc.part_changed.connect(_refresh)
	pc.message.connect(_on_message)
	_refresh()


func close() -> void:
	_leave_interaction()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("escape"):
		get_viewport().set_input_as_handled()
		close()


func _exit_tree() -> void:
	_leave_interaction()


# ==== Montagem da interface ====================================================

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var section_color := Color(0.6, 0.8, 1.0)
	_add_label(box, _pc.computer_name, 24)
	_add_label(box, "ESTADO", 13, section_color)
	_status = _add_label(box, "", 16)
	_add_label(box, "PEÇAS INSTALADAS", 13, section_color)
	_parts = _add_label(box, "", 16)
	_add_label(box, "O QUE VOCÊ OBSERVA", 13, section_color)
	_obs = _add_label(box, "", 16)
	_msg = _add_label(box, "", 15, Color(1.0, 0.85, 0.4))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_btn_power = _add_button(row, "Ligar", func() -> void: _pc.press_power())
	_btn_plug = _add_button(row, "Tomada", func() -> void: _pc.toggle_power_cable())
	_btn_panel = _add_button(row, "Painel lateral", func() -> void: _pc.toggle_side_panel())
	_btn_video = _add_button(row, "Cabo de vídeo", func() -> void: _pc.cycle_video_cable())
	_add_button(row, "Fechar", close)


func _add_label(parent: Control, text: String, size: int = 16, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640, 0)
	parent.add_child(l)
	return l


func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


# ==== Atualização =============================================================

func _refresh() -> void:
	if _pc == null:
		return

	var power_txt: String = ["Desligado", "Iniciando...", "Ligado"][_pc.power_state]
	var cable_txt: String = ["Desconectado", "Conectado na placa de vídeo", "Conectado na placa-mãe"][_pc.video_cable]
	_status.text = "Energia: %s\nTomada: %s\nPainel lateral: %s\nCabo de vídeo: %s" % [
		power_txt,
		"conectada" if _pc.plugged_in else "desconectada",
		"aberto" if _pc.panel_open else "fechado",
		cable_txt,
	]

	var part_lines := PackedStringArray()
	for s in _pc.slots:
		var txt := "vazio"
		if s.part != null:
			txt = s.part.display_name()
			if s.part.data != null and s.part.data.short_specs() != "":
				txt += " (%s)" % s.part.data.short_specs()
			if _pc.debug_show_faults and s.part.fault != PCPart.Fault.NONE:
				txt += "  [DEBUG: defeito]"
		part_lines.append("• %s: %s" % [s.slot_name, txt])
	_parts.text = "\n".join(part_lines)

	var obs := PackedStringArray()
	if _pc.power_state == PCCase.PowerState.BOOTING:
		obs.append("Iniciando...")
	elif _pc.report == null:
		obs.append("Ligue o computador para testar.")
	else:
		for sym in _pc.report.symptoms:
			obs.append("• " + sym)
		if _pc.report.beeps != "":
			obs.append("• Código de bipes: " + _pc.report.beeps)
		if _pc.debug_show_faults and _pc.report.diagnosis != "":
			obs.append("[DEBUG] " + _pc.report.diagnosis)
	_obs.text = "\n".join(obs)

	_btn_power.text = "Desligar" if _pc.power_state != PCCase.PowerState.OFF else "Ligar"
	_btn_plug.text = "Desconectar da tomada" if _pc.plugged_in else "Conectar na tomada"
	_btn_panel.text = "Fechar painel" if _pc.panel_open else "Abrir painel"


func _on_message(text: String) -> void:
	if _msg != null:
		_msg.text = text


# ==== Estado do jogo ===========================================================

func _enter_interaction() -> void:
	_active = true
	_prev_game_state = GeralGameHndl.CurrentGameState
	GeralGameHndl.CurrentGameState = GeralGameHndl.GameState.Interacting
	var player = get_tree().get_first_node_in_group("PLAYER")
	if player != null:
		_prev_player_state = player.currentState
		player.currentState = player.States.Interagindo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _leave_interaction() -> void:
	if not _active:
		return
	_active = false
	if _prev_game_state != null:
		GeralGameHndl.CurrentGameState = _prev_game_state
	var player = get_tree().get_first_node_in_group("PLAYER")
	if player != null and _prev_player_state != null:
		player.currentState = _prev_player_state
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
