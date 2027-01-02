extends RefCounted
class_name Data
## Carros, peças, visual, pistas, campeonatos, itens e adversários.

# vmax em km/h de painel; os demais de 0 a 10
const CARS := [
	{id="faisca", name="Faísca", price=0, vmax=182, acc=6.0, weight=5.0, stab=6.5, turn=6.5, drift=6.0, recov=6.0, sound=0, desc="Equilibrado e fácil de guiar"},
	{id="zangao", name="Zangão", price=9000, vmax=178, acc=8.6, weight=2.6, stab=5.0, turn=8.4, drift=7.0, recov=8.4, sound=1, desc="Leve, arranca forte e gira em qualquer canto"},
	{id="duna", name="Duna", price=14000, vmax=184, acc=6.8, weight=6.0, stab=8.6, turn=6.4, drift=5.4, recov=7.4, sound=2, desc="Perde menos fora do asfalto"},
	{id="rolo", name="Rolo", price=20000, vmax=193, acc=4.6, weight=9.6, stab=8.2, turn=4.8, drift=4.4, recov=5.4, sound=3, desc="Pesado: empurra quem estiver no caminho"},
	{id="tatu", name="Tatu", price=25000, vmax=191, acc=6.6, weight=8.0, stab=9.4, turn=5.8, drift=5.6, recov=8.6, sound=8, desc="Casco largo: aguenta pancada e anda bem na terra"},
	{id="trovao", name="Trovão", price=30000, vmax=197, acc=7.0, weight=7.4, stab=5.4, turn=5.6, drift=8.6, recov=5.6, sound=4, desc="Feito para derrapar"},
	{id="raposa", name="Raposa", price=36000, vmax=199, acc=7.4, weight=4.6, stab=5.6, turn=7.8, drift=9.4, recov=6.2, sound=9, desc="Cupê arisco, carrega o miniturbo num instante"},
	{id="flecha", name="Flecha", price=44000, vmax=206, acc=6.2, weight=3.8, stab=5.4, turn=7.6, drift=5.0, recov=4.8, sound=5, desc="A mais rápida nas retas, frágil nas batidas"},
	{id="cometa", name="Cometa", price=62000, vmax=203, acc=8.2, weight=5.0, stab=7.0, turn=7.4, drift=7.4, recov=6.8, sound=6, desc="Futurista, bom em tudo"},
	{id="tornado", name="Tornado", price=78000, vmax=207, acc=9.2, weight=4.4, stab=6.2, turn=8.4, drift=7.0, recov=6.0, sound=10, desc="Arranque brutal e frente afiada"},
	{id="imperador", name="Imperador", price=95000, vmax=211, acc=8.0, weight=7.0, stab=8.0, turn=7.8, drift=7.6, recov=7.0, sound=7, desc="O topo da garagem"},
	{id="tita", name="Titã", price=130000, vmax=215, acc=7.6, weight=9.0, stab=8.8, turn=7.2, drift=6.6, recov=8.0, sound=11, desc="Máquina gigante de corrida: velocidade e força"},
]
# níveis: [nome, preço]
const PARTS := {
	motor = {name="Motor", icon="motor", desc="Potência, aceleração e velocidade máxima", lv=[["De fábrica", 0], ["Preparado", 2200], ["Esportivo", 5200], ["Competição", 10500], ["Biturbo V", 19000], ["Protótipo", 32000]]},
	turbo = {name="Turbo", icon="turbo", desc="Impulsos mais fortes e mais longos", lv=[["Sem turbo", 0], ["Baixa pressão", 1800], ["Geometria variável", 4600], ["Alta pressão", 9500], ["Duplo estágio", 18000]]},
	susp = {name="Suspensão", icon="susp", desc="Estabilidade e curvas", lv=[["Padrão", 0], ["Reforçada", 1500], ["Esportiva", 3900], ["Ajustável", 8200], ["Ativa", 15000]]},
	cambio = {name="Transmissão", icon="cambio", desc="Retomada e distribuição de potência", lv=[["5 marchas", 0], ["6 marchas curtas", 1700], ["Semiautomática", 4300], ["Dupla embreagem", 9000], ["Sequencial de pista", 16500]]},
	freio = {name="Freios", icon="freio", desc="Param antes e entram melhor na curva", lv=[["Padrão", 0], ["Discos ventilados", 1200], ["Pinças de corrida", 3300], ["Carbono", 7600]]},
	aero = {name="Aerodinâmica", icon="aero", desc="Velocidade final e firmeza em alta", lv=[["Original", 0], ["Assoalho liso", 1900], ["Defletores", 4800], ["Difusor", 9800], ["Ativa", 18500]]},
	dif = {name="Diferencial", icon="dif", desc="Derrapagem e tração na saída da curva", lv=[["Aberto", 0], ["Autoblocante", 1600], ["Esportivo", 4100], ["Ajustável", 8600], ["Eletrônico", 15800]]},
	chassi = {name="Chassi", icon="chassi", desc="Peso nas batidas e recuperação rápida", lv=[["De série", 0], ["Soldado", 1500], ["Gaiola leve", 3800], ["Alumínio", 8000], ["Fibra de carbono", 14800]]},
}
# aderência por piso: asfalto, molhado, terra, areia, neve, gelo, neon
const SURF := ["asfalto", "molhado", "terra", "areia", "neve", "gelo", "neon"]
const SURF_NAME := {asfalto="Asfalto", molhado="Pista molhada", terra="Terra", areia="Areia", neve="Neve", gelo="Gelo", neon="Pista de energia"}
const TYRES := [
	{id="rua", name="Rua", price=0, model="liso", grip=[1.0, .84, .84, .82, .78, .66, 1.0], desc="Básico para qualquer piso"},
	{id="esporte", name="Esportivo", price=2400, model="liso", grip=[1.07, .88, .85, .83, .79, .67, 1.06], desc="Mais aderência no asfalto"},
	{id="corrida", name="Corrida", price=7800, model="liso", grip=[1.16, .80, .80, .78, .72, .60, 1.15], desc="O melhor no seco, ruim no molhado"},
	{id="chuva", name="Chuva", price=4200, model="chuva", grip=[1.0, 1.08, .88, .85, .84, .72, 1.0], desc="Para pistas molhadas"},
	{id="terra", name="Terra e areia", price=4200, model="terra", grip=[.96, .92, 1.08, 1.08, .92, .72, .95], desc="Para terra, areia e deserto"},
	{id="gelo", name="Neve e gelo", price=5200, model="gelo", grip=[.94, .94, .95, .92, 1.08, 1.04, .94], desc="Com cravos, para neve e gelo"},
]
const PAINTS := ["#e8202e", "#ff6a13", "#ffc21a", "#8fd61f", "#17b34f", "#12c4b8", "#1d9bf0", "#2447e8", "#7a2cf0", "#ff3da6", "#f4f6fa", "#8a94a6", "#1b1f2a", "#7a4a21", "#b7ff3c", "#ff9ecb"]
const FINISH := [["Brilhante", 0], ["Metálica", 1500], ["Fosca", 1500], ["Perolada", 4000], ["Cromada", 9000]]
const DECALS := [["Lisa", 0], ["Faixas", 600], ["Chamas", 1400], ["Quadriculada", 1200], ["Relâmpago", 1400], ["Camuflada", 1600], ["Degradê", 1800], ["Tigre", 2200], ["Bolinhas", 1000]]
const RIMS := [["classica", "Clássica", 0], ["raiada", "Raiada", 900], ["estrela", "Estrela", 1300], ["turbina", "Turbina", 1900], ["blindada", "Blindada", 2400], ["neon", "Neon", 5200]]
const WINGS := [["", "Sem aerofólio", 0], ["pato", "Rabo de pato", 700], ["esporte", "Esporte", 1300], ["gt", "GT", 2600], ["duplo", "Duplo", 3400], ["asa", "Asa de cometa", 6000]]
const BUMPS := [["", "Original", 0], ["esporte", "Esporte", 800], ["tubo", "Tubular", 1100], ["dentes", "Dentes", 1900], ["lamina", "Lâmina neon", 4200]]
const FX := [["Sem efeito", 0, "#000000"], ["Chama azul", 1500, "#3aa0ff"], ["Chama verde", 1500, "#4dff6a"], ["Chama rosa", 2200, "#ff4fd8"], ["Neon ciano", 4500, "#19e3ff"], ["Neon roxo", 4500, "#a34dff"], ["Neon ouro", 8000, "#ffc21a"]]
const ORNS := ["gato", "moicano", "chifres", "antena", "helice", "barbatana", "coroa", "coelho", "fones", "bone"]

# Adversários: nome, carro, cor, segunda cor, adesivo, capacete, enfeite, estilo
# estilo: ousadia (linha e ultrapassagem), ataque (itens), curva (derrapagem)
const RIVALS := [
	{name="Nina Nitro", car="zangao", c="#ff3da6", c2="#ffe14d", dec=1, orn=7, bold=.8, atk=.4, curve=.8},
	{name="Barão Brasa", car="trovao", c="#1b1f2a", c2="#ff6a13", dec=2, orn=2, bold=.7, atk=.9, curve=.9},
	{name="Zeca Trovão", car="rolo", c="#2447e8", c2="#f4f6fa", dec=4, orn=9, bold=.9, atk=.6, curve=.3},
	{name="Luna Drift", car="cometa", c="#7a2cf0", c2="#19e3ff", dec=6, orn=3, bold=.5, atk=.5, curve=1.0},
	{name="Tuco Turbina", car="flecha", c="#ff6a13", c2="#1b1f2a", dec=3, orn=5, bold=.6, atk=.3, curve=.5},
	{name="Dora Duna", car="duna", c="#ffc21a", c2="#7a4a21", dec=5, orn=8, bold=.4, atk=.5, curve=.6},
	{name="Kiko Faísca", car="faisca", c="#17b34f", c2="#ffffff", dec=7, orn=1, bold=1.0, atk=.7, curve=.7},
	{name="Madame Pimenta", car="imperador", c="#f4f6fa", c2="#e8202e", dec=1, orn=6, bold=.5, atk=.8, curve=.6},
	{name="Bento Parafuso", car="tatu", c="#12c4b8", c2="#1b1f2a", dec=8, orn=4, bold=.3, atk=.6, curve=.4},
]
const POINTS := [15, 12, 10, 8, 7, 6, 5, 4, 3, 2]
const PRIZE := [2600, 1900, 1500, 1100, 900, 750, 600, 500, 400, 300]
const COIN := 10

const ITEMS := {
	melao_verde = {name="Melão verde", t="mira", c="#3fdc6a"},
	melao_verde3 = {name="Melões verdes ×3", t="mira", c="#3fdc6a"},
	melao_amarelo = {name="Melão amarelo", t="busca", c="#ffcf2e"},
	melao_azul = {name="Melão azul", t="lider", c="#3f8bff"},
	caveira = {name="Caveira", t="busca", c="#b07bff"},
	oleo = {name="Poça de óleo", t="solta", c="#8f7bd6"},
	bomba = {name="Bomba", t="mira", c="#7a86a8"},
	raio = {name="Raio", t="todos", c="#ffd21f"},
	turbo = {name="Turbo", t="uso", c="#ff8a1f"},
	mega = {name="Superaceleração", t="uso", c="#c04bff"},
	escudo = {name="Escudo", t="uso", c="#35e0ff"},
	ima = {name="Ímã de moedas", t="uso", c="#ff4a5a"},
}
# chance por faixa de posição: 1º, 2º-3º, 4º-6º, 7º-10º
const ODDS := {
	melao_verde=[18, 18, 12, 5], melao_verde3=[7, 10, 11, 8], melao_amarelo=[0, 14, 18, 12], melao_azul=[0, 2, 5, 7], caveira=[5, 8, 9, 9], oleo=[22, 15, 9, 5],
	bomba=[8, 11, 10, 7], raio=[0, 2, 5, 7], turbo=[9, 14, 18, 20], mega=[3, 5, 10, 18], escudo=[18, 11, 8, 7], ima=[11, 7, 5, 5],
}

# Temas: céu, luz, chão, adornos perto (near), longe (far), marco (mark), obstáculo móvel (mov)
const THEMES := {
	praia = {relief=3.0, name="Praia", music="praia", surf="asfalto", sky=["#1f7fe0", "#a9e4ff"], sun="#fff2d0", sune=1.15, sunrot=[-48, 35], amb=.65, fog="#bfe9ff", ground="#efd59a", ground2="#7cc655", road="#59606c", curb=["#ff4d5e", "#ffffff"], wall="#ffffff", wall2="#19b5c9", water="#12a5c8", clouds=.45,
		near=["palm_a", "palm_b", "umb_a", "umb_b", "surf", "hut", "grass"], far=["palm_a", "palm_b", "palm_a", "hut", "rock_sand"], mark=["lighthouse", "sailboat"], peak="", mov="beachball", stat=["crate", "barrel"]},
	cidade = {relief=0.4, name="Cidade", music="cidade", surf="asfalto", sky=["#3a86e8", "#cfe6f7"], sun="#fff1dc", sune=1.3, sunrot=[-52, -30], amb=.75, fog="#cfe2f1", ground="#8c96a3", ground2="#6fae5a", road="#454b57", curb=["#ffc21a", "#23262e"], wall="#e9edf2", wall2="#2f5fe0", water="", clouds=.35,
		near=["lamp", "oak_b", "lamp", "oak_a"], far=["bld_a", "bld_b", "bld_c", "bld_d"], mark=["stand"], peak="", mov="taxi", stat=["cone", "barrel"]},
	deserto = {relief=7.0, name="Deserto", music="deserto", surf="areia", sky=["#2f8de4", "#ffe0a8"], sun="#ffe6b0", sune=1.5, sunrot=[-42, 60], amb=.7, fog="#f7d9a4", ground="#e2aa62", ground2="#c98645", road="#b98a55", curb=["#c0392b", "#f5e6c8"], wall="#b5652c", wall2="#f0c988", water="", clouds=.12,
		near=["cactus", "rock_sand", "cactus", "column"], far=["mesa", "rock_sand", "cactus", "mesa"], mark=["pyramid", "column"], peak="peak_sand", mov="boulder", stat=["barrel", "crate"]},
	montanha = {relief=13.0, name="Montanha", music="montanha", surf="asfalto", sky=["#2c7be0", "#d4ecfb"], sun="#fff6e2", sune=1.35, sunrot=[-40, 20], amb=.75, fog="#cfe4f2", ground="#6aa84a", ground2="#8b8f7a", road="#565c66", curb=["#e8202e", "#ffffff"], wall="#aeb6c0", wall2="#e8202e", water="", clouds=.5,
		near=["pine_a", "pine_b", "rock_gray", "grass"], far=["pine_a", "pine_b", "pine_a", "rock_gray", "cabin"], mark=["cabin", "stand"], peak="peak_a", mov="boulder", stat=["tyres", "cone"]},
	floresta = {relief=6.0, name="Floresta", music="floresta", surf="terra", sky=["#4c9be0", "#e4f3d0"], sun="#fff0c4", sune=1.2, sunrot=[-55, -50], amb=.75, fog="#cfe6bf", ground="#4f9a3e", ground2="#2f7a35", road="#8d6a45", curb=["#6b4a2a", "#d8b27c"], wall="#7a5230", wall2="#a97a48", water="", clouds=.4,
		near=["oak_a", "oak_b", "mushroom", "grass", "pine_b"], far=["oak_a", "oak_c", "pine_a", "oak_b", "oak_a"], mark=["cabin", "mushroom"], peak="peak_b", mov="boulder", stat=["crate", "tyres"]},
	neve = {relief=9.0, name="Neve e gelo", music="neve", surf="neve", sky=["#5b9fe0", "#eaf6ff"], sun="#fff4e4", sune=1.15, sunrot=[-32, 40], amb=.8, fog="#e2f0fb", ground="#eef6fd", ground2="#c9dff0", road="#b9cfe2", curb=["#2d7ff0", "#ffffff"], wall="#d8ebfa", wall2="#4aa3ff", water="", clouds=.55,
		near=["pine_snow", "snowman", "rock_snow", "crystal"], far=["pine_snow", "pine_snow", "snowcabin", "igloo", "rock_snow"], mark=["igloo", "snowcabin"], peak="peak_snow", mov="snowball", stat=["crate", "cone"]},
	vulcao = {relief=6.0, name="Vulcão", music="vulcao", surf="terra", sky=["#2a0f1e", "#ff6a2a"], sun="#ffb27a", sune=1.2, sunrot=[-35, -70], amb=1.0, fog="#8a3420", ground="#3a2a2c", ground2="#5a3a34", road="#4c4248", curb=["#ff6a13", "#2a2024"], wall="#4a3438", wall2="#ff5a14", water="lava", clouds=.6,
		near=["deadtree", "rock_lava", "lavaspike", "rock_lava"], far=["rock_lava", "lavaspike", "deadtree", "rock_lava"], mark=["lavaspike"], peak="volcano", mov="magma", stat=["barrel", "crate"]},
	parque = {relief=1.2, name="Parque de diversões", music="parque", surf="asfalto", sky=["#3f8cf0", "#ffd9ee"], sun="#fff0dc", sune=1.3, sunrot=[-46, 48], amb=.8, fog="#f5dcef", ground="#7ccf5e", ground2="#f2a7cf", road="#6a5c86", curb=["#ff3da6", "#ffe14d"], wall="#ffffff", wall2="#ff3da6", water="", clouds=.5,
		near=["balloons", "candy", "oak_b", "candy", "balloons"], far=["tent", "oak_a", "oak_b", "tent", "candy"], mark=["ferris", "coaster", "tent"], peak="", mov="beachball", stat=["barrel", "cone"]},
	porto = {relief=0.4, name="Porto", music="porto", surf="molhado", sky=["#5a7f9e", "#d5dfe5"], sun="#f2eadc", sune=1.0, sunrot=[-50, 15], amb=.85, fog="#c2d0d8", ground="#7d8790", ground2="#5d6a74", road="#3b434d", curb=["#ffb703", "#1f2a37"], wall="#c7ced6", wall2="#ff7a1a", water="#2a6f8e", clouds=.75,
		near=["cont_b", "lamp", "barrel", "cont_b"], far=["cont_a", "cont_b", "cont_a", "crane"], mark=["crane", "ship"], peak="", mov="barrel", stat=["crate", "barrel"]},
	futuro = {relief=1.0, name="Estrada futurista", music="futuro", surf="neon", sky=["#120a3a", "#7a3df0"], sun="#c9b8ff", sune=.75, sunrot=[-50, -20], amb=.9, fog="#4a2a9a", ground="#241c56", ground2="#352a7a", road="#272a55", curb=["#19e3ff", "#ff3df0"], wall="#2c3170", wall2="#19e3ff", water="", clouds=.2, stars=1.0, glow=true,
		near=["pylon", "pylon", "neo_c"], far=["neo_a", "neo_b", "neo_c", "neo_a"], mark=["arch", "neo_b"], peak="", mov="drone", stat=["barrel", "cone"]},
	noite = {relief=0.6, name="Circuito noturno", music="noite", surf="asfalto", sky=["#050a24", "#27356f"], sun="#a9bcff", sune=.7, sunrot=[-55, 30], amb=.8, fog="#1c2656", ground="#2c4a3c", ground2="#24344a", road="#343a48", curb=["#ff2d55", "#ffffff"], wall="#d5dceb", wall2="#ff2d55", water="", clouds=.15, stars=1.0, glow=true,
		near=["lamp", "oak_a", "lamp", "floodlight"], far=["bld_n1", "bld_n2", "bld_n3", "oak_a"], mark=["stand", "floodlight"], peak="", mov="taxi", stat=["cone", "tyres"]},
	rural = {relief=5.0, name="Campo", music="rural", surf="terra", sky=["#3f95e8", "#ffeec8"], sun="#fff0cc", sune=1.35, sunrot=[-38, -40], amb=.75, fog="#e6ecc8", ground="#8fc04a", ground2="#d9b64e", road="#a67c4e", curb=["#ffffff", "#c0392f"], wall="#f4ede0", wall2="#c0392f", water="", clouds=.45,
		near=["hay", "sunflower", "oak_b", "grass", "sunflower"], far=["oak_a", "hay", "barn", "silo", "oak_c"], mark=["windmill", "barn", "silo"], peak="peak_b", mov="boulder", stat=["hay", "crate"]},
	areal = {relief=8.0, name="Dunas e lagoas", music="deserto", surf="areia", sky=["#1c86e6", "#e6f4ff"], sun="#fff3d6", sune=1.3, sunrot=[-50, 25], amb=.7, fog="#e8ecdf", ground="#f3dfae", ground2="#e2c184", road="#cfae74", curb=["#17a2b8", "#ffffff"], wall="#f7efdc", wall2="#17a2b8", water="#16b3c4", clouds=.25,
		near=["palm_b", "grass", "rock_sand", "umb_a", "grass"], far=["palm_a", "palm_b", "rock_sand", "hut"], mark=["sailboat", "hut"], peak="", mov="beachball", stat=["barrel", "crate"]},
	canion = {relief=9.0, name="Cânion de terra", music="deserto", surf="terra", sky=["#2b7fdc", "#ffd9b0"], sun="#ffdcae", sune=1.4, sunrot=[-40, -55], amb=.75, fog="#e9bf98", ground="#b5532c", ground2="#8d3f25", road="#a5683f", curb=["#f5e6c8", "#7c2f1a"], wall="#8d4426", wall2="#f0b070", water="", clouds=.25,
		near=["cactus", "rock_sand", "deadtree", "rock_sand"], far=["mesa", "mesa", "rock_sand", "cactus"], mark=["mesa", "column"], peak="peak_sand", mov="boulder", stat=["barrel", "tyres"]},
	savana = {relief=4.0, name="Savana", music="rural", surf="terra", sky=["#3d8ddd", "#ffe2a6"], sun="#ffe2a0", sune=1.4, sunrot=[-34, 50], amb=.75, fog="#f0dcae", ground="#c9a548", ground2="#a9b04a", road="#b27a48", curb=["#7a4a21", "#ffe9b8"], wall="#9a6a3a", wall2="#ffcf5a", water="", clouds=.3,
		near=["grass", "acacia", "rock_gray", "grass", "sunflower"], far=["acacia", "acacia", "rock_gray", "hut"], mark=["hut", "acacia"], peak="peak_b", mov="boulder", stat=["hay", "crate"]},
	centro = {relief=.3, name="Centro da cidade", music="cidade", surf="asfalto", sky=["#3f86dd", "#d8e8f4"], sun="#fff0da", sune=1.25, sunrot=[-58, -25], amb=.85, fog="#ccdbe8", ground="#a3a9b3", ground2="#8f96a1", road="#3f444f", curb=["#ffffff", "#e8202e"], wall="#dfe4ea", wall2="#e8202e", water="", clouds=.35,
		near=["lamp", "lamp", "oak_b"], far=["bld_a", "bld_b", "bld_c", "bld_d"], street=["loja_a", "loja_b", "bld_a", "loja_a", "bld_c", "loja_b", "bld_d"], mark=["stand"], peak="", mov="taxi", stat=["cone", "barrel"]},
	vila = {relief=.8, name="Bairro histórico", music="parque", surf="asfalto", sky=["#3a8ae6", "#ffe9cf"], sun="#fff0cf", sune=1.35, sunrot=[-46, 42], amb=.8, fog="#eadfce", ground="#c2ad93", ground2="#9fb36a", road="#6d6560", curb=["#1f6fd1", "#ffffff"], wall="#fbf4e6", wall2="#1f6fd1", water="", clouds=.4,
		near=["lamp", "oak_b", "balloons", "lamp"], far=["casa_a", "casa_b", "casa_c", "oak_a"], street=["casa_a", "casa_b", "casa_c"], mark=["igreja", "stand"], peak="", mov="taxi", stat=["crate", "cone"]},
	selva = {relief=6.0, name="Selva tropical", music="floresta", surf="terra", sky=["#2f86c8", "#d5f0cf"], sun="#fff2c0", sune=1.15, sunrot=[-60, 35], amb=.8, fog="#a9d3a6", ground="#2f7f36", ground2="#1f5c2c", road="#7c5a3b", curb=["#ffcf2e", "#2d5a27"], wall="#5d6b4a", wall2="#8fb34a", water="#1f8f86", clouds=.5,
		near=["palm_b", "grass", "oak_a", "mushroom", "grass", "palm_a"], far=["palm_a", "oak_a", "oak_b", "palm_b", "oak_a"], mark=["templo", "column"], peak="peak_b", mov="boulder", stat=["crate", "barrel"]},
	aeroporto = {relief=.4, name="Aeroporto", music="futuro", surf="asfalto", sky=["#2f80e0", "#dcecf8"], sun="#fff6e6", sune=1.3, sunrot=[-44, 10], amb=.8, fog="#d3e1ec", ground="#7fa85c", ground2="#8b9199", road="#4a505b", curb=["#ffc21a", "#1b1f2a"], wall="#eef1f5", wall2="#ff7a1a", water="", clouds=.45,
		near=["floodlight", "grass", "cone", "grass"], far=["hangar", "oak_b", "cont_b", "hangar"], mark=["aviao", "torre", "aviao"], peak="", mov="taxi", stat=["cone", "tyres"]},
	geleira = {relief=10.0, name="Geleira", music="neve", surf="gelo", sky=["#3f8fe0", "#dff6ff"], sun="#fff2e0", sune=1.1, sunrot=[-28, -35], amb=.85, fog="#d6effa", ground="#dff2fc", ground2="#a8d8f0", road="#9fd0ea", curb=["#0f6fd6", "#ffffff"], wall="#bfe6fa", wall2="#0f86d6", water="#1a7fae", clouds=.4,
		near=["crystal", "rock_snow", "crystal", "snowman"], far=["iceberg", "rock_snow", "igloo", "iceberg"], mark=["iceberg", "igloo"], peak="peak_snow", mov="snowball", stat=["crate", "cone"]},
}
# Formatos: perímetro em células (mais = mais curvas), irregularidade, alongamento, sinuosidade, subida, largura, variação de largura, atalhos, saltos
const SHAPES := {
	classico = {name="Circuito tradicional", per=[12, 14], jit=0.2, sx=1.15, wig=.05, hill=5.0, w=9.0, wv=.10, cut=0, jump=0},
	fechado = {name="Curvas fechadas", per=[16, 18], jit=0.18, sx=1.0, wig=.07, hill=6.0, w=9.0, wv=.12, cut=0, jump=0},
	retas = {name="Longas retas", per=[10, 12], jit=0.14, sx=1.9, wig=.02, hill=4.0, w=10.0, wv=.08, cut=0, jump=1},
	serra = {name="Subidas e descidas", per=[14, 16], jit=0.22, sx=1.25, wig=.05, hill=17.0, w=9.0, wv=.10, cut=0, jump=1},
	sinuoso = {name="Sinuoso", per=[16, 18], jit=0.2, sx=1.0, wig=.13, hill=7.0, w=9.0, wv=.12, cut=0, jump=0},
	atalho = {name="Com atalhos", per=[16, 18], jit=0.17, sx=1.05, wig=.05, hill=6.0, w=9.0, wv=.10, cut=2, jump=0},
	obstaculo = {name="Com obstáculos", per=[14, 16], jit=0.2, sx=1.15, wig=.06, hill=5.0, w=10.0, wv=.10, cut=0, jump=1, obs=2},
	largo = {name="Estreita e alarga", per=[16, 18], jit=0.22, sx=1.1, wig=.06, hill=7.0, w=9.6, wv=.30, cut=1, jump=0},
	ponte = {name="Com ponte", per=[6, 8], jit=0.14, sx=1.0, wig=.03, hill=4.0, w=9.2, wv=.06, cut=0, jump=0, bridge=true},
	urbano = {name="Ruas da cidade", per=[14, 16], jit=0.03, sx=1.1, wig=.0, hill=2.0, w=9.0, wv=.04, cut=0, jump=0},
}
# 70 pistas: nome, tema, formato, tamanho (m), semente, voltas
const TRACKS := [
	["Baía do Coral", "praia", "classico", 1500, 11, 4], ["Avenida Central", "cidade", "retas", 1600, 23, 4], ["Rua do Comércio", "centro", "urbano", 1550, 601, 4], ["Vale dos Girassóis", "rural", "largo", 1550, 31, 4], ["Trilha do Cogumelo", "floresta", "sinuoso", 1500, 42, 4],
	["Terra Rachada", "canion", "ponte", 1700, 614, 4], ["Roda-Gigante", "parque", "classico", 1550, 57, 4], ["Dunas Douradas", "deserto", "retas", 1700, 61, 4], ["Cais 9", "porto", "fechado", 1550, 72, 4], ["Savana do Leão", "savana", "retas", 1600, 627, 4],
	["Pico do Falcão", "montanha", "serra", 1650, 83, 4], ["Lago Congelado", "neve", "classico", 1600, 97, 4], ["Praça da Matriz", "vila", "urbano", 1650, 640, 4], ["Luzes da Capital", "noite", "atalho", 1650, 104, 4], ["Ilha dos Papagaios", "praia", "atalho", 1700, 113, 4],
	["Rodovia Neon", "futuro", "retas", 1850, 127, 4], ["Trevo da Cidade", "cidade", "ponte", 1800, 653, 4], ["Serra Azul", "montanha", "sinuoso", 1700, 131, 4], ["Fazenda Boa Vista", "rural", "obstaculo", 1650, 149, 4], ["Lagoa das Dunas", "areal", "sinuoso", 1750, 666, 4],
	["Cratera Rubra", "vulcao", "classico", 1650, 151, 4], ["Oásis Perdido", "deserto", "atalho", 1750, 163, 4], ["Montanha-Russa", "parque", "serra", 1750, 173, 4], ["Pista de Pouso", "aeroporto", "retas", 1800, 679, 4], ["Bosque Outonal", "floresta", "largo", 1700, 181, 4],
	["Distrito Financeiro", "cidade", "fechado", 1700, 193, 4], ["Templo Esquecido", "selva", "atalho", 1800, 692, 4], ["Nevasca", "neve", "sinuoso", 1700, 199, 4], ["Terminal de Cargas", "porto", "obstaculo", 1750, 211, 4], ["Arena Meia-Noite", "noite", "classico", 1800, 223, 4],
	["Mar de Gelo", "geleira", "classico", 1850, 705, 4], ["Costa dos Ventos", "praia", "serra", 1800, 229, 4], ["Rio de Lava", "vulcao", "fechado", 1750, 239, 4], ["Anel Viário", "centro", "ponte", 1950, 718, 4], ["Órbita 7", "futuro", "sinuoso", 1850, 251, 4],
	["Estrada do Milharal", "rural", "retas", 1900, 263, 4], ["Cânion Vermelho", "deserto", "serra", 1850, 271, 4], ["Desfiladeiro", "canion", "fechado", 1950, 731, 4], ["Geleira Eterna", "neve", "atalho", 1850, 283, 4], ["Carrossel Maluco", "parque", "fechado", 1800, 293, 4],
	["Quarteirão 22", "centro", "urbano", 1950, 744, 4], ["Viaduto Norte", "cidade", "serra", 1900, 307, 4], ["Mata Fechada", "floresta", "fechado", 1800, 313, 4], ["Garganta do Condor", "montanha", "fechado", 1850, 331, 4], ["Rio das Onças", "selva", "ponte", 2050, 757, 4],
	["Porto Tempestade", "porto", "largo", 1850, 337, 4], ["Avenida dos Cassinos", "noite", "retas", 2000, 349, 4], ["Lençóis Dourados", "areal", "ponte", 2100, 770, 4], ["Forja do Dragão", "vulcao", "obstaculo", 1900, 359, 4], ["Praia do Naufrágio", "praia", "fechado", 1900, 367, 4],
	["Matriz Cromada", "futuro", "atalho", 2000, 379, 4], ["Ladeira dos Sobrados", "vila", "urbano", 2100, 783, 4], ["Tempestade de Areia", "deserto", "sinuoso", 1950, 389, 4], ["Moinhos Gigantes", "rural", "serra", 1950, 397, 4], ["Poeira Vermelha", "savana", "obstaculo", 2100, 796, 4],
	["Tenda dos Espelhos", "parque", "atalho", 1950, 409, 4], ["Metrópole", "cidade", "atalho", 2050, 419, 4], ["Raízes Antigas", "floresta", "serra", 2000, 431, 4], ["Fenda Azul", "geleira", "ponte", 2200, 809, 4], ["Cume Branco", "neve", "serra", 2000, 439, 4],
	["Doca Fantasma", "porto", "sinuoso", 2000, 449, 4], ["Selva Fechada", "selva", "sinuoso", 2200, 822, 4], ["Noite de Gala", "noite", "fechado", 2050, 461, 4], ["Passo das Águias", "montanha", "atalho", 2100, 467, 4], ["Coração do Vulcão", "vulcao", "serra", 2100, 479, 4],
	["Terminal 3", "aeroporto", "ponte", 2250, 835, 4], ["Tsunami", "praia", "sinuoso", 2100, 491, 4], ["Velocidade da Luz", "futuro", "largo", 2200, 503, 4], ["Laço de Neon", "futuro", "ponte", 2300, 848, 4], ["Grande Final", "noite", "atalho", 2300, 521, 4],
]
# tentativa do sorteio que gerou cada traçado válido (evita refazer as recusadas ao carregar)
const TRIES := [0, 1, 41, 4, 24, 2, 2, 1, 31, 6, 3, 1, 22, 43, 21, 4, 8, 11, 1, 16, 3, 45, 1, 1, 7, 25, 2, 0, 2, 1, 6, 0, 278, 2, 47, 1, 3, 4, 25, 24, 1, 4, 15, 3, 0, 0, 0, 5, 0, 10, 4, 1, 8, 0, 2, 1, 12, 6, 20, 4, 30, 17, 16, 5, 5, 42, 31, 2, 0, 7]
## 15 copas de 8 corridas: nome, prêmio, cor.
const ROUNDS := 8
const BASE := 70                 # pistas comuns; as especiais (Worlds) vêm depois, de duas em duas por copa vencida
const CUPS := [
	["Copa Estreante", 1.0, "#3fdc6a"], ["Copa Bairro", 1.12, "#12c4b8"], ["Copa Litoral", 1.25, "#1d9bf0"], ["Copa Sertão", 1.4, "#d98c3a"], ["Copa Estadual", 1.55, "#2447e8"],
	["Copa Faísca", 1.75, "#7a2cf0"], ["Copa Metrópole", 1.95, "#8a94a6"], ["Copa Nacional", 2.15, "#ff3da6"], ["Copa Relâmpago", 2.4, "#ff6a13"], ["Copa Aventura", 2.65, "#17b34f"],
	["Copa Continental", 2.95, "#e8202e"], ["Copa Tempestade", 3.25, "#4f7cff"], ["Copa Mundial", 3.6, "#c3ccd8"], ["Copa Lendária", 4.0, "#c04bff"], ["Copa Suprema", 4.6, "#ffc21a"],
]
## Pista da corrida k na copa c: a janela de 8 anda pelas 70 pistas, então algumas voltam na copa seguinte, com outro clima.
static func cup_track(c: int, k: int) -> int: return roundi(c * float(BASE - ROUNDS) / (CUPS.size() - 1)) + k
# ordem até a 1.5.0, para converter o progresso salvo
const OLD_TRACKS := ["Baía do Coral", "Avenida Central", "Vale dos Girassóis", "Trilha do Cogumelo", "Roda-Gigante", "Dunas Douradas", "Cais 9", "Pico do Falcão", "Lago Congelado", "Luzes da Capital", "Ilha dos Papagaios", "Rodovia Neon", "Serra Azul", "Fazenda Boa Vista", "Cratera Rubra", "Oásis Perdido", "Montanha-Russa", "Bosque Outonal", "Distrito Financeiro", "Nevasca", "Terminal de Cargas", "Arena Meia-Noite", "Costa dos Ventos", "Rio de Lava", "Órbita 7", "Estrada do Milharal", "Cânion Vermelho", "Geleira Eterna", "Carrossel Maluco", "Viaduto Norte", "Mata Fechada", "Garganta do Condor", "Porto Tempestade", "Avenida dos Cassinos", "Forja do Dragão", "Praia do Naufrágio", "Matriz Cromada", "Tempestade de Areia", "Moinhos Gigantes", "Tenda dos Espelhos", "Metrópole", "Raízes Antigas", "Cume Branco", "Doca Fantasma", "Noite de Gala", "Passo das Águias", "Coração do Vulcão", "Tsunami", "Velocidade da Luz", "Grande Final"]
const OLD_CUPS := ["Copa Estreante", "Copa Bairro", "Copa Litoral", "Copa Estadual", "Copa Faísca", "Copa Nacional", "Copa Relâmpago", "Copa Continental", "Copa Mundial", "Copa Suprema"]
const GOALS := [
	{id="g1", t="Termine sua primeira corrida", k="races", n=1, r=800}, {id="g2", t="Suba ao pódio 3 vezes", k="podiums", n=3, r=1500}, {id="g3", t="Vença 5 corridas", k="wins", n=5, r=3000},
	{id="g4", t="Colete 300 moedas", k="coins", n=300, r=2000}, {id="g5", t="Faça 100 ultrapassagens", k="overtakes", n=100, r=2500}, {id="g6", t="Acerte 40 adversários", k="hits", n=40, r=2500},
	{id="g7", t="Solte 80 miniturbos na derrapagem", k="minis", n=80, r=3000}, {id="g8", t="Seja campeão de uma copa", k="cups", n=1, r=4000}, {id="g9", t="Tenha 4 carros na garagem", k="cars", n=4, r=5000},
	{id="g10", t="Desbloqueie 25 pistas", k="tracks", n=25, r=6000}, {id="g11", t="Vença 25 corridas", k="wins", n=25, r=12000}, {id="g12", t="Seja campeão de 10 copas", k="cups", n=10, r=40000},
	{id="g13", t="Desbloqueie as 70 pistas", k="tracks", n=70, r=30000}, {id="g14", t="Abra 10 pistas especiais", k="worlds", n=10, r=15000}, {id="g15", t="Abra as 30 pistas especiais", k="worlds", n=30, r=60000},
]

## Itens que mudaram de nome (1.2.0 e 1.3.0): uma corrida salva antes ainda abre.
static func item_id(n: String) -> String: return {"casco_verde": "melao_verde", "casco_verde3": "melao_verde3", "casco_vermelho": "melao_amarelo", "casco_azul": "melao_azul", "banana": "oleo"}.get(n, n)
static func car(id: String) -> Dictionary:
	for c in CARS: if c.id == id: return c
	return CARS[0]
static func tyre(id: String) -> Dictionary:
	for c in TYRES: if c.id == id: return c
	return TYRES[0]
static func count() -> int: return BASE + Worlds.TRACKS.size()
## As duas pistas especiais que o título da copa c abre, e a copa que abre a pista i.
static func prizes(c: int) -> Array: return [BASE + c * 2, BASE + c * 2 + 1]
static func cup_of(i: int) -> int: return (i - BASE) / 2
static func theme(n: String) -> Dictionary: return THEMES[n] if THEMES.has(n) else Worlds.THEMES[n]
static func tries(i: int) -> int: return TRIES[i] if i < BASE else (Worlds.TRIES[i - BASE] if i - BASE < Worlds.TRIES.size() else 0)
static func track(i: int) -> Dictionary:
	var t: Array = TRACKS[i] if i < BASE else Worlds.TRACKS[i - BASE]
	return {id=i, name=t[0], theme=t[1], shape=t[2], len=float(t[3]), seed=int(t[4]), laps=int(t[5])}

# ---------------------------------------------------------------- hora e clima
## Sorteio de dia, noite e chuva. A chave muda a cada corrida; a mesma chave dá o mesmo clima (por isso aparece antes de largar).
static func sky(i: int, key: int) -> Dictionary:
	var th: Dictionary = theme(track(i).theme); var rng := RandomNumberGenerator.new(); rng.seed = hash([i, key, "clima"])
	if i >= BASE: return {night = float(th.get("stars", 0.0)) > 0.0, rain = false}      # cada mundo tem a própria atmosfera
	var night := rng.randf() < .36; var rain := rng.randf() < .32
	if key == 0: night = false; rain = false            # primeira corrida: dia seco
	return {night = night or float(th.get("stars", 0.0)) > 0.0, rain = rain and th.surf != "areia"}   # na areia não chove
## Piso de verdade naquela condição: asfalto com chuva vira pista molhada.
static func surf(i: int, sk: Dictionary) -> String:
	var b: String = theme(track(i).theme).surf; return "molhado" if b == "asfalto" and sk.get("rain", false) else b
static func snowy(i: int) -> bool: return theme(track(i).theme).surf in ["neve", "gelo"]
static func sky_name(i: int, sk: Dictionary) -> Array:
	return ["Noite" if sk.get("night", false) else "Dia", ("Nevando" if snowy(i) else "Chuva") if sk.get("rain", false) else "Tempo seco"]
## Aderência do pneu no piso, com o desconto de piso encharcado onde a chuva não troca o piso.
static func grip(tyre_id: String, surf_id: String, rain: bool) -> float:
	var g: float = tyre(tyre_id).grip[SURF.find(surf_id)]
	return g * .94 if rain and surf_id != "molhado" and tyre_id != "chuva" else g

## Atributos finais do carro com as peças instaladas.
static func stats(car_id: String, parts: Dictionary, tyre_id := "rua") -> Dictionary:
	var c := car(car_id)
	var m := int(parts.get("motor", 0)); var t := int(parts.get("turbo", 0)); var s := int(parts.get("susp", 0)); var g := int(parts.get("cambio", 0)); var b := int(parts.get("freio", 0)); var a := int(parts.get("aero", 0)); var d := int(parts.get("dif", 0)); var h := int(parts.get("chassi", 0))
	return {
		vmax = c.vmax + m * 3.6 + g * 1.4 + a * 2.0, acc = c.acc + m * .42 + g * .48 + t * .10 + d * .12, weight = c.weight + h * .5,
		stab = c.stab + s * .60 + h * .15, turn = c.turn + s * .42 + a * .14, drift = c.drift + s * .30 + d * .45, recov = c.recov + s * .15 + g * .20 + h * .45,
		boost = 1.0 + t * .085, brake = 5.0 + b * 1.5, grip = tyre(tyre_id).grip,
	}
