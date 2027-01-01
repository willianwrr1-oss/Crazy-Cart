extends RefCounted
## O workflow lê NAME daqui e grava CODE no build. Troque NAME e NOTES para lançar versão nova.
const NAME := "1.8.0"
const CODE := 1
const JAVA := false  # patch.py troca para true no build do GitHub, que inclui CartUpdater
const REPO := "willianwrr1-oss/Crazy-Cart"
const NOTES := "Opções > Gráficos: avalia o aparelho e recomenda a melhor configuração, aplicada se você aceitar."
