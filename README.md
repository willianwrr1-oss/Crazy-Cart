# Kart Racer

**Race Hard. Win Big!** Corrida arcade 3D para Android, feita em Godot 4.4.1 (renderizador Mobile).

- 70 pistas em 20 ambientes, 2 abertas no início; 15 campeonatos de 8 corridas
- 30 pistas especiais temáticas (scripts/worlds.gd): cada copa vencida em 1º lugar abre duas, jogáveis na tela do torneio e no jogo rápido
- Dia, noite e chuva sorteados a cada corrida, pontes em que a pista passa por cima de si mesma e circuitos de rua
- 10 competidores com nomes editáveis, 4 níveis de dificuldade, rivais que evoluem ou ficam no nível inicial
- 12 carros, 8 peças com níveis, 6 tipos de pneu, pintura, adesivos, rodas, aerofólios, para-choques, efeitos e piloto
- 12 itens (com a caveira, que persegue o próximo carro), moedas, atalhos, rampas, obstáculos móveis, derrapagem com miniturbo e vácuo
- Salvamento automático com cópia de segurança e retomada de corrida interrompida
- Toque, inclinação ou controle externo (USB ou Bluetooth) com botões configuráveis por modelo
- Português, inglês e espanhol

## Gerar o APK

Envie tudo para o repositório `willianwrr1-oss/Crazy-Cart`. A cada envio, a ação **Gerar APK** confere as regras, compila, assina e publica uma Release com `Crazy-Cart.apk`. O botão **Opções > Sistema > Procurar atualização** lê essa Release; para isso o repositório precisa ser público.

Versão nova: troque `NAME` e `NOTES` em `scripts/version.gd`. O número interno (`versionCode`) é gerado pelo horário.

A chave `signing/release.jks` assina as atualizações. Se ela mudar, o Android exige desinstalar o jogo. Como fica num repositório público, qualquer pessoa pode copiá-la; para maior proteção, guarde-a em *Secrets* do GitHub.

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `scripts/data.gd` | carros, peças, pistas, copas, itens, rivais, prêmios |
| `scripts/track.gd` | traçado gerado por semente, validação, atalhos |
| `scripts/sim.gd`, `kart.gd` | física, adversários, itens e regras, sem visual |
| `scripts/track_view.gd`, `car_view.gd`, `kart_node.gd` | cenário e carros em 3D |
| `scripts/race.gd`, `hud.gd` | cena da corrida, câmera, controles e painel |
| `scripts/screens.gd`, `garage.gd`, `main.gd` | telas, loja, torneio e progressão |
| `scripts/store.gd` | salvamento |
| `tools/` | geradores de modelos, sons, ícones e textos, e a conferência automática |

## Conferência

```
godot --headless --path . --fixed-fps 60 -- --selftest        # PART=regras, pistas ou equilibrio
SHOTS=/tmp ONLY=home,race TR=0 godot --path . -- --shots      # imagens das telas
```

## iOS

O jogo não usa nada exclusivo do Android fora do atualizador, mas o app para iPhone precisa ser exportado pelo Godot num Mac com Xcode e conta de desenvolvedor da Apple.

## Créditos

Modelos, sons, músicas e pistas originais. Motor Godot (MIT). Fonte Barlow (OFL, em `assets/fonts/OFL.txt`).
