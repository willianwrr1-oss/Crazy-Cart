"""Gera assets/lang.json. Uma linha por texto: português | inglês | espanhol."""
import json, os, re, glob
T = r'''
%d de 8 corridas disputadas|%d of 8 races done|%d de 8 carreras disputadas
%d voltas|%d laps|%d vueltas
%s lugar|%s place|%s lugar
%s lugar!|%s place!|¡%s lugar!
%s no campeonato|%s in the championship|%s en el campeonato
%s · corrida %d de 8|%s · race %d of 8|%s · carrera %d de 8
A corrida fica salva para continuar depois.|Your race is saved so you can finish it later.|La carrera queda guardada para seguir después.
Abandonar|Quit|Abandonar
Abandonar campeonato|Quit championship|Abandonar campeonato
Abandonar campeonato?|Quit championship?|¿Abandonar campeonato?
Acabamento|Finish|Acabado
Acelerar automaticamente|Auto accelerate|Acelerar automáticamente
Acertos com itens (%d)|Item hits (%d)|Aciertos con objetos (%d)
Acertou %s!|You hit %s!|¡Le diste a %s!
Adversários|Rivals|Rivales
Ainda não há versão publicada no GitHub.|No version published on GitHub yet.|Aún no hay versión publicada en GitHub.
Apagar|Erase|Borrar
Apagar progresso|Erase progress|Borrar progreso
Apagar todo o progresso?|Erase all progress?|¿Borrar todo el progreso?
Arraste cada botão para onde preferir.|Drag each button wherever you like.|Arrastra cada botón a donde prefieras.
Arraste deste lado para virar|Drag on this side to steer|Arrastra de este lado para girar
Assistência de direção|Steering assist|Asistencia de dirección
Atalho!|Shortcut!|¡Atajo!
Atualizar|Update|Actualizar
Atualização|Update|Actualización
Baixando... %d%%|Downloading... %d%%|Descargando... %d%%
Baixar e instalar|Download and install|Descargar e instalar
Bem-vindo ao Kart Racer|Welcome to Kart Racer|Bienvenido a Kart Racer
Bom|Good|Bueno
CHEGADA|FINISH|META
CONTRAMÃO|WRONG WAY|CONTRAMANO
Campeão!|Champion!|¡Campeón!
Cancelar|Cancel|Cancelar
Capacete|Helmet|Casco
Carros, dinheiro, pistas e campeonatos serão apagados. Não dá para desfazer.|Cars, money, tracks and championships will be erased. This cannot be undone.|Se borrarán autos, dinero, pistas y campeonatos. No se puede deshacer.
Carros, pistas, personagens, sons e músicas originais, feitos para este jogo.|Original cars, tracks, characters, sounds and music, made for this game.|Autos, pistas, personajes, sonidos y música originales, hechos para este juego.
Certo|OK|Listo
Chegada|Results|Llegada
Classificação|Standings|Clasificación
Classificação geral|Overall standings|Clasificación general
Começar|Start|Empezar
Começar campeonato|Start championship|Empezar campeonato
Como jogar|How to play|Cómo jugar
Como você quer aparecer nas corridas?|What should we call you on track?|¿Cómo quieres aparecer en las carreras?
Competidores|Racers|Competidores
Comprar|Buy|Comprar
Confirme a instalação.|Confirm the installation.|Confirma la instalación.
Continuar|Continue|Continuar
Continuar corrida|Resume race|Continuar carrera
Continuar corrida interrompida|Resume saved race|Continuar carrera guardada
Correr|Race|Correr
Corrida %d de 8|Race %d of 8|Carrera %d de 8
Corrida limpa|Clean race|Carrera limpia
Corrida pausada|Race paused|Carrera en pausa
Criação e direção: Willian|Created and directed by Willian|Creación y dirección: Willian
Créditos|Credits|Créditos
Câmera|Camera|Cámara
De novo|Again|Otra vez
Defendido!|Blocked!|¡Bloqueado!
Dificuldade|Difficulty|Dificultad
Dificuldade dos adversários|Rival difficulty|Dificultad de los rivales
Direção|Steering|Dirección
Download falhou (código %d).|Download failed (code %d).|La descarga falló (código %d).
Efeitos visuais (fumaça, faíscas, marcas de pneu)|Visual effects (smoke, sparks, tyre marks)|Efectos visuales (humo, chispas, marcas de llanta)
Em disputa|In progress|En disputa
Enfeite|Ornament|Adorno
Entendi|Got it|Entendido
Esse nome já está em uso.|That name is already taken.|Ese nombre ya está en uso.
Estatísticas|Statistics|Estadísticas
Evoluem a cada copa|Improve every cup|Mejoran en cada copa
Falha ao iniciar o download.|Could not start the download.|No se pudo iniciar la descarga.
Falta dinheiro|Not enough money|Falta dinero
Faltam %s. Dispute o torneio para ganhar mais.|You need %s more. Race in the tournament to earn it.|Faltan %s. Compite en el torneo para ganar más.
Fechar|Close|Cerrar
Ficar|Stay|Quedarse
Fim do campeonato|Championship over|Fin del campeonato
Fique entre os três primeiros para abrir o próximo campeonato.|Finish in the top three to open the next championship.|Termina entre los tres primeros para abrir el próximo campeonato.
Fraco aqui|Weak here|Débil aquí
Garagem|Garage|Garaje
Ideal|Ideal|Ideal
Idioma|Language|Idioma
Inverter direção|Invert steering|Invertir dirección
Jogo rápido|Quick race|Carrera rápida
Largada perfeita!|Perfect start!|¡Salida perfecta!
Limite de FPS|FPS limit|Límite de FPS
Moedas (%d)|Coins (%d)|Monedas (%d)
Mostrar FPS na corrida|Show FPS while racing|Mostrar FPS en carrera
Motor Godot 4 (MIT). Fonte Barlow (OFL).|Godot 4 engine (MIT). Barlow font (OFL).|Motor Godot 4 (MIT). Fuente Barlow (OFL).
Mudar a posição dos botões|Move the buttons|Mover los botones
No máximo|Maxed out|Al máximo
Nome do competidor|Racer name|Nombre del competidor
Nova pista: %s|New track: %s|Nueva pista: %s
Nova versão disponível: %s|New version available: %s|Nueva versión disponible: %s
Não foi possível verificar.|Could not check.|No se pudo verificar.
Nível inicial até o fim|Stay at starting level|Nivel inicial hasta el final
O arquivo principal estava danificado. O jogo voltou para a cópia de segurança mais recente.|The main save was damaged. The game went back to the latest backup.|El archivo principal estaba dañado. El juego volvió a la copia más reciente.
Objetivos|Goals|Objetivos
Opções|Options|Opciones
Os pontos deste campeonato serão perdidos. Dinheiro, peças e pistas continuam com você.|You will lose this championship's points. Money, parts and tracks stay with you.|Perderás los puntos de este campeonato. Dinero, piezas y pistas siguen contigo.
Para abrir:|To unlock:|Para abrir:
Permita instalar apps, volte e toque de novo.|Allow app installs, come back and tap again.|Permite instalar apps, vuelve y toca de nuevo.
Pista bloqueada|Track locked|Pista bloqueada
Pneu|Tyre|Llanta
Pontos do torneio|Tournament points|Puntos del torneo
Posição dos botões|Button layout|Posición de los botones
Procurar atualização|Check for updates|Buscar actualización
Progresso recuperado|Progress recovered|Progreso recuperado
Prêmio pela colocação|Finishing prize|Premio por posición
Prêmios ×%s|Prizes ×%s|Premios ×%s
Pódio em %s no torneio ou top 5 na %s|Podium at %s in the tournament or top 5 in the %s|Podio en %s en el torneo o top 5 en la %s
Qualidade|Quality|Calidad
Recompensas|Rewards|Recompensas
Recorde da volta|Lap record|Récord de vuelta
Reiniciar corrida|Restart race|Reiniciar carrera
Resolução de renderização|Render resolution|Resolución de render
Resposta inválida.|Invalid response.|Respuesta inválida.
Restaurar configurações padrão|Restore default settings|Restaurar ajustes
Restaurar nomes originais|Restore original names|Restaurar nombres originales
Sair|Quit|Salir
Sair do jogo?|Quit the game?|¿Salir del juego?
Salvar|Save|Guardar
Segure o botão de derrapagem nas curvas e solte para ganhar um miniturbo. Pegue as caixas para receber itens.|Hold the drift button in corners and release it for a mini-turbo. Grab the boxes to get items.|Mantén el botón de derrape en las curvas y suéltalo para un miniturbo. Toma las cajas para recibir objetos.
Sem resposta do GitHub (código %d).|No answer from GitHub (code %d).|Sin respuesta de GitHub (código %d).
Sensibilidade|Sensitivity|Sensibilidad
Seu|Owned|Tuyo
Sombras|Shadows|Sombras
Sua corrida|Your race|Tu carrera
Tamanho dos botões|Button size|Tamaño de los botones
Termine a %s no pódio|Finish the %s on the podium|Termina la %s en el podio
Toque num nome para trocar. Cada competidor tem cor, carro e capacete próprios.|Tap a name to change it. Each racer has their own colour, car and helmet.|Toca un nombre para cambiarlo. Cada competidor tiene color, auto y casco propios.
Torneio|Tournament|Torneo
Total|Total|Total
Tremor de câmera|Camera shake|Temblor de cámara
Trocar|Switch|Cambiar
Trocar de campeonato?|Switch championship?|¿Cambiar de campeonato?
Ultrapassagens (%d)|Overtakes (%d)|Adelantamientos (%d)
Use pelo menos 2 letras.|Use at least 2 letters.|Usa al menos 2 letras.
VAI!|GO!|¡YA!
VITÓRIA!|VICTORY!|¡VICTORIA!
VOLTA|LAP|VUELTA
Vença em %s no torneio ou termine a %s no pódio|Win at %s in the tournament or finish the %s on the podium|Gana en %s en el torneo o termina la %s en el podio
Ver ganho|Preview|Ver mejora
Verificando...|Checking...|Verificando...
Versão instalada:|Installed version:|Versión instalada:
Vibração|Vibration|Vibración
Vitória!|Victory!|¡Victoria!
Você|You|Tú
Você está na versão mais recente (%s).|You have the latest version (%s).|Tienes la versión más reciente (%s).
Você está no meio da %s. Começar outro apaga aquela pontuação.|You are in the middle of the %s. Starting another one erases that score.|Estás en medio de la %s. Empezar otro borra esos puntos.
Volta|Lap|Vuelta
Voltar|Back|Volver
Voltar ao menu principal|Back to main menu|Volver al menú principal
Voltar ao padrão|Reset|Restablecer
Voltas|Laps|Vueltas
Volume geral|Master volume|Volumen general
Vácuo!|Slipstream!|¡Rebufo!
ataca muito|very aggressive|ataca mucho
corrida limpa|clean racer|corre limpio
mestre da derrapagem|drift master|maestro del derrape
ousado na ultrapassagem|bold overtaker|audaz al adelantar
pistas|tracks|pistas
ÚLTIMA VOLTA|FINAL LAP|ÚLTIMA VUELTA
• Derrape segurando o botão na curva. A barra muda de cor: amarelo, azul e rosa dão miniturbos cada vez maiores.|• Hold the button to drift in corners. The bar changes colour: yellow, blue and pink give bigger and bigger mini-turbos.|• Derrapa manteniendo el botón en la curva. La barra cambia de color: amarillo, azul y rosa dan miniturbos cada vez mayores.
• Largada: segure o acelerador (ou a derrapagem) no último segundo da contagem.|• Start: hold the accelerator (or drift) in the last second of the countdown.|• Salida: mantén el acelerador (o el derrape) en el último segundo de la cuenta.
• Moedas viram dinheiro e deixam o carro um pouco mais rápido.|• Coins become money and make your car slightly faster.|• Las monedas se vuelven dinero y aceleran un poco el auto.
• O escudo segura um ataque. Guarde o óleo para quem vem colado.|• The shield blocks one attack. Save the oil for whoever is on your tail.|• El escudo detiene un ataque. Guarda el aceite para quien venga pegado.
• Siga colado em outro carro para pegar o vácuo.|• Stay close behind another car to catch its slipstream.|• Sigue de cerca a otro auto para aprovechar el rebufo.
• Tenha um pneu para cada piso: o jogo usa o melhor deles em cada pista.|• Own a tire for each surface: the game picks the best one for every track.|• Ten una llanta para cada piso: el juego usa la mejor en cada pista.
Pneu automático|Automatic tires|Llanta automática
Em cada pista, o carro usa o melhor pneu que você comprou para ele.|On each track, the car uses the best tire you bought for it.|En cada pista, el auto usa la mejor llanta que compraste para él.
O carro corre sempre com o pneu marcado.|The car always races on the selected tire.|El auto corre siempre con la llanta marcada.
A mais rápida nas retas, frágil nas batidas|Fastest on the straights, fragile in a crash|La más rápida en rectas, frágil en choques
Básico para qualquer piso|Basic, for any surface|Básica para cualquier piso
Com cravos, para neve e gelo|Studded, for snow and ice|Con clavos, para nieve y hielo
Equilibrado e fácil de guiar|Balanced and easy to drive|Equilibrado y fácil de manejar
Estabilidade e curvas|Stability and cornering|Estabilidad y curvas
Feito para derrapar|Made for drifting|Hecho para derrapar
Futurista, bom em tudo|Futuristic, good at everything|Futurista, bueno en todo
Impulsos mais fortes e mais longos|Stronger, longer boosts|Impulsos más fuertes y largos
Leve, arranca forte e gira em qualquer canto|Light, quick off the line, turns anywhere|Ligero, arranca fuerte y gira en cualquier rincón
Mais aderência no asfalto|More grip on asphalt|Más agarre en asfalto
O melhor no seco, ruim no molhado|Best in the dry, poor in the wet|La mejor en seco, mala en mojado
O topo da garagem|Top of the garage|Lo mejor del garaje
Para pistas molhadas|For wet tracks|Para pistas mojadas
Para terra, areia e deserto|For dirt, sand and desert|Para tierra, arena y desierto
Param antes e entram melhor na curva|Stop sooner and turn in better|Frenan antes y entran mejor en la curva
Perde menos fora do asfalto|Loses less off the asphalt|Pierde menos fuera del asfalto
Pesado: empurra quem estiver no caminho|Heavy: shoves anyone in the way|Pesado: empuja a quien se cruce
Potência, aceleração e velocidade máxima|Power, acceleration and top speed|Potencia, aceleración y velocidad máxima
Retomada e distribuição de potência|Pick-up and power delivery|Recuperación y entrega de potencia
Poça de óleo|Oil slick|Charco de aceite
Bomba|Bomb|Bomba
Campo|Countryside|Campo
Melão azul|Blue melon|Melón azul
Melão verde|Green melon|Melón verde
Melão amarelo|Yellow melon|Melón amarillo
Melões verdes ×3|Green melons ×3|Melones verdes ×3
Chuva|Rain|Lluvia
Cidade|City|Ciudad
Circuito noturno|Night circuit|Circuito nocturno
Circuito tradicional|Classic circuit|Circuito clásico
Com atalhos|Shortcuts|Con atajos
Com obstáculos|Obstacles|Con obstáculos
Cometa|Cometa|Cometa
Corrida|Racing|Competición
Curvas fechadas|Tight corners|Curvas cerradas
Deserto|Desert|Desierto
Duna|Duna|Duna
Escudo|Shield|Escudo
Esportivo|Sport|Deportivo
Estrada futurista|Future highway|Autopista futurista
Estreita e alarga|Narrow and wide|Estrecha y ancha
Faísca|Faísca|Faísca
Flecha|Flecha|Flecha
Floresta|Forest|Bosque
Freios|Brakes|Frenos
Imperador|Imperador|Imperador
Longas retas|Long straights|Rectas largas
Montanha|Mountain|Montaña
Motor|Engine|Motor
Neve e gelo|Snow and ice|Nieve y hielo
Parque de diversões|Amusement park|Parque de diversiones
Porto|Harbour|Puerto
Praia|Beach|Playa
Raio|Lightning|Rayo
Rolo|Rolo|Rolo
Rua|Street|Calle
Sinuoso|Winding|Sinuoso
Subidas e descidas|Ups and downs|Subidas y bajadas
Superaceleração|Super boost|Superaceleración
Suspensão|Suspension|Suspensión
Terra e areia|Dirt and sand|Tierra y arena
Transmissão|Transmission|Transmisión
Trovão|Trovão|Trovão
Turbo|Turbo|Turbo
Vulcão|Volcano|Volcán
Zangão|Zangão|Zangão
Ímã de moedas|Coin magnet|Imán de monedas
Acerte 40 adversários|Hit 40 rivals|Acierta a 40 rivales
Colete 300 moedas|Collect 300 coins|Junta 300 monedas
Desbloqueie 25 pistas|Unlock 25 tracks|Desbloquea 25 pistas
Faça 100 ultrapassagens|Make 100 overtakes|Haz 100 adelantamientos
Seja campeão de 10 copas|Win 10 cups|Gana 10 copas
Seja campeão de uma copa|Win a cup|Gana una copa
Solte 80 miniturbos na derrapagem|Release 80 drift mini-turbos|Suelta 80 miniturbos al derrapar
Suba ao pódio 3 vezes|Reach the podium 3 times|Sube al podio 3 veces
Tenha 4 carros na garagem|Own 4 cars|Ten 4 autos en el garaje
Termine sua primeira corrida|Finish your first race|Termina tu primera carrera
Vença 25 corridas|Win 25 races|Gana 25 carreras
Vença 5 corridas|Win 5 races|Gana 5 carreras
De fábrica|Stock|De fábrica
Preparado|Tuned|Preparado
Competição|Competition|Competición
Biturbo V|Twin-turbo V|Biturbo V
Protótipo|Prototype|Prototipo
Sem turbo|No turbo|Sin turbo
Baixa pressão|Low pressure|Baja presión
Geometria variável|Variable geometry|Geometría variable
Alta pressão|High pressure|Alta presión
Duplo estágio|Twin stage|Doble etapa
Padrão|Standard|Estándar
Reforçada|Reinforced|Reforzada
Esportiva|Sport|Deportiva
Ajustável|Adjustable|Ajustable
Ativa|Active|Activa
5 marchas|5-speed|5 marchas
6 marchas curtas|Short 6-speed|6 marchas cortas
Semiautomática|Semi-automatic|Semiautomática
Dupla embreagem|Dual clutch|Doble embrague
Sequencial de pista|Track sequential|Secuencial de pista
Discos ventilados|Vented discs|Discos ventilados
Pinças de corrida|Racing calipers|Pinzas de carrera
Carbono|Carbon|Carbono
Brilhante|Gloss|Brillante
Metálica|Metallic|Metálica
Fosca|Matte|Mate
Perolada|Pearl|Perlada
Cromada|Chrome|Cromada
Lisa|Plain|Lisa
Faixas|Stripes|Franjas
Chamas|Flames|Llamas
Quadriculada|Checkered|A cuadros
Relâmpago|Bolt|Relámpago
Camuflada|Camo|Camuflada
Degradê|Fade|Degradado
Tigre|Tiger|Tigre
Bolinhas|Dots|Lunares
Clássica|Classic|Clásica
Raiada|Spoked|De rayos
Estrela|Star|Estrella
Turbina|Turbine|Turbina
Blindada|Armoured|Blindada
Neon|Neon|Neón
Sem aerofólio|No wing|Sin alerón
Rabo de pato|Ducktail|Cola de pato
Esporte|Sport|Deportivo
GT|GT|GT
Duplo|Double|Doble
Asa de cometa|Comet wing|Ala de cometa
Original|Original|Original
Tubular|Tube bar|Tubular
Dentes|Teeth|Dientes
Lâmina neon|Neon blade|Lámina neón
Sem efeito|No effect|Sin efecto
Chama azul|Blue flame|Llama azul
Chama verde|Green flame|Llama verde
Chama rosa|Pink flame|Llama rosa
Neon ciano|Cyan neon|Neón cian
Neon roxo|Purple neon|Neón violeta
Neon ouro|Gold neon|Neón dorado
Copa Estreante|Rookie Cup|Copa Novato
Copa Bairro|Neighbourhood Cup|Copa Barrio
Copa Litoral|Coast Cup|Copa Litoral
Copa Estadual|State Cup|Copa Estatal
Copa Faísca|Spark Cup|Copa Chispa
Copa Nacional|National Cup|Copa Nacional
Copa Relâmpago|Lightning Cup|Copa Relámpago
Copa Continental|Continental Cup|Copa Continental
Copa Mundial|World Cup|Copa Mundial
Copa Crazy|Crazy Cup|Copa Crazy
Asfalto|Asphalt|Asfalto
Pista molhada|Wet track|Pista mojada
Molhado|Wet|Mojado
Terra|Dirt|Tierra
Areia|Sand|Arena
Neve|Snow|Nieve
Gelo|Ice|Hielo
Energia|Energy|Energía
Pista de energia|Energy track|Pista de energía
Extensão|Length|Extensión
Piso|Surface|Piso
Melhor volta|Best lap|Mejor vuelta
Tempo total|Total time|Tiempo total
Velocidade máxima|Top speed|Velocidad máxima
Ultrapassagens|Overtakes|Adelantamientos
Miniturbos|Mini-turbos|Miniturbos
Acertos feitos e recebidos|Hits given and taken|Aciertos dados y recibidos
Corridas|Races|Carreras
Vitórias|Wins|Victorias
Pódios|Podiums|Podios
Campeonatos vencidos|Championships won|Campeonatos ganados
Moedas coletadas|Coins collected|Monedas juntadas
Acertos com itens|Item hits|Aciertos con objetos
Distância|Distance|Distancia
Tempo de pista|Track time|Tiempo en pista
Dinheiro ganho|Money earned|Dinero ganado
Velocidade|Speed|Velocidad
Aceleração|Acceleration|Aceleración
Curvas|Cornering|Curvas
Estabilidade|Stability|Estabilidad
Derrapagem|Drift|Derrape
Peso|Weight|Peso
Recuperação|Recovery|Recuperación
Aderência|Grip|Agarre
Fácil|Easy|Fácil
Médio|Medium|Medio
Difícil|Hard|Difícil
Insano|Insane|Demente
Carros|Cars|Autos
Peças|Parts|Piezas
Pneus|Tyres|Llantas
Pintura|Paint|Pintura
Adesivos|Decals|Calcos
Rodas|Wheels|Ruedas
Aerofólio|Wing|Alerón
Para-choque|Bumper|Parachoques
Efeitos|Effects|Efectos
Piloto|Driver|Piloto
Cor principal|Main colour|Color principal
Segunda cor|Second colour|Segundo color
Orelhas de gato|Cat ears|Orejas de gato
Moicano|Mohawk|Mohicano
Chifres|Horns|Cuernos
Antenas|Antennae|Antenas
Hélice|Propeller|Hélice
Barbatana|Fin|Aleta
Coroa|Crown|Corona
Coelho|Bunny|Conejo
Fones|Headphones|Audífonos
Boné|Cap|Gorra
Gráficos|Graphics|Gráficos
Áudio|Audio|Audio
Controles|Controls|Controles
Jogabilidade|Gameplay|Jugabilidad
Sistema|System|Sistema
Baixa|Low|Baja
Média|Medium|Media
Alta|High|Alta
Ultra|Ultra|Ultra
Desligadas|Off|Apagadas
Simples|Simple|Simples
Completas|Full|Completas
Música|Music|Música
Efeitos sonoros|Sound effects|Efectos de sonido
Motores|Engines|Motores
Botões|Buttons|Botones
Volante deslizante|Sliding wheel|Volante deslizante
Inclinar o celular|Tilt the phone|Inclinar el celular
Perto|Close|Cerca
Normal|Normal|Normal
Longe|Far|Lejos
Capô|Hood|Capó
Solte a derrapagem na saída da curva para usar o miniturbo onde ele rende mais.|Release the drift at the corner exit, where the mini-turbo pays off most.|Suelta el derrape a la salida de la curva, donde el miniturbo rinde más.
O pneu certo para o piso vale mais do que um nível de motor.|The right tyre is worth more than an engine level.|La llanta correcta vale más que un nivel de motor.
Atalhos são de terra: guarde um turbo para eles.|Shortcuts are dirt roads: save a turbo for them.|Los atajos son de tierra: guarda un turbo para ellos.
Dez moedas no bolso deixam o carro 3% mais rápido.|Ten coins in your pocket make the car 3% faster.|Diez monedas en el bolsillo hacen el auto 3% más rápido.
Melão azul a caminho? Um escudo resolve.|Blue melon coming? A shield will do.|¿Viene un melón azul? Un escudo lo resuelve.
Carro pesado empurra. Carro leve arranca.|Heavy cars shove. Light cars launch.|El auto pesado empuja. El ligero arranca.
º|.|º
Virar à esquerda|Steer left|Girar a la izquierda
Virar à direita|Steer right|Girar a la derecha
Acelerar|Accelerate|Acelerar
Frear|Brake|Frenar
Derrapar|Drift|Derrapar
Pular|Jump|Saltar
• Pule para passar por cima de óleo, obstáculos e melões no chão.|• Jump over oil, obstacles and melons on the ground.|• Salta por encima del aceite, los obstáculos y los melones del suelo.
Não deu para desviar? Pule pouco antes do óleo ou do obstáculo.|No room to dodge? Jump just before the oil or obstacle.|¿No hay espacio para esquivar? Salta justo antes del aceite o del obstáculo.
Usar item|Use item|Usar objeto
Trocar câmera|Change camera|Cambiar cámara
Pausar|Pause|Pausar
Controle|Controller|Control
Analógico esquerdo|Left stick|Stick izquierdo
Analógico direito|Right stick|Stick derecho
Eixo|Axis|Eje
Cruz|Cross|Cruz
Círculo|Circle|Círculo
Quadrado|Square|Cuadrado
Triângulo|Triangle|Triángulo
Direcional|D-pad|Cruceta
Botão|Button|Botón
Nenhum controle conectado|No controller connected|Ningún control conectado
Pronto para jogar e navegar nos menus.|Ready to race and browse the menus.|Listo para jugar y navegar en los menús.
Ligue pelo cabo USB ou pareie no Bluetooth do celular. O jogo reconhece na hora.|Plug it in by USB or pair it in your phone's Bluetooth settings. The game detects it right away.|Conéctalo por USB o empareja en el Bluetooth del celular. El juego lo reconoce al instante.
Configurar botões|Set up buttons|Configurar botones
Controle externo (USB ou Bluetooth)|External controller (USB or Bluetooth)|Control externo (USB o Bluetooth)
Botões do controle|Controller buttons|Botones del control
Escolha uma ação e aperte o botão que você quer usar.|Pick an action, then press the button you want.|Elige una acción y presiona el botón que quieras usar.
Folga do analógico|Stick dead zone|Zona muerta del stick
A barra verde acende quando a ação é apertada: use para testar. Cada modelo de controle guarda a própria configuração.|The green bar lights up while an action is pressed, so you can test it. Each controller model keeps its own setup.|La barra verde se enciende al presionar la acción: úsala para probar. Cada modelo de control guarda su configuración.
Restaurar botões|Reset buttons|Restaurar botones
Aperte o novo botão|Press the new button|Presiona el nuevo botón
Botões trocados|Buttons swapped|Botones intercambiados
%s passou a usar %s.|%s now uses %s.|%s ahora usa %s.
Cancela sozinho em %d s|Cancels in %d s|Se cancela en %d s
O controle foi desconectado.|The controller was disconnected.|El control se desconectó.
O download abriu no navegador. Toque no arquivo baixado para instalar.|The download opened in your browser. Tap the downloaded file to install.|La descarga se abrió en el navegador. Toca el archivo descargado para instalar.
recorde|record|récord
Controle conectado|Controller connected|Control conectado
Toque na tela|Touch screen|Pantalla táctil
Termine a %s entre os três primeiros, no jogo rápido|Finish %s in the top three in quick race|Termina %s entre los tres primeros, en carrera rápida
Dia|Day|Día
Noite|Night|Noche
Nevando|Snowing|Nevando
Tempo seco|Dry weather|Tiempo seco
Com chuva, o pneu de chuva segura em qualquer piso. O clima aparece antes da largada.|In the rain, rain tires grip on any surface. The weather is shown before the start.|Con lluvia, el neumático de lluvia agarra en cualquier piso. El clima aparece antes de la salida.
Tatu|Armadillo|Armadillo
Raposa|Fox|Zorro
Tornado|Tornado|Tornado
Titã|Titan|Titán
Casco largo: aguenta pancada e anda bem na terra|Wide shell: takes hits and runs well on dirt|Caparazón ancho: aguanta golpes y anda bien en tierra
Cupê arisco, carrega o miniturbo num instante|Lively coupe that charges mini-turbos in no time|Cupé nervioso, carga el miniturbo en un instante
Arranque brutal e frente afiada|Brutal launch and a sharp front end|Arranque brutal y frente afilado
Máquina gigante de corrida: velocidade e força|Giant racing machine: speed and muscle|Máquina gigante de carreras: velocidad y fuerza
Aerodinâmica|Aerodynamics|Aerodinámica
Velocidade final e firmeza em alta|Top speed and high-speed grip|Velocidad punta y firmeza en alta
Diferencial|Differential|Diferencial
Derrapagem e tração na saída da curva|Drifting and traction out of corners|Derrape y tracción a la salida de la curva
Chassi|Chassis|Chasis
Peso nas batidas e recuperação rápida|Weight in crashes and quick recovery|Peso en los choques y recuperación rápida
Assoalho liso|Flat floor|Fondo plano
Defletores|Deflectors|Deflectores
Difusor|Diffuser|Difusor
Aberto|Open|Abierto
Autoblocante|Limited slip|Autoblocante
Eletrônico|Electronic|Electrónico
De série|Standard|De serie
Soldado|Seam-welded|Soldado
Gaiola leve|Light cage|Jaula ligera
Alumínio|Aluminum|Aluminio
Fibra de carbono|Carbon fiber|Fibra de carbono
Dunas e lagoas|Dunes and lagoons|Dunas y lagunas
Cânion de terra|Dirt canyon|Cañón de tierra
Savana|Savanna|Sabana
Centro da cidade|Downtown|Centro de la ciudad
Bairro histórico|Old town|Barrio histórico
Selva tropical|Tropical jungle|Selva tropical
Aeroporto|Airport|Aeropuerto
Geleira|Glacier|Glaciar
Com ponte|With bridge|Con puente
Ruas da cidade|City streets|Calles de la ciudad
Copa Sertão|Backcountry Cup|Copa Sertón
Copa Metrópole|Metropolis Cup|Copa Metrópolis
Copa Aventura|Adventure Cup|Copa Aventura
Copa Tempestade|Storm Cup|Copa Tormenta
Copa Lendária|Legend Cup|Copa Legendaria
Copa Suprema|Supreme Cup|Copa Suprema
Desbloqueie as 70 pistas|Unlock all 70 tracks|Desbloquea las 70 pistas
Caveira|Skull|Calavera
• A caveira persegue o carro da frente de qualquer distância.|• The skull chases the car ahead from any distance.|• La calavera persigue al auto de adelante desde cualquier distancia.
Copiar relatório|Copy report|Copiar informe
Copiar relatório de falha|Copy crash report|Copiar informe de fallo
Usar gráficos mais leves|Use lighter graphics|Usar gráficos más ligeros
O jogo fechou sozinho|The game closed unexpectedly|El juego se cerró solo
Seu progresso está salvo. Se acontecer de novo, copie o relatório e envie para quem mantém o jogo: ele diz em que ponto parou.|Your progress is saved. If it happens again, copy the report and send it to the game's developer: it shows where it stopped.|Tu progreso está guardado. Si vuelve a pasar, copia el informe y envíalo a quien mantiene el juego: indica dónde se detuvo.
• Algo persegue você? Pule quando aparecer PULE! na tela, ou use o escudo.|• Something chasing you? Jump when JUMP! shows on screen, or use a shield.|• ¿Algo te persigue? Salta cuando aparezca ¡SALTA! en pantalla, o usa el escudo.
PULE!|JUMP!|¡SALTA!
Escapou!|Dodged!|¡Escapaste!
%s pulou e escapou|%s jumped and dodged it|%s saltó y escapó
Avaliar o aparelho e recomendar|Test device and recommend|Evaluar el dispositivo y recomendar
Avaliando o aparelho|Testing your device|Evaluando el dispositivo
Testando: %s|Testing: %s|Probando: %s
Leva cerca de um minuto. Deixe o jogo aberto na tela.|Takes about a minute. Keep the game open on screen.|Tarda cerca de un minuto. Deja el juego abierto en pantalla.
Muito leve|Very light|Muy ligera
Leve|Light|Ligera
Alta, sombras simples|High, simple shadows|Alta, sombras simples
Alta, sombras completas|High, full shadows|Alta, sombras completas
Recomendado|Recommended|Recomendado
Efeitos visuais|Visual effects|Efectos visuales
Ligados|On|Activados
Desligados|Off|Desactivados
Avaliação do aparelho|Device test|Evaluación del dispositivo
Já está no recomendado|Already at the recommended settings|Ya está en lo recomendado
Aplicar|Apply|Aplicar
Manter como está|Keep as is|Dejar como está
Mesmo no nível mais leve o aparelho não manteve 60 FPS. Limitar em 30 deixa a corrida mais regular.|Even at the lightest level the device could not hold 60 FPS. Capping at 30 makes racing smoother.|Ni en el nivel más ligero el dispositivo mantuvo 60 FPS. Limitar a 30 hace la carrera más estable.
O aparelho tem pouca memória.|The device has little memory.|El dispositivo tiene poca memoria.
A memória do aparelho não recomenda a Ultra.|Device memory is not enough for Ultra.|La memoria del dispositivo no es suficiente para Ultra.
O jogo já fechou sozinho nesta versão com qualidade maior.|This version already closed unexpectedly at higher quality.|Esta versión ya se cerró sola con calidad mayor.
Abra 10 pistas especiais|Open 10 special tracks|Abre 10 pistas especiales
Abra as 30 pistas especiais|Open all 30 special tracks|Abre las 30 pistas especiales
Ir para o torneio|Go to the tournament|Ir al torneo
Pista especial|Special track|Pista especial
Pista especial aberta:|Special track opened:|Pista especial abierta:
Pistas especiais|Special tracks|Pistas especiales
Pistas especiais abertas: toque para correr|Special tracks open: tap to race|Pistas especiales abiertas: toca para correr
Seja campeão (1º lugar) para abrir 2 pistas especiais|Win the cup (1st place) to open 2 special tracks|Sé campeón (1.er lugar) para abrir 2 pistas especiales
Seja campeão da %s (1º lugar) para abrir|Win the %s (1st place) to open|Sé campeón de la %s (1.er lugar) para abrir
São 30 mundos. Cada copa vencida em 1º lugar abre dois deles, aqui e na tela do torneio. Elas não abrem no jogo rápido.|There are 30 worlds. Each cup won in 1st place opens two of them, here and on the tournament screen. They do not open in quick race.|Son 30 mundos. Cada copa ganada en 1.er lugar abre dos, aquí y en la pantalla del torneo. No se abren en carrera rápida.
Revoada de araras|Flight of macaws|Bandada de guacamayos
Chuva de folhas|Falling leaves|Lluvia de hojas
Neblina da mata|Jungle mist|Neblina de la selva
Rugido do Tiranossauro|Tyrannosaurus roar|Rugido del tiranosaurio
Erupção no horizonte|Eruption on the horizon|Erupción en el horizonte
Voo dos pterodáctilos|Pterodactyl flight|Vuelo de los pterodáctilos
A baleia passa por cima|The whale passes overhead|La ballena pasa por encima
Cardume de peixes|School of fish|Banco de peces
Erupção de bolhas|Bubble eruption|Erupción de burbujas
Chuva de meteoros|Meteor shower|Lluvia de meteoros
Esquadrilha de naves|Starship squadron|Escuadrilla de naves
Explosão solar|Solar flare|Explosión solar
O dragão cospe fogo|The dragon breathes fire|El dragón escupe fuego
Cavalaria a galope|Galloping cavalry|Caballería al galope
Festa do reino|Kingdom festival|Fiesta del reino
Grande erupção|Great eruption|Gran erupción
Gêiseres em fúria|Raging geysers|Géiseres furiosos
Bombas de lava|Lava bombs|Bombas de lava
Aurora boreal intensa|Bright northern lights|Aurora boreal intensa
Salto da baleia|Whale leap|Salto de la ballena
Nevasca repentina|Sudden blizzard|Ventisca repentina
Tempestade de areia|Sandstorm|Tormenta de arena
Estouro da cavalhada|Horse stampede|Estampida de caballos
Dinamite no cânion|Canyon dynamite|Dinamita en el cañón
Nuvem de morcegos|Cloud of bats|Nube de murciélagos
Relâmpagos|Lightning|Relámpagos
O fantasma gigante|The giant ghost|El fantasma gigante
Chuva de confeitos|Sprinkle shower|Lluvia de confites
Fonte de chocolate|Chocolate fountain|Fuente de chocolate
Fogos de açúcar|Sugar fireworks|Fuegos de azúcar
Praga de escaravelhos|Scarab plague|Plaga de escarabajos
Tempestade do deserto|Desert storm|Tormenta del desierto
Luz das pirâmides|Light of the pyramids|Luz de las pirámides
Vendaval de pétalas|Petal gale|Vendaval de pétalos
Revoada das garças|Flight of herons|Bandada de garzas
Festival de fogos|Fireworks festival|Festival de fuegos
A grande migração|The great migration|La gran migración
Rugido do leão|Lion's roar|Rugido del león
Revoada no entardecer|Birds at dusk|Bandada al atardecer
Apagão de neon|Neon blackout|Apagón de neón
Comboio voador|Flying convoy|Convoy volador
Show de hologramas|Hologram show|Show de hologramas
Blocos caindo|Falling blocks|Bloques que caen
Desfile dos bonecos|Toy parade|Desfile de muñecos
Festa de confete|Confetti party|Fiesta de confeti
Jatos de fogo|Jets of fire|Chorros de fuego
Dança dos diabretes|Dance of the imps|Danza de los diablillos
Tremor do submundo|Underworld tremor|Temblor del inframundo
Golfinhos saltam sobre a pista|Dolphins leap over the track|Delfines saltan sobre la pista
Arco-íris|Rainbow|Arcoíris
Gaivotas em revoada|Flock of seagulls|Bandada de gaviotas
Desmoronamento|Cave-in|Derrumbe
Enxame de morcegos|Swarm of bats|Enjambre de murciélagos
Cristais cantantes|Singing crystals|Cristales cantores
Cavalgada dos pégasos|Ride of the pegasi|Cabalgata de los pegasos
Chuva de estrelas|Star shower|Lluvia de estrellas
O dragão das nuvens|The cloud dragon|El dragón de las nubes
Dança das fadas|Dance of the fairies|Danza de las hadas
Chuva de vaga-lumes|Firefly shower|Lluvia de luciérnagas
A floresta acende|The forest lights up|El bosque se enciende
Corrida de bigas|Chariot race|Carrera de cuadrigas
Revoada das pombas|Flight of doves|Bandada de palomas
Triunfo do imperador|The emperor's triumph|Triunfo del emperador
Queda de folhas gigantes|Giant falling leaves|Caída de hojas gigantes
Revoada na copa|Birds in the canopy|Bandada en la copa
Raios de sol na mata|Sunbeams in the woods|Rayos de sol en el bosque
Batalha naval|Naval battle|Batalla naval
Chuva de moedas|Coin shower|Lluvia de monedas
O tubarão ataca|The shark attacks|El tiburón ataca
Avalanche ao longe|Distant avalanche|Avalancha a lo lejos
Rebanho de cabras|Herd of goats|Rebaño de cabras
Nevasca alpina|Alpine blizzard|Ventisca alpina
Jato de faíscas|Jet of sparks|Chorro de chispas
Marcha dos robôs|March of the robots|Marcha de los robots
Alerta vermelho|Red alert|Alerta roja
Desfile das arraias|Parade of rays|Desfile de las rayas
Despertar dos cristais|Awakening of the crystals|Despertar de los cristales
Maré de águas-vivas|Tide of jellyfish|Marea de medusas
Nuvem de borboletas|Cloud of butterflies|Nube de mariposas
Ventania de pétalas|Petal windstorm|Ventarrón de pétalos
Corrida dos coelhos|Rabbit run|Carrera de los conejos
Arco-íris na névoa|Rainbow in the mist|Arcoíris en la bruma
Tromba-d'água|Flash flood|Tromba de agua
Piracema|Fish run|Salto de los peces
Frota de dirigíveis|Airship fleet|Flota de dirigibles
Escape de vapor|Steam burst|Escape de vapor
As badaladas do relógio|The clock strikes|Las campanadas del reloj
Passagem dos mamutes|Passing of the mammoths|Paso de los mamuts
Nevasca glacial|Glacial blizzard|Ventisca glacial
Ruptura da geleira|Glacier break|Ruptura del glaciar
Floresta Amazônica|Amazon Rainforest|Selva Amazónica
Era dos Dinossauros|Age of Dinosaurs|Era de los Dinosaurios
Reino Submarino|Undersea Kingdom|Reino Submarino
Corrida Espacial|Space Race|Carrera Espacial
Reino Medieval|Medieval Kingdom|Reino Medieval
Mundo dos Vulcões|World of Volcanoes|Mundo de los Volcanes
Polo Norte Congelado|Frozen North Pole|Polo Norte Helado
Velho Oeste|Wild West|Viejo Oeste
Mansão Assombrada|Haunted Mansion|Mansión Embrujada
Reino dos Doces|Candy Kingdom|Reino de los Dulces
Egito Antigo|Ancient Egypt|Antiguo Egipto
Japão das Cerejeiras|Cherry Blossom Japan|Japón de los Cerezos
Safári Africano|African Safari|Safari Africano
Cidade Cyberpunk|Cyberpunk City|Ciudad Cyberpunk
Quarto dos Brinquedos|Toy Room|Cuarto de los Juguetes
Mundo Infernal|Underworld|Mundo Infernal
Ilha Tropical|Tropical Island|Isla Tropical
Mina Abandonada|Abandoned Mine|Mina Abandonada
Reino das Nuvens|Kingdom of the Clouds|Reino de las Nubes
Floresta Mágica|Magic Forest|Bosque Mágico
Roma Antiga|Ancient Rome|Antigua Roma
Árvores Gigantes|Giant Trees|Árboles Gigantes
Ilha dos Piratas|Pirate Island|Isla de los Piratas
Montanhas Alpinas|Alpine Mountains|Montañas Alpinas
Fábrica dos Robôs|Robot Factory|Fábrica de Robots
Cidade Perdida de Atlântida|Lost City of Atlantis|Ciudad Perdida de Atlántida
Campo das Flores|Flower Fields|Campo de las Flores
Cachoeiras Gigantes|Giant Waterfalls|Cascadas Gigantes
Cidade Steampunk|Steampunk City|Ciudad Steampunk
Era do Gelo|Ice Age|Era de Hielo
'''
R = {}
for l in T.strip().split('\n'):
    k, e, s = l.split('|'); R[k] = [e, s]
base = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
json.dump(R, open(base + '/assets/lang.json', 'w'), ensure_ascii=False, indent=0)
# confere se falta algum texto usado em UI.L("...")
used = set()
for f in glob.glob(base + '/scripts/*.gd'): used |= set(re.findall(r'UI\.L\("((?:[^"\\]|\\.)*)"\)', open(f).read())) | set(re.findall(r'\bL\("([^"]+)"\)', open(f).read()))
d = open(base + '/scripts/data.gd').read()
used |= set(re.findall(r'(?:desc|t)="([^"]{4,})"', d)) | {x for x in re.findall(r'name="([^"]*)"', d)} | set(re.findall(r'\{n="([^"]+)"', open(base + '/scripts/worlds.gd').read())) | set(re.findall(r'\["([^"]+)", "w_', open(base + '/scripts/worlds.gd').read()))
used -= {x for x in re.findall(r'\{name="([^"]*)", car=', d)} | {'mira', 'busca', 'solta', 'lider', 'todos'}
print(len(R), 'textos; faltando:', sorted(used - set(R)))
