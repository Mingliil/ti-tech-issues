class_name PCControl
extends StaticBody3D
## Um ponto clicável do computador (com a tecla "interagir" do seu InteractHdlr).
## Use um StaticBody3D com colisão + este script, e escolha a ação:
##   POWER_BUTTON         botão de ligar/desligar
##   TOGGLE_SIDE_PANEL    abre/fecha o painel lateral (coloque numa alça que sempre fica visível)
##   TOGGLE_POWER_CABLE   liga/desliga o cabo na tomada
##   CYCLE_VIDEO_CABLE    troca o cabo de vídeo: desconectado > placa de vídeo > placa-mãe
##   OPEN_INSPECTOR       abre a tela de inspeção do computador (coloque no corpo do gabinete)

enum Action {
	POWER_BUTTON,
	TOGGLE_SIDE_PANEL,
	TOGGLE_POWER_CABLE,
	CYCLE_VIDEO_CABLE,
	OPEN_INSPECTOR,
}

@export var action: Action = Action.POWER_BUTTON
## Se vazio, usa o PCCase que for ancestral deste nó.
@export var pc: PCCase

## Lido pelo InteractHdlr.gd
@export var obj_vars : ObjectVariables


func _ready() -> void:
	obj_vars.pickable = false
	obj_vars.interactble = true
	obj_vars.FunctionName = "interact"
	if pc == null:
		var n := get_parent()
		while n != null and not (n is PCCase):
			n = n.get_parent()
		pc = n as PCCase
	if pc == null:
		push_warning("%s: PCControl sem PCCase (atribua 'pc' ou coloque-o dentro de um PCCase)." % name)


## Chamado pelo InteractHdlr (obj_vars.FunctionName).
func interact() -> void:
	if pc == null:
		return
	match action:
		Action.POWER_BUTTON:
			pc.press_power()
		Action.TOGGLE_SIDE_PANEL:
			pc.toggle_side_panel()
		Action.TOGGLE_POWER_CABLE:
			pc.toggle_power_cable()
		Action.CYCLE_VIDEO_CABLE:
			pc.cycle_video_cable()
		Action.OPEN_INSPECTOR:
			pc.open_inspector()
