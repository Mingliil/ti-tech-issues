class_name PCDeliveryOrder
extends Node
## Uma encomenda a caminho. Vive na cena do jogo (e não na interface), então a peça chega
## mesmo que o jogador feche o computador antes. Depois do tempo de entrega, cria a peça:
##   1) no PCDeliveryPoint, se houver;  2) senão, na frente do player;  3) senão, em (0, 1, 0).

var item: PCShopItem
var delay: float = 3.0


## Registra uma compra. A peça aparece depois de 'delivery_time' segundos.
static func place_order(tree: SceneTree, shop_item: PCShopItem, delivery_time: float) -> void:
	var point := tree.get_first_node_in_group("pc_delivery_point") as Node3D
	var player := tree.get_first_node_in_group("PLAYER") as Node3D
	var host: Node = null
	if point != null:
		host = point.get_parent()
	elif player != null:
		host = player.get_parent()
	if host == null:
		host = tree.current_scene if tree.current_scene != null else tree.root

	var order := PCDeliveryOrder.new()
	order.item = shop_item
	order.delay = delivery_time
	host.add_child(order)


func _ready() -> void:
	if delay <= 0.0:
		_deliver.call_deferred()
		return
	await get_tree().create_timer(delay, false).timeout
	_deliver()


func _deliver() -> void:
	var part: PCPart = null
	if item.scene != null:
		part = item.scene.instantiate() as PCPart
	if part == null:
		part = PCPart.new()
	part.data = item.data  # antes do add_child: o bloco de teste usa o tipo da peça
	if item.defect_chance > 0.0 and randf() < item.defect_chance:
		part.fault = item.defect_type

	var tree := get_tree()
	var point := tree.get_first_node_in_group("pc_delivery_point") as Node3D
	var player := tree.get_first_node_in_group("PLAYER") as Node3D
	var pos := Vector3(0.0, 1.0, 0.0)
	if point != null:
		var spread := 0.0
		if point is PCDeliveryPoint:
			spread = (point as PCDeliveryPoint).spread
		pos = point.global_position + Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))
	elif player != null:
		pos = player.global_position - player.global_transform.basis.z * 1.2 + Vector3.UP * 1.0

	get_parent().add_child(part)
	part.global_position = pos
	part.rotation.y = randf() * TAU

	if player != null and player.has_method("playFlavourText"):
		player.playFlavourText("Entrega chegou: %s." % item.display_name())
	queue_free()
