class_name PCWallet
extends RefCounted
## Dinheiro do jogador (singleton simples, vale enquanto o jogo estiver aberto).
## Para ligar ao resto do jogo (missões, salário...): PCWallet.get_instance().add(100).
## Se você já tem um sistema de dinheiro, é só trocar esta classe pela sua.

signal changed(money: int)

static var _instance: PCWallet = null

var money: int = 1500


static func get_instance() -> PCWallet:
	if _instance == null:
		_instance = PCWallet.new()
	return _instance


static func format(amount: int) -> String:
	return "R$ %d" % amount


func can_afford(amount: int) -> bool:
	return money >= amount


func add(amount: int) -> void:
	money += amount
	changed.emit(money)


func set_money(amount: int) -> void:
	money = amount
	changed.emit(money)


## Gasta o valor. Devolve false (sem gastar nada) se não houver saldo.
func spend(amount: int) -> bool:
	if amount > money:
		return false
	money -= amount
	changed.emit(money)
	return true
