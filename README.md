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
WASD mover · mouse mirar · clique atirar · Shift andar devagar · Ctrl/C agachar · Espaço pular · R recarregar · Tab placar · Esc soltar o mouse (clique para voltar).

## Regras
- Azul (você + 4 bots) contra Vermelho (5 bots).
- 3 s congelado no início da rodada, 1:55 de rodada. Vence quem eliminar o outro time; no tempo, vence quem tiver mais gente viva (igual = empate).
- Primeiro a 5 rodadas vence a partida.
- Fuzil: 30 de dano, 4 tiros no corpo, 1 na cabeça (×4), pernas ×0,75. Pente de 30, reserva de 90.
- Crescimento: a partir do 3º abate na mesma rodada o combatente cresce (1,2× → 1,35× → 1,5×). Fica com corpo e cabeça maiores, mais alto que as coberturas baixas e mais lento (70% da velocidade em 1,5×). Só cresce se couber no lugar onde está, e volta ao normal na rodada seguinte.
- A mira abre com a rajada, ao andar e no ar, e fecha agachado. A cruz da mira mostra isso.

## Estrutura
```
content/            dados: mapas (content/maps) e armas
src/main.gd         monta o mundo, rodadas, tiros, visão dos bots e aplica o que chega da rede
src/net/            sessão de rede (RPCs), formato do snapshot, teste de rede
src/core/           regras puras: vida, arma, crescimento, rodadas, escalação dos times, controles, smoke
src/ai/             cérebro dos bots e grafo de navegação
src/world/          montagem do mapa, validação geométrica, efeitos
src/actors/         combatente base, jogador (FPS), bot e marionete (outro jogador ou bot vindo da rede)
src/ui/             HUD e menu, todos em código
tests/              executor de testes e testes de unidade
tools/checked.sh    reprova execuções com erro de script
```

## Criar um mapa
Copie `content/maps/warehouse.gd`. Cada caixa é `{"at": base no chão, "size": tamanho, "kind": "wall" | "crate" | "pillar"}`. Os bots andam por `nodes` ligados por `links`; `lane_nodes` são os corredores que eles escolhem para atacar e `base_nodes` os spawns de cada time. `make test` acusa nós dentro de obstáculos, ligações que atravessam paredes e spawns bloqueados.

## Próximos passos possíveis
Pistola e troca de arma, sons, compra de armas entre rodadas, bomba/objetivo, mais mapas e modelos CC0 no lugar das cápsulas.
