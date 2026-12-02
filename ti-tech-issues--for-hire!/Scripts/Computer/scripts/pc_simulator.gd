class_name PCSimulator
extends RefCounted
## Lógica pura (sem nós de cena) de "o que acontece quando se aperta o botão de ligar".
## Recebe as peças instaladas e devolve um PCBootReport.
##
## Ordem das verificações (a primeira que falha define o resultado):
##   tomada > fonte > placa-mãe > consumo > CPU > RAM > vídeo > disco > cooler (superaquecimento)
## Vários defeitos ao mesmo tempo aparecem em sequência: o jogador conserta um e
## descobre o próximo, como na vida real.


static func simulate(parts: Array[PCPart], plugged_in: bool) -> PCBootReport:
	var rep := PCBootReport.new()

	var psu := _first(parts, PCPartData.PartType.PSU)
	var mb := _first(parts, PCPartData.PartType.MOTHERBOARD)
	var cpu := _first(parts, PCPartData.PartType.CPU)
	var cooler := _first(parts, PCPartData.PartType.COOLER)
	var gpu := _first(parts, PCPartData.PartType.GPU)
	var rams := _all(parts, PCPartData.PartType.RAM)
	var storages := _all(parts, PCPartData.PartType.STORAGE)

	# --- 1) Energia -------------------------------------------------------------
	if not plugged_in:
		return _fail(rep, PCBootReport.Result.NO_POWER, null,
			"Nada acontece: sem luzes e sem ventoinhas.",
			"O computador não está ligado na tomada.")
	if psu == null:
		return _fail(rep, PCBootReport.Result.NO_PSU, null,
			"Nada acontece: sem luzes e sem ventoinhas.",
			"Não há fonte de alimentação instalada.")
	if not psu.is_functional():
		return _fail(rep, PCBootReport.Result.PSU_FAILED, psu,
			"Nada acontece: sem luzes e sem ventoinhas.",
			"A fonte (%s) está queimada e não entrega energia." % psu.display_name())
	if mb == null:
		return _fail(rep, PCBootReport.Result.NO_MOTHERBOARD, null,
			"Nada acontece ao apertar o botão.",
			"Não há placa-mãe instalada.")
	if not mb.is_functional():
		return _fail(rep, PCBootReport.Result.MOTHERBOARD_FAILED, mb,
			"Nada acontece ao apertar o botão.",
			"A placa-mãe (%s) está queimada." % mb.display_name())

	# A partir daqui, algo liga (luzes/ventoinhas).
	rep.powers_on = true

	# --- 2) Consumo x capacidade da fonte -----------------------------------------
	var draw := 0
	for p in parts:
		if p != psu and p.data != null:
			draw += p.data.watts
	if draw > psu.data.watts:
		rep.stays_on = false
		rep.shutdown_delay = 1.5
		return _fail(rep, PCBootReport.Result.OVERLOAD, psu,
			"O computador liga por um instante e desliga logo em seguida.",
			"Consumo estimado (%d W) maior que a capacidade da fonte (%d W)." % [draw, psu.data.watts])

	# --- 3) CPU ---------------------------------------------------------------------
	var no_post := "As ventoinhas giram, mas a tela fica sem sinal."
	if cpu == null:
		return _fail(rep, PCBootReport.Result.NO_CPU, null, no_post,
			"Não há processador instalado.")
	if not cpu.is_functional():
		return _fail(rep, PCBootReport.Result.CPU_FAILED, cpu, no_post,
			"O processador (%s) está queimado." % cpu.display_name())
	if not mb.data.supports_socket(cpu.data.socket):
		return _fail(rep, PCBootReport.Result.NO_CPU, cpu, no_post,
			"O processador é incompatível com o soquete da placa-mãe.")

	# --- 4) Memória RAM ---------------------------------------------------------------
	var good_ram: Array[PCPart] = []
	for r in rams:
		var type_ok: bool = mb.data.memory_type == "" or r.data.memory_type == mb.data.memory_type
		if r.is_functional() and type_ok:
			good_ram.append(r)
	if good_ram.is_empty():
		rep.beeps = "1 bipe longo, repetido (problema de memória)"
		var ram_culprit: PCPart = null
		var ram_result := PCBootReport.Result.NO_RAM
		if not rams.is_empty():
			ram_culprit = rams[0]
			ram_result = PCBootReport.Result.RAM_FAILED
		return _fail(rep, ram_result, ram_culprit, no_post,
			"Nenhum módulo de memória funcional foi detectado.")
	for r in good_ram:
		rep.ram_gb += r.data.capacity_gb

	# --- 5) Vídeo -----------------------------------------------------------------------
	var gpu_ok := gpu != null and gpu.is_functional()
	# Com placa de vídeo funcionando, a saída da placa-mãe costuma ficar desativada.
	var onboard_ok := cpu.data.has_integrated_graphics and mb.data.has_video_output and not gpu_ok
	rep.video_gpu = gpu_ok
	rep.video_onboard = onboard_ok

	# --- 6) Disco ---------------------------------------------------------------------------
	rep.bios_lines.append("CPU: %s" % cpu.display_name())
	rep.bios_lines.append("Memória: %d GB (%d módulo(s))" % [rep.ram_gb, good_ram.size()])
	if gpu_ok:
		rep.bios_lines.append("Vídeo: placa de vídeo dedicada")
	elif onboard_ok:
		rep.bios_lines.append("Vídeo: integrado")
	else:
		rep.bios_lines.append("Vídeo: nenhum detectado")

	var can_boot := false
	var any_storage := false
	var bad_storage: PCPart = null
	for s in storages:
		if s.is_functional():
			any_storage = true
			rep.bios_lines.append("Disco: %s (%d GB)" % [s.display_name(), s.data.capacity_gb])
			if s.data.has_os:
				can_boot = true
		elif bad_storage == null:
			bad_storage = s
	if not any_storage:
		rep.bios_lines.append("Disco: nenhum detectado")
	rep.screen = PCBootReport.Screen.DESKTOP if can_boot else PCBootReport.Screen.NO_BOOT_DEVICE

	# --- 7) Temperatura ---------------------------------------------------------------------
	if cooler == null or not cooler.is_functional():
		rep.stays_on = false
		rep.shutdown_delay = 12.0
		rep.symptoms.append("Funciona por alguns segundos e depois desliga sozinho.")
		rep.diagnosis = "Sem cooler funcionando, a CPU superaquece e o PC desliga por proteção."
		rep.culprit = cooler
		rep.result = PCBootReport.Result.OVERHEAT
		return rep

	# --- 8) Resultado final -----------------------------------------------------------------
	if not gpu_ok and not onboard_ok:
		rep.symptoms.append("O computador parece funcionar (luzes, ventoinhas), mas a tela fica sem sinal.")
		rep.diagnosis = "Nenhuma saída de vídeo funcional: placa de vídeo ausente ou queimada e sem vídeo integrado."
		rep.culprit = gpu
		rep.result = PCBootReport.Result.NO_VIDEO
		return rep
	if not can_boot:
		rep.symptoms.append("A tela mostra um erro dizendo que nenhum disco de boot foi encontrado.")
		rep.diagnosis = "Nenhum disco funcional com sistema operacional foi encontrado."
		rep.culprit = bad_storage
		rep.result = PCBootReport.Result.NO_BOOT_DEVICE
		return rep

	rep.symptoms.append("O computador liga normalmente e o sistema operacional carrega.")
	rep.result = PCBootReport.Result.OK
	return rep


static func _fail(rep: PCBootReport, result: PCBootReport.Result, culprit: PCPart,
		symptom: String, diagnosis: String) -> PCBootReport:
	rep.result = result
	rep.culprit = culprit
	rep.symptoms.append(symptom)
	rep.diagnosis = diagnosis
	return rep


static func _first(parts: Array[PCPart], type: PCPartData.PartType) -> PCPart:
	for p in parts:
		if p.data != null and p.data.part_type == type:
			return p
	return null


static func _all(parts: Array[PCPart], type: PCPartData.PartType) -> Array[PCPart]:
	var out: Array[PCPart] = []
	for p in parts:
		if p.data != null and p.data.part_type == type:
			out.append(p)
	return out
