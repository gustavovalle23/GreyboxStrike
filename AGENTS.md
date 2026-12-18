# Greybox Strike — Regras de desenvolvimento

## Projeto
FPS tático em equipes (5×5, rodadas por eliminação) feito em Godot 4.8, inteiramente em código. O editor é opcional; nenhuma cena além de `main.tscn` é necessária.
Guia do projeto: `README.md`.

## Comandos
- `make run`: abre o jogo (Godot em `.tools/Godot.app`).
- `make host` / `make join IP=…`: abre o jogo direto no lobby, para testar multiplayer à mão (dá para abrir os dois na mesma máquina).
- `make test`: testes de unidade headless e checagem de compilação de todos os scripts (~1 s).
- `make sim`: duas rodadas só de bots, headless e acelerado; falha se nenhuma rodada terminar (~1 s). `TRACE=1` imprime posição e estado dos bots a cada 5 s.
- `make smoke`: roda o jogo real com entradas roteirizadas, 20x acelerado, e salva screenshots em `smoke/` (~3 s). `SPEED=1` para assistir em tempo real.
- `make net`: abre um host e um cliente headless na mesma máquina, o cliente anda e atira, e os dois conferem o que receberam (~2 s).
- `make check`: `test` + `sim` + `net`. Rode a cada edição, e `make smoke` quando mudar algo visual. Meta: no máximo 10 s de verificação por edição.
- `make editor`: abre o editor do Godot, se quiser olhar a cena.
- Toda execução falha se aparecer `SCRIPT ERROR` na saída (`tools/checked.sh`), porque o Godot não encerra com erro sozinho.

## Técnico
- GDScript tipado. Sem `class_name`: módulos são carregados com `preload`, para não depender do cache do editor.
- Regras puras em `RefCounted` (`src/core`, `src/ai`, `src/world/map_check.gd`) e testadas em `tests/unit`. Nós (`src/actors`, `src/world/map_builder.gd`, `src/ui`) só aplicam as regras.
- Multiplayer com a rede nativa do Godot (ENet, `@rpc`), sem addons. O host é a autoridade de rodadas, tiros, dano, crescimento e bots; cada cliente manda só a própria posição e os pedidos de tiro. Todo RPC fica em `src/net/session.gd`, e o `main.gd` só roda a lógica de partida quando não é cliente.
- Renderizador Mobile, vsync desligado e limite de 240 FPS. Meta: no mínimo 120 FPS. A física roda a 60 Hz com interpolação ligada: a câmera do jogador é posicionada em `_process`, quem é teletransportado chama `reset_physics_interpolation()`, e os efeitos ficam sem interpolação.
- Física a 60 Hz. O smoke acelera multiplicando ticks de física e `time_scale` pelo mesmo fator, então cada passo continua sendo 1/60 s.
- Mapas e armas são dados em `content/` (`content/weapons.gd` tem preço, dano e prêmio por abate de cada item). Economia, inventário e cegueira são regras puras em `src/core`; o host é a autoridade de compras, granadas e dinheiro. Todo mapa novo precisa passar em `MapCheck.validate` (teste em `tests/unit/test_map.gd`).
- Nenhuma dependência nova sem aprovação (inclui addons do Godot).
- Sem comentários no código, a menos que pedido.

## Procedimento
1. Ler os módulos relevantes.
2. Apontar mudanças de arquitetura necessárias.
3. Implementar o menor incremento coerente.
4. Adicionar ou atualizar testes.
5. Rodar `make check` (e `make smoke` se for visual).
6. Relatar arquivos alterados, resultados, riscos e passos de playtest.

## Assets
- Hoje não há assets: tudo é geometria e textura gerada em código.
- Só use assets com licença conhecida (CC0, CC-BY). Toda adição entra em `CREDITS.md` com autor, origem e licença. Sugestão: Kenney e Quaternius (CC0).
- Não usar nomes, mapas, modelos ou sons de jogos existentes.
