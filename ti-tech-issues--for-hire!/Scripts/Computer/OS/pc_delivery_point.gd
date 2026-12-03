class_name PCDeliveryPoint
extends Marker3D
## Ponto onde as compras da loja aparecem (uma caixa de entrega, a mesa, a porta...).
## Coloque em qualquer lugar da cena. Sem nenhum, as peças aparecem na frente do player.

## Variação aleatória (em metros) para as peças não nascerem empilhadas.
@export var spread: float = 0.2


func _ready() -> void:
	add_to_group("pc_delivery_point")
