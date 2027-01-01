extends RefCounted
## O workflow lê NAME daqui e grava CODE no build. Troque NAME e NOTES para lançar versão nova.
const NAME := "1.8.1"
const CODE := 1
const JAVA := false  # patch.py troca para true no build do GitHub, que inclui CartUpdater
const REPO := "willianwrr1-oss/Crazy-Cart"
const NOTES := "Jogo rápido e torneio separados: pistas do jogo rápido abrem uma a uma, com 3º lugar ou melhor nele. O torneio abre só as copas."
