extends RefCounted
## O workflow lê NAME daqui e grava CODE no build. Troque NAME e NOTES para lançar versão nova.
const NAME := "1.4.0"
const CODE := 1
const JAVA := false  # patch.py troca para true no build do GitHub, que inclui CartUpdater
const REPO := "willianwrr1-oss/Crazy-Cart"
const NOTES := "O jogo agora se chama Kart Racer, com logo, abertura e ícone novos. Poça de óleo no lugar da banana e cifrão no lugar das estrelas."
