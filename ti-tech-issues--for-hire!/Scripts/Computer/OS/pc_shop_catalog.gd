class_name PCShopCatalog
extends Resource
## Lista de produtos da loja. Você pode criar um .tres (New Resource > PCShopCatalog)
## e preencher 'items', ou usar o catálogo padrão (make_default), que já vem pronto
## para testes e inclui peças usadas (mais baratas e com chance de defeito).

@export var items: Array[PCShopItem] = []


static func make_default() -> PCShopCatalog:
	var cat := PCShopCatalog.new()
	var MB := PCPartData.PartType.MOTHERBOARD
	var CPU := PCPartData.PartType.CPU
	var COOLER := PCPartData.PartType.COOLER
	var RAM := PCPartData.PartType.RAM
	var GPU := PCPartData.PartType.GPU
	var PSU := PCPartData.PartType.PSU
	var STORAGE := PCPartData.PartType.STORAGE

	# Placas-mãe
	var mb_am4 := _part("Placa-mãe AM4 DDR4", MB, "Aceita processadores AM4 e memória DDR4. Tem saída de vídeo (HDMI).", 25, "AM4", "DDR4", 0, false, true)
	var mb_lga := _part("Placa-mãe LGA1700 DDR5", MB, "Aceita processadores LGA1700 e memória DDR5. Tem saída de vídeo (HDMI).", 30, "LGA1700", "DDR5", 0, false, true)
	cat.items.append(PCShopItem.make(mb_am4, 420))
	cat.items.append(PCShopItem.make(mb_lga, 800))

	# Processadores
	var cpu_am4 := _part("Processador 6 núcleos AM4", CPU, "Sem vídeo integrado: precisa de uma placa de vídeo.", 65, "AM4")
	var cpu_am4_g := _part("Processador 4 núcleos AM4 (vídeo integrado)", CPU, "Tem vídeo integrado: dá imagem pela saída da placa-mãe.", 65, "AM4", "", 0, true)
	var cpu_lga := _part("Processador 6 núcleos LGA1700 (vídeo integrado)", CPU, "Tem vídeo integrado.", 65, "LGA1700", "", 0, true)
	cat.items.append(PCShopItem.make(cpu_am4, 650))
	cat.items.append(PCShopItem.make(cpu_am4_g, 520))
	cat.items.append(PCShopItem.make(cpu_lga, 900))

	# Coolers
	var cooler_am4 := _part("Cooler básico AM4", COOLER, "Serve só em processadores AM4.", 3, "AM4")
	var cooler_uni := _part("Cooler universal", COOLER, "Serve em AM4 e LGA1700.", 5, "AM4,LGA1700")
	cat.items.append(PCShopItem.make(cooler_am4, 60))
	cat.items.append(PCShopItem.make(cooler_uni, 140))

	# Memória RAM
	var ram_d4_8 := _part("Memória DDR4 8 GB", RAM, "Pente de memória DDR4.", 5, "", "DDR4", 8)
	var ram_d4_16 := _part("Memória DDR4 16 GB", RAM, "Pente de memória DDR4.", 6, "", "DDR4", 16)
	var ram_d5_16 := _part("Memória DDR5 16 GB", RAM, "Pente de memória DDR5. Não encaixa em placa DDR4.", 6, "", "DDR5", 16)
	cat.items.append(PCShopItem.make(ram_d4_8, 140))
	cat.items.append(PCShopItem.make(ram_d4_16, 260))
	cat.items.append(PCShopItem.make(ram_d5_16, 420))
	cat.items.append(PCShopItem.make(ram_d4_8, 70, 0.4))  # usada

	# Placas de vídeo
	var gpu_low := _part("Placa de vídeo básica 4 GB", GPU, "Dá imagem em monitor e roda jogos leves.", 75)
	var gpu_high := _part("Placa de vídeo potente 8 GB", GPU, "Para jogos pesados. Consome bastante energia.", 180)
	cat.items.append(PCShopItem.make(gpu_low, 700))
	cat.items.append(PCShopItem.make(gpu_high, 1800))
	cat.items.append(PCShopItem.make(gpu_low, 350, 0.5))  # usada

	# Fontes
	cat.items.append(PCShopItem.make(_part("Fonte 300 W", PSU, "Fonte fraca: só aguenta computadores simples.", 300), 150))
	cat.items.append(PCShopItem.make(_part("Fonte 500 W", PSU, "Boa para a maioria dos computadores.", 500), 280))
	cat.items.append(PCShopItem.make(_part("Fonte 750 W", PSU, "Aguenta placas de vídeo potentes.", 750), 480))

	# Armazenamento
	var ssd_blank := _part("SSD 256 GB (sem sistema)", STORAGE, "Vazio: o computador não consegue iniciar por ele.", 3, "", "", 256, false, false, false)
	var ssd_os := _part("SSD 256 GB (com sistema)", STORAGE, "Já vem com o sistema operacional instalado.", 3, "", "", 256)
	var hdd_os := _part("HD 1 TB (com sistema)", STORAGE, "Disco mecânico com sistema operacional.", 6, "", "", 1000)
	cat.items.append(PCShopItem.make(ssd_blank, 180))
	cat.items.append(PCShopItem.make(ssd_os, 230))
	cat.items.append(PCShopItem.make(hdd_os, 200))
	cat.items.append(PCShopItem.make(hdd_os, 90, 0.5))  # usado

	return cat


static func _part(part_name: String, type: PCPartData.PartType, description: String, watts: int,
		socket: String = "", memory: String = "", capacity: int = 0,
		igpu: bool = false, video_out: bool = false, has_os: bool = true) -> PCPartData:
	var d := PCPartData.new()
	d.part_name = part_name
	d.part_type = type
	d.description = description
	d.watts = watts
	d.socket = socket
	d.memory_type = memory
	d.capacity_gb = capacity
	d.has_integrated_graphics = igpu
	d.has_video_output = video_out
	d.has_os = has_os
	return d
