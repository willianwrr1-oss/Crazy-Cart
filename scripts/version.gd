extends RefCounted
## O workflow lê NAME daqui e grava CODE no build. Troque NAME e NOTES para lançar versão nova.
const NAME := "1.8.2"
const CODE := 1
const JAVA := false  # patch.py troca para true no build do GitHub, que inclui CartUpdater
const REPO := "willianwrr1-oss/Crazy-Cart"
const NOTES := "Pneu automático: em cada pista, o carro usa o melhor pneu que você comprou para ele."
