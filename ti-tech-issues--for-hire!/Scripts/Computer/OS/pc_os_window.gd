class_name PCOSWindow
extends PanelContainer
## Janela do sistema operacional: barra de título arrastável, botão de fechar e
## vem para a frente ao clicar. O conteúdo é qualquer Control (um "app").

signal closed

## Área de trabalho: limita onde a janela pode ser arrastada.
var bounds: Control = null

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO


func setup(window_title: String, content: Control, window_size: Vector2) -> void:
	custom_minimum_size = window_size
	size = window_size
	mouse_filter = Control.MOUSE_FILTER_STOP

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)

	# Barra de título
	var bar := PanelContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.16, 0.20, 0.32)
	bar_style.content_margin_left = 10
	bar_style.content_margin_right = 4
	bar_style.content_margin_top = 4
	bar_style.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", bar_style)
	bar.gui_input.connect(_on_title_input)
	box.add_child(bar)

	var row := HBoxContainer.new()
	bar.add_child(row)

	var title_label := Label.new()
	title_label.text = window_title
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(title_label)

	var close_button := Button.new()
	close_button.text = "X"
	close_button.pressed.connect(close_window)
	row.add_child(close_button)

	# Conteúdo
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	box.add_child(margin)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(content)


func close_window() -> void:
	closed.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		move_to_front()


func _on_title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_drag_offset = get_global_mouse_position() - global_position
			move_to_front()
	elif event is InputEventMouseMotion and _dragging:
		global_position = _clamp_to_bounds(get_global_mouse_position() - _drag_offset)


func _clamp_to_bounds(target: Vector2) -> Vector2:
	if bounds == null:
		return target
	var rect := bounds.get_global_rect()
	# Mantém pelo menos a barra de título dentro da área de trabalho
	target.x = clampf(target.x, rect.position.x - size.x + 100.0, rect.end.x - 100.0)
	target.y = clampf(target.y, rect.position.y, rect.end.y - 40.0)
	return target
