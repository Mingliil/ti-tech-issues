class_name PCBootReport
extends RefCounted
## Resultado de uma tentativa de ligar o computador (gerado pelo PCSimulator).
## Separa o que o JOGADOR observa (symptoms, beeps, bios_lines) do que é a causa real
## (diagnosis, culprit), para você poder esconder a resposta nos desafios.

enum Result {
	OK,
	NO_POWER,            # não está na tomada
	NO_PSU,              # sem fonte
	PSU_FAILED,          # fonte queimada
	NO_MOTHERBOARD,
	MOTHERBOARD_FAILED,
	OVERLOAD,            # fonte fraca demais para o consumo
	NO_CPU,
	CPU_FAILED,
	NO_RAM,
	RAM_FAILED,
	NO_VIDEO,            # roda, mas nenhuma saída de vídeo funciona
	NO_BOOT_DEVICE,      # sem disco funcional com sistema operacional
	OVERHEAT,            # sem cooler funcionando: desliga sozinho
}

enum Screen {
	NONE,
	NO_BOOT_DEVICE,
	DESKTOP,
}

var result: Result = Result.OK
## Algo acontece ao apertar o botão (luzes/ventoinhas)?
var powers_on: bool = false
## false = o PC desliga sozinho depois de 'shutdown_delay' segundos (contados desde que ligou).
var stays_on: bool = true
var shutdown_delay: float = 0.0
## Saída de vídeo da placa de vídeo / da placa-mãe está funcionando?
var video_gpu: bool = false
var video_onboard: bool = false
var screen: Screen = Screen.NONE
var ram_gb: int = 0
var vram_gb: int = 0
## O que o jogador percebe (sintomas).
var symptoms: PackedStringArray = PackedStringArray()
var beeps: String = ""
## Linhas que a BIOS mostraria na tela durante o POST (hardware detectado).
var bios_lines: PackedStringArray = PackedStringArray()

## A causa real (spoiler: mostre só em modo debug / na correção do desafio).
var diagnosis: String = ""
var culprit: PCPart = null


func is_ok() -> bool:
	return result == Result.OK
