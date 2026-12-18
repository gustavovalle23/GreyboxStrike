# Greybox Strike

FPS tático em equipes, 5×5, rodadas por eliminação, no espírito dos protótipos "greybox": tudo é bloco, cor e grade. Feito em Godot 4.8 só com código.

## Rodar
```sh
make run      # jogar
make check    # testes + simulação de bots (~2 s)
make smoke    # joga sozinho e salva screenshots em smoke/ (~3 s)
```
O Godot fica em `.tools/` (não precisa instalar). Se `.tools/` não existir, baixe o Godot 4.8 para macOS e descompacte o `Godot.app` lá, ou tenha `godot` no PATH.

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
src/main.gd         monta o mundo, rodadas, tiros, visão dos bots
src/core/           regras puras: vida, arma, crescimento, rodadas, controles, smoke
src/ai/             cérebro dos bots e grafo de navegação
src/world/          montagem do mapa, validação geométrica, efeitos
src/actors/         combatente base, jogador (FPS) e bot
src/ui/hud.gd       HUD todo em código
tests/              executor de testes e testes de unidade
tools/checked.sh    reprova execuções com erro de script
```

## Criar um mapa
Copie `content/maps/warehouse.gd`. Cada caixa é `{"at": base no chão, "size": tamanho, "kind": "wall" | "crate" | "pillar"}`. Os bots andam por `nodes` ligados por `links`; `lane_nodes` são os corredores que eles escolhem para atacar e `base_nodes` os spawns de cada time. `make test` acusa nós dentro de obstáculos, ligações que atravessam paredes e spawns bloqueados.

## Próximos passos possíveis
Pistola e troca de arma, sons, compra de armas entre rodadas, bomba/objetivo, mais mapas, modelos CC0 no lugar das cápsulas e multiplayer em rede local.
