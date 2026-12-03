class_name PCOSAppShop
extends VBoxContainer
## App "Loja" do sistema operacional: lista as peças do catálogo, filtra por tipo e
## permite comprar. A compra desconta do PCWallet e cria uma PCDeliveryOrder, que faz
## a peça aparecer no ponto de entrega depois de alguns segundos.

var catalog: PCShopCatalog
var delivery_time: float = 3.0

var _filter: int = -1  # -1 = todas; senão, um PCPartData.PartType
var _list: VBoxContainer
var _balance: Label
var _status: Label


func setup(shop_catalog: PCShopCatalog, delivery_seconds: float) -> void:
	catalog = shop_catalog
	delivery_time = delivery_seconds
	add_theme_constant_override("separation", 8)

	# Cabeçalho: título + saldo
	var header := HBoxContainer.new()
	add_child(header)
	var title := _make_label("Peças para computador", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_balance = _make_label("", 18, Color(0.6, 1.0, 0.6))
	header.add_child(_balance)

	# Filtros por tipo (quebram de linha se faltar espaço)
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 4)
	filters.add_theme_constant_override("v_separation", 4)
	add_child(filters)
	var group := ButtonGroup.new()
	_add_filter(filters, group, "Todas", -1, true)
	for t in PCPartData.PartType.values():
		_add_filter(filters, group, PCPartData.type_label(t as PCPartData.PartType), t, false)

	# Lista de produtos
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	_status = _make_label("", 14, Color(1.0, 0.85, 0.4))
	add_child(_status)

	var wallet := PCWallet.get_instance()
	wallet.changed.connect(_update_balance)
	_update_balance(wallet.money)
	_rebuild_list()


func _add_filter(parent: Control, group: ButtonGroup, text: String, value: int, is_pressed: bool) -> void:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = is_pressed
	b.pressed.connect(_set_filter.bind(value))
	parent.add_child(b)


func _set_filter(value: int) -> void:
	_filter = value
	_rebuild_list()


func _rebuild_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	for item in catalog.items:
		if item == null or item.data == null:
			continue
		if _filter != -1 and item.data.part_type != _filter:
			continue
		_list.add_child(_make_row(item))


func _make_row(item: PCShopItem) -> Control:
	var panel := PanelContainer.new()
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	if item.data.icon != null:
		var tex := TextureRect.new()
		tex.texture = item.data.icon
		tex.custom_minimum_size = Vector2(48, 48)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tex)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(_make_label(item.display_name(), 16))
	var specs := PCPartData.type_label(item.data.part_type)
	if item.data.short_specs() != "":
		specs += " — " + item.data.short_specs()
	info.add_child(_make_label(specs, 13, Color(0.7, 0.8, 1.0)))
	if item.data.description != "":
		info.add_child(_make_label(item.data.description, 13, Color(0.75, 0.75, 0.75)))
	if item.is_used():
		info.add_child(_make_label("Peça usada, sem garantia.", 13, Color(1.0, 0.65, 0.3)))

	var buy_box := VBoxContainer.new()
	row.add_child(buy_box)
	buy_box.add_child(_make_label(PCWallet.format(item.price), 18, Color(0.6, 1.0, 0.6)))
	var buy := Button.new()
	buy.text = "Comprar"
	buy.pressed.connect(_buy.bind(item))
	buy_box.add_child(buy)
	return panel


func _buy(item: PCShopItem) -> void:
	if not PCWallet.get_instance().spend(item.price):
		_set_status("Saldo insuficiente para %s." % item.display_name(), Color(1.0, 0.5, 0.4))
		return
	PCDeliveryOrder.place_order(get_tree(), item, delivery_time)
	if delivery_time > 0.0:
		_set_status("Compra realizada! %s chega em cerca de %d s." % [item.display_name(), roundi(delivery_time)], Color(0.6, 1.0, 0.6))
	else:
		_set_status("Compra realizada! %s foi entregue." % item.display_name(), Color(0.6, 1.0, 0.6))


func _update_balance(money: int) -> void:
	_balance.text = "Saldo: " + PCWallet.format(money)


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _make_label(text: String, size: int = 16, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(280, 0)
	return l
