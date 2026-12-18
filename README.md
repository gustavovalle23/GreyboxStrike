# Greybox Strike

FPS tático em equipes, 5×5, rodadas por eliminação, no espírito dos protótipos "greybox": tudo é bloco, cor e grade. Feito em Godot 4.8 só com código.

## Rodar
```sh
make run      # abre o menu: offline, hospedar ou entrar
make check    # testes + simulação de bots (~2 s)
make smoke    # joga sozinho e salva screenshots em smoke/ (~3 s)
make net      # testa host + cliente na mesma máquina (~2 s)
make host     # abre direto o lobby como host (NAME=Gustavo opcional)
make join     # entra num host (IP=192.168.0.10, padrão 127.0.0.1)
```
O Godot fica em `.tools/` (não precisa instalar). Se `.tools/` não existir, baixe o Godot 4.8 para macOS e descompacte o `Godot.app` lá, ou tenha `godot` no PATH.

## Multiplayer
Até 10 jogadores, e os bots completam os times de 5. Quem hospeda clica em **Hospedar partida**, e o menu mostra o IP que os amigos digitam em **Entrar**. Quando todos estiverem na lista, o host clica em **Iniciar partida**. Os times alternam por ordem de entrada (host azul, o próximo vermelho, e assim por diante).

- Na mesma rede (Wi-Fi ou cabo) funciona direto. Pela internet, quem hospeda precisa liberar a porta UDP 24600 no roteador, ou o grupo usa uma VPN como Tailscale ou ZeroTier e entra pelo IP dela.
- No macOS, na primeira vez em que você hospedar, o sistema pergunta se o Godot pode aceitar conexões. Responda que sim.
- Pela linha de comando: `godot --path . -- --host [--port=24600] [--name=Nome]` ou `-- --join=IP[:porta] [--name=Nome]`.
- Não dá para entrar com a partida já em andamento. Se alguém sair no meio, um bot assume o lugar.
- O host decide rodadas, tiros, dano e crescimento. Cada cliente controla o próprio movimento, então não há proteção contra trapaça: é para jogar entre amigos.

## Controles
WASD mover · mouse mirar · clique atirar · botão direito luneta · Shift andar devagar · Ctrl/C agachar · Espaço pular · R recarregar · 1 arma principal · 2 pistola · 3 granada explosiva · 4 granada de luz · B comprar · Tab placar · Esc soltar o mouse (clique para voltar).

## Regras
- Azul (você + 4 bots) contra Vermelho (5 bots).
- 5 s congelado no início da rodada, 1:55 de rodada. Vence quem eliminar o outro time; no tempo, vence quem tiver mais gente viva (igual = empate).
- Primeiro a 5 rodadas vence a partida.
- Cabeça ×4, pernas ×0,75. Não há fogo amigo.

## Armas e economia
| Item | Preço | Dano | Notas |
|---|---|---|---|
| Pistola | grátis | 26 | Todo mundo começa e renasce com ela. Semiautomática, pente de 12, um tiro na cabeça mata. |
| Fuzil | $2900 | 30 | Automático, pente de 30, 4 tiros no corpo. |
| Fuzil de precisão | $4600 | 115 | Um tiro no corpo mata. Ferrolho (1,4 s entre tiros), pente de 5. Sem luneta é muito impreciso; com luneta (botão direito) o zoom é forte e você anda devagar. Deixa o jogador 15% mais lento. Abate paga só $100. |
| Granada explosiva | $300 | até 98 | Explode 1,6 s depois de lançada; o dano cai com a distância (raio de 8 m) e paredes protegem. Uma por vez. |
| Granada de luz | $200 | — | Estoura 1,4 s depois. Cega por até 3,5 s quem estiver olhando para ela (de lado, metade; de costas, quase nada), inclusive o próprio time. Até duas. |

- Compras: tecla **B** durante o congelamento e os primeiros 15 s da rodada (o HUD mostra o tempo que falta). Teclas 1–4 compram com o menu aberto.
- Dinheiro: começa com $800. Abate paga $300 ($100 com o fuzil de precisão). Vitória paga $3000, empate $1800 e derrota $1400, mais $500 por derrota seguida (até $3400). Máximo de $16000.
- Quem sobrevive mantém o que tem; quem morre volta só com a pistola. O placar (Tab) mostra o dinheiro do seu time.
- Os bots também compram (fuzil quando dá; um por time prefere o fuzil de precisão) e lançam granadas quando avistam alguém entre 7 e 26 m.
- Crescimento: a partir do 3º abate na mesma rodada o combatente cresce (1,2× → 1,35× → 1,5×). Fica com corpo e cabeça maiores, mais alto que as coberturas baixas e mais lento (70% da velocidade em 1,5×). Só cresce se couber no lugar onde está, e volta ao normal na rodada seguinte.
- A mira abre com a rajada, ao andar e no ar, e fecha agachado. A cruz da mira mostra isso.
- Spray: o fuzil e a pistola têm um padrão de recuo fixo. No fuzil, as primeiras ~10 balas sobem e depois a rajada vai para a esquerda e para a direita. A câmera acompanha só metade do padrão, então as balas vão mais alto que o centro da tela; puxe o mouse para baixo (e para os lados) para compensar. O padrão zera depois de uma pausa curta (0,35 s no fuzil). O fuzil de precisão não tem spray, só um coice.
- No macOS o sistema transforma Ctrl + clique em clique direito; o jogo desfaz isso, então dá para atirar agachado no Ctrl. A luneta agachado fica só no C + botão direito.
- Agachar (Ctrl ou C) deixa o tiro mais estável: a mira abre 40% menos e o spray fica 40% menor. Numa parede a 6 m, o pente inteiro do fuzil agrupa em ~0,8 × 0,5 m em pé e ~0,5 × 0,4 m agachado.

## Estrutura
```
content/            dados: mapas (content/maps) e armas
src/main.gd         monta o mundo, rodadas, tiros, visão dos bots e aplica o que chega da rede
src/net/            sessão de rede (RPCs), formato do snapshot, teste de rede
src/core/           regras puras: vida, arma, inventário, economia, cegueira, crescimento, rodadas, escalação dos times, controles, smoke
src/ai/             cérebro dos bots, compras dos bots e grafo de navegação
src/world/          montagem do mapa, validação geométrica, granadas, efeitos
src/actors/         combatente base, jogador (FPS), bot e marionete (outro jogador ou bot vindo da rede)
src/ui/             HUD e menu, todos em código
tests/              executor de testes e testes de unidade
tools/checked.sh    reprova execuções com erro de script
```

## Criar um mapa
Copie `content/maps/warehouse.gd`. Cada caixa é `{"at": base no chão, "size": tamanho, "kind": "wall" | "crate" | "pillar"}`. Os bots andam por `nodes` ligados por `links`; `lane_nodes` são os corredores que eles escolhem para atacar e `base_nodes` os spawns de cada time. `make test` acusa nós dentro de obstáculos, ligações que atravessam paredes e spawns bloqueados.

## Próximos passos possíveis
Sons, bomba/objetivo, granada de fumaça, mais mapas e modelos CC0 no lugar das cápsulas.
