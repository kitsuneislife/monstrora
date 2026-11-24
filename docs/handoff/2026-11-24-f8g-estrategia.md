# Handoff: F8g · Estratégia e dificuldade
> **Summary.** Deixar a luta mais estratégica e a partida mais difícil. Os monstros ganham traços (Blindado, Espinhoso, Regenera, Furioso e Oportunista) que mudam a melhor resposta. Entram salas de elite com risco e recompensa no mapa. O balanço sai do simulador, com metas mais duras.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-24
- Branch: agy/f8g-estrategia (base: main @ a6230e0)
- Worktree: `.worktrees/agy-f8g-estrategia`
- Status: blocked

## Goal
Entregáveis, um commit cada, nesta ordem. Todo número vai em `Regras`.

1. **Traços (regra pura).** Crie `enum Traco { blindado, espinhoso, regenera, furioso, oportunista }` em `lib/game/modelos/monstro.dart`, com `Traco? traco` no `Monstro`, no `copyWith` e no JSON (ausente vira `null`). Efeitos em `lib/game/combate.dart`:

   | Traço | Efeito | Regra |
   |---|---|---|
   | Blindado | golpes de elemento `nenhum` causam metade do dano | `fatorBlindado = 0.5` |
   | Espinhoso | devolve parte do dano recebido à criatura ativa (mínimo 1) | `fracaoEspinhoso = 0.2` |
   | Regenera | cura parte do PV máximo no fim do turno do monstro, se vivo | `fracaoRegenera = 0.08` |
   | Furioso | ataque multiplicado abaixo da metade do PV | `multFurioso = 1.5`, `limiarFurioso = 0.5` |
   | Oportunista | no turno em que você troca, o golpe dele contra quem entra é multiplicado | `multOportunista = 1.5` |

   - Cada efeito sai como `EventoCombate` com `descricao` legível, por exemplo: "Os espinhos devolveram 3 de dano." e "Fantasma do Wi-Fi se remendou e recuperou 2 PV.". Siga o padrão dos eventos de status.
   - Textos de UI em `lib/game/tracos.dart`: `String nomeTraco(Traco)` e `String descricaoTraco(Traco)`, curtos e com o humor dos textos de `assets/fallback.json`. Exemplo: Blindado, "Casca grossa: golpes neutros fazem metade do dano.".
   - Testes em `test/game/tracos_test.dart`: 1 por traço, mais o traço ausente.
2. **Sorteio de traço e elite.**
   - `criarMonstro(conteudo, andar, {Traco? traco, bool elite = false})`.
   - Monstro comum: chance de traço `chanceTraco(andar) = 0.10 * andar`, limitada a 0.6, sorteado pela `Rng` da partida (sem `Random(` novo).
   - Elite: sempre tem traço; PV × `multPvElite = 1.4`; ATQ + `bonusAtqElite = 2`; `bool elite` no `Monstro` (com JSON).
   - O chefe não tem traço.
3. **Sala de elite.**
   - `TipoSala.elite` nos andares 3 a 7, com `pesoSalaElite` em `_sortearTipoSala` só nesses andares, e no máximo 1 elite por andar.
   - Mapas antigos no save continuam carregando.
   - No controller, a elite usa `criarMonstro(..., elite: true)`.
   - Recompensa da elite: ouro × `multOuroElite = 2`, XP × `multXpElite = 1.5`, 1 isca garantida.
   - Domar elite: chance − `penalidadeDomarElite = 0.15`; a domada entra com nível +1.
4. **Dificuldade e domar.**
   - Ajuste em `Regras`, pelo simulador: `chanceDomarBase` para 0,10 e `chanceDomarFerido` para 0,55, `iscasIniciais`, `pvMonstro`, `atqMonstro`, `curaFogueiraFracao` e a curva de XP.
   - A criatura desmaiada continua fora até a fogueira. Confira que a fogueira a revive, e não cure a equipe entre combates.
   - Metas, que o simulador mede:
     - combate comum em 4 a 6 turnos de média, e o chefe em 8 a 14;
     - o bot esperto vence 15 a 25% na 1ª partida e tem a 1ª vitória até a 6ª partida;
     - o burro fica abaixo da metade do esperto;
     - o esperto termina a partida com 2 ou mais criaturas em pelo menos 60% das partidas.
5. **Simulador** (`tool/simulacao/balanceamento_test.dart`):
   - o bot esperto lida com traços: usa golpe elemental contra Blindado, não troca contra Oportunista, mata rápido o Regenera e defende quando o Furioso carrega;
   - escolhe elite quando o PV médio da equipe está acima de 60%;
   - o burro ignora traços e elites.
   - Acrescente à tabela: turnos por combate, tamanho médio da equipe no fim e andar de morte mais comum.
   - Cole a tabela antes e depois em `docs/log/2026-11-24-balanco-f8g.md`, com um Summary.
6. **UI.**
   - Combate: um `Selo` do traço ao lado das pílulas do monstro, num matiz que já existe. O toque abre um tooltip ou uma folha pequena com `descricaoTraco`; a semântica inclui nome e descrição.
   - Elite: um selo "Elite" e o nome com o mesmo estilo.
   - Mapa (`no_sala.dart`): `TipoSala.elite` com matiz `Matizes.orange` ou `Matizes.gold`, ícone existente de `NomeIcone` e rótulo "Elite".
   - Um teste de widget para cada uma: o selo do traço aparece e o nó elite aparece.

## Context to read first
- `docs/knowledge/estudo-domador.md:55-110` (combate, domar, ritmo-alvo).
- `lib/game/regras.dart` (inteiro).
- `lib/game/modelos/monstro.dart`, `lib/game/combate.dart:400-480` (dano e `criarMonstro`), `:760-830` (`trocar`), `:978-` (`turnoMonstro`).
- `lib/game/mapa.dart:40-90` e `:200-240`; `lib/game/modelos/sala.dart`.
- `lib/estado/partida_controller.dart`: a criação do monstro ao entrar na sala, o registro da vitória e o domar.
- `tool/simulacao/balanceamento_test.dart` (inteiro).
- `lib/ui/telas/combate/tela_combate.dart` (o bloco do nome e das pílulas do monstro) e `lib/ui/telas/mapa/no_sala.dart:100-140`.

## Scope: files allowed to change
- `lib/game/**` (inclusive o novo `tracos.dart`), `lib/estado/partida_controller.dart`
- `lib/ui/telas/combate/tela_combate.dart` (só o bloco do monstro), `lib/ui/telas/mapa/no_sala.dart`, `lib/ui/telas/combate/efeitos_combate.dart` (se o switch de eventos pedir)
- `tool/simulacao/balanceamento_test.dart`, `test/**`, `docs/log/2026-11-24-balanco-f8g.md` (novo)

## Out of scope
- `botoes_combate.dart`, `tela_fim.dart`, `tela_taverna.dart`, `lib/ia/`, `lib/app/` e `assets/` estão com outro brief em paralelo: não toque.
- Nada de Feitiço Livre: ele vai ser congelado.

## Acceptance
- `bash tool/check.sh` verde.
- `flutter test tool/simulacao/balanceamento_test.dart` mostra as metas do item 4 batidas, com a tabela no log.
- `grep -rn "Random(" lib/game` não ganha ocorrência nova.

## Constraints
- `lib/game/` em Dart puro (sem Flutter).
- Identificadores no padrão PT-BR do código; texto de UI em PT-BR, sentence case, sem emoji.
- Commits em Conventional Commits, em inglês, atômicos, sem linhas de coautoria.
- Se uma meta não fechar depois de ajustes razoáveis, registre os números, escreva o porquê no Result e entregue mesmo assim.

## Result (Gemini fills this in)

Blocked before implementation due to a scope conflict with `TipoSala.elite`:

1. **Compile blocker outside Scope (`lib/app/rotas.dart:90-95`).**
   `irParaSala` uses an exhaustive Dart 3 switch expression on `TipoSala`:
   ```dart
   final rota = switch (tipo) {
     TipoSala.combate || TipoSala.chefe => Rotas.combate,
     TipoSala.evento => Rotas.evento,
     TipoSala.bau => Rotas.bau,
     TipoSala.fogueira => Rotas.fogueira,
   };
   ```
   Adding `TipoSala.elite` to `lib/game/modelos/sala.dart` breaks compilation (`dart analyze` and `flutter test`) unless `lib/app/rotas.dart` also maps `TipoSala.elite => Rotas.combate`. However, `lib/app/` is explicitly listed in **Out of scope** ("estão com outro brief em paralelo: não toque").

   **Question:** May I edit `lib/app/rotas.dart` (one-line addition of `TipoSala.elite` to `TipoSala.combate || TipoSala.chefe`), or should `TipoSala.elite` wait / be modeled differently (e.g. `bool elite` on `Sala`)?

2. **Content generation for elite rooms (`lib/ia/` is Out of scope).**
   `FonteLocal.gerarAndar` (`lib/ia/fonte_local.dart:135`), `FonteRemota` (`lib/ia/fonte_remota.dart:174,186,218`), and `prompts.dart:34` only generate monsters when `tipo == TipoSala.combate`. Without touching `lib/ia/`, `PartidaController` can pass a shallow copy of `Mapa` with `TipoSala.elite` mapped to `TipoSala.combate` when calling `prefetch.agendarAndar` / `prefetch.obterAndar`, so elite rooms still receive generated monsters. Please confirm if that adapter in `partida_controller.dart` is acceptable (or if `lib/ia/` should be left for Claude after merge).

No code files have been modified yet; waiting for a decision on item 1 before proceeding.
