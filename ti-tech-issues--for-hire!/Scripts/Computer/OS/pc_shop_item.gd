class_name PCShopItem
extends Resource
## Um produto da loja: uma peça (PCPartData), o preço e, opcionalmente, a chance dela
## chegar com defeito (peça usada, mais barata e sem garantia).

@export var data: PCPartData
@export var price: int = 100
## (Opcional) cena da peça, com PCPart na raiz. Vazio = a peça é criada por código
## com o bloco colorido de teste.
@export var scene: PackedScene

@export_group("Peça usada")
## Chance (0 a 1) da peça chegar com defeito. 0 = peça nova.
@export_range(0.0, 1.0, 0.05) var defect_chance: float = 0.0
@export var defect_type: PCPart.Fault = PCPart.Fault.DEAD


static func make(part: PCPartData, cost: int, chance: float = 0.0,
		fault_type: PCPart.Fault = PCPart.Fault.DEAD) -> PCShopItem:
	var item := PCShopItem.new()
	item.data = part
	item.price = cost
	item.defect_chance = chance
	item.defect_type = fault_type
	return item


func is_used() -> bool:
	return defect_chance > 0.0


func display_name() -> String:
	var n := data.part_name if data != null else "?"
	return n + (" (usada)" if is_used() else "")
