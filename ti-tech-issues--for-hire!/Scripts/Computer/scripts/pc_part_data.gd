class_name PCPartData
extends Resource
## Especificações fixas de um MODELO de peça. Crie um .tres por modelo:
## FileSystem > botão direito > New Resource > PCPartData.
## O defeito NÃO fica aqui (fica em cada PCPart), então dois exemplares do mesmo
## modelo podem ter estados diferentes (um bom e um queimado, por exemplo).

enum PartType { MOTHERBOARD, CPU, COOLER, RAM, GPU, PSU, STORAGE }

@export var part_name: String = "Peça"
@export var part_type: PartType = PartType.CPU
@export_enum("Outtel","OPhotia","RNG","Zuringa","Kental","Mrigan","Vnoted","Queenston","AStorage","PointOn","SairCon","Minton","Micon") var part_brand: String
@export var icon: Texture2D

@export_group("Compatibilidade")
## CPU e placa-mãe: soquete (ex.: "AM4", "LGA1700").
## Cooler: lista separada por vírgula ("AM4,LGA1700"); vazio = serve em qualquer soquete.
@export_enum("PIN7290","PIN2400","PIN9200","RG3","RG4", "RG5") var socket: String = ""

## RAM e placa-mãe: tipo da memória (ex.: "DDR4").
@export var memory_type: String = ""

@export_group("Energia")
## Consumo em watts (CPU, GPU, RAM, disco...) ou, na fonte, a capacidade em watts.
@export var watts: int = 0

@export_group("Capacidades")
## RAM, VRAM e armazenamento: capacidade em GB.
@export var capacity_gb: int = 0
## Velocidade de transferência, MT/s
@export var transfer_rate: int = 0
## CPU: tem vídeo integrado?
@export var has_integrated_graphics: bool = false
## Placa-mãe: tem saída de vídeo (HDMI/DisplayPort) para o vídeo integrado da CPU?
@export var has_video_output: bool = false
## Armazenamento: tem sistema operacional instalado?
@export var has_os: bool = true


static func type_label(t: PartType) -> String:
	match t:
		PartType.MOTHERBOARD: return "Placa-mãe"
		PartType.CPU: return "Processador"
		PartType.COOLER: return "Cooler"
		PartType.RAM: return "Memória RAM"
		PartType.GPU: return "Placa de vídeo"
		PartType.PSU: return "Fonte"
		PartType.STORAGE: return "Armazenamento"
	return "Peça"


## Texto curto com as specs para mostrar na interface.
func short_specs() -> String:
	var bits := PackedStringArray()
	if socket != "":
		bits.append("soquete " + socket)
	if memory_type != "":
		bits.append(memory_type)
	if capacity_gb > 0:
		bits.append("%d GB" % capacity_gb)
	if watts > 0:
		bits.append("%d W" % watts)
	return ", ".join(bits)


## "Esta peça serve para o soquete 'other'?" Vazio em qualquer lado = compatível.
func supports_socket(other: String) -> bool:
	if socket.strip_edges() == "" or other.strip_edges() == "":
		return true
	for s in socket.split(","):
		if s.strip_edges() == other.strip_edges():
			return true
	return false


## Tamanho aproximado real (em metros) de cada tipo. Usado no bloco de teste das
## peças sem malha e no "fantasma" dos encaixes.
static func default_size(t: PartType) -> Vector3:
	match t:
		PartType.MOTHERBOARD: return Vector3(0.30, 0.02, 0.24)
		PartType.CPU: return Vector3(0.04, 0.008, 0.04)
		PartType.COOLER: return Vector3(0.09, 0.07, 0.09)
		PartType.RAM: return Vector3(0.135, 0.03, 0.008)
		PartType.GPU: return Vector3(0.30, 0.05, 0.12)
		PartType.PSU: return Vector3(0.15, 0.086, 0.14)
		PartType.STORAGE: return Vector3(0.10, 0.01, 0.07)
	return Vector3(0.05, 0.05, 0.05)


static func default_color(t: PartType) -> Color:
	match t:
		PartType.MOTHERBOARD: return Color(0.10, 0.45, 0.20)
		PartType.CPU: return Color(0.70, 0.70, 0.75)
		PartType.COOLER: return Color(0.35, 0.40, 0.55)
		PartType.RAM: return Color(0.20, 0.50, 0.80)
		PartType.GPU: return Color(0.15, 0.15, 0.18)
		PartType.PSU: return Color(0.25, 0.25, 0.25)
		PartType.STORAGE: return Color(0.60, 0.60, 0.30)
	return Color.WHITE
