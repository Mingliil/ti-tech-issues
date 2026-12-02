class_name PCInteractVars
extends RefCounted
## Mesmo "formato" de obj_vars que o InteractHdlr.gd já lê (pickable, interactble,
## FunctionName). Assim, peças, botões e gabinete funcionam com o seu sistema de
## interação atual sem precisar configurar nada na cena.

var pickable: bool = false
## (sic) o nome "interactble" precisa ser igual ao usado no InteractHdlr.gd
var interactble: bool = false
var FunctionName: String = ""
