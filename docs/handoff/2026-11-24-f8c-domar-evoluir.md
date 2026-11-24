# Handoff: F8c · Regras de domar, nível e evolução
> **Summary.** Executar as regras da T8.08 e a T8.09 de `docs/tasks/F8-domador.md`. Domar entra no motor e no controller, e o botão vem depois. A criatura evolui no nível 4, e a folha de vitória mostra o XP subindo e "Evoluiu!".

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-hydrogen-medium`) | Date: 2026-11-24
- Branch: agy/f8c-domar-evoluir (base: main @ 6deefcf)
- Worktree: `.worktrees/agy-f8c-domar-evoluir`
- Status: merged

## Goal
### Domar, só regra e controller

**Chance** (`lib/game/combate.dart`):
- `double chanceDomar(Monstro m)` = `Regras.chanceDomarBase` (0,15) + `Regras.chanceDomarFerido` (0,70) × (1 − pv/pvMax), mais `Regras.bonusDomarAtordoado` (0,15) se o monstro está `atordoado`.
- O resultado vai limitado a [0, `Regras.chanceDomarMax` = 0,95].
- Para o chefe (`monstro.ehChefe` ou o campo equivalente que já existir), a chance é 0.

**Ação** `ResultadoAcao domar(EstadoCombate e, Rng rng)`:
- Sem isca, chefe ou combate encerrado: não faz nada.
- Senão gasta 1 isca e sorteia com o `rng`.
- **Sucesso:**
  - sai o evento novo `domado`;
  - o resultado do combate vira `vitoria`;
  - surge uma `Criatura` nova com o `conteudo` do monstro, nível `Regras.nivelDomado(andar)` (`1 + (andar - 1) ~/ 2`) e metade do PV máximo;
  - se a equipe tem menos de 3, ela entra no fim da equipe; se está cheia, fica em `EstadoCombate.domadaPendente`.
- **Falha:** sai o evento `domarFalhou`, e o monstro age (`turnoMonstro`), como em `trocar`.

**Controller** (`lib/estado/partida_controller.dart`), com esta assinatura exata, porque a UI de outro brief vai chamar:
- `List<EventoCombate> domar()`;
- `double? get chanceDomarAtual`: `null` quando não dá para domar (chefe, sem isca, fora de combate);
- `Criatura? get domadaPendente`;
- `void soltarParaDomar(int indice)`: troca a criatura do índice pela pendente;
- `void desistirDomada()`: descarta a pendente.
- A vitória por domar dá ouro e XP como uma vitória normal, sem loot.

**Iscas:**
- O baú dá +1 isca com chance `Regras.chanceIscaBau` (0,20), sorteada pela semente em `abrirBau`.
- A Taverna ganha a melhoria `bolsaDeIscas` (+1 isca inicial por nível, até 2 níveis), com custo no padrão de `taverna.dart`.
- Não mexa em eventos nem em `assets/`.

**Simulador:** o bot esperto doma quando a chance é ≥ 0,5, tem isca e a equipe tem vaga. Rode e cole as duas tabelas.

### Nível e evolução (T8.09)
**Regra** (em `criatura.dart`, ou num `lib/game/evolucao.dart` novo):
- Ao chegar ao nível `Regras.nivelEvolucao` (4), `ganharXp` evolui a criatura.
- O `conteudo` ganha partes extras:
  - se `chifres`, `bracos` ou `pernas` estão no valor "nenhum" ou no mais simples, troca por outro valor do enum;
  - a escolha sai de um hash estável do nome, sem `Random`, para ser determinística.
- O nome ganha um sufixo de uma lista `const` PT-BR em `lib/game/`, por exemplo "Brasinha" vira "Brasinha Ardente". Escolha o sufixo pelo elemento, com 2 ou 3 opções por elemento e o mesmo hash.
- A criatura ganha `bool evoluida`, com JSON compatível: o padrão é `false` quando o campo falta.
- O golpe forte já entra no nível 3 por `golpesDe`. Não mude isso.

**`ganharXp`:** precisa informar se subiu de nível ou evoluiu, para a UI. Pode devolver um record, ou o controller compara antes e depois; escolha o mais simples.

**UI** (só estes dois arquivos):
- `lib/ui/jogo/monstro_montado.dart`: o parâmetro `evoluida` (padrão `false`) desenha a criatura 10% maior.
- `lib/ui/telas/combate/folha_vitoria.dart`:
  - uma barra de XP da ativa animando do valor antigo ao novo, respeitando `reduzirMovimento`;
  - o selo "Subiu para o nível N" quando subiu;
  - o selo "Evoluiu!" quando evoluiu.
- Os dados chegam por parâmetros novos e opcionais da folha, que o controller expõe como `ultimoGanhoXp` (estrutura simples). Não edite `tela_combate.dart`: a ligação dos parâmetros fica com o Claude depois do merge, então documente no Result o que passar.

## Context to read first
- `AGENTS.md`, `docs/tasks/F8-domador.md` (T8.08 e T8.09)
- `lib/game/combate.dart`: `trocar`, `turnoMonstro`, `EstadoCombate`, `TipoEventoCombate`
- `lib/game/modelos/criatura.dart`, `heroi.dart`, `monstro.dart`, `conteudo.dart` (`AparenciaMonstro`), `partes_monstro.dart`
- `lib/game/regras.dart`, `lib/game/taverna.dart`, `lib/game/modelos/meta.dart` (`Melhoria`)
- `lib/estado/partida_controller.dart`: `_executarAcaoCombate`, `trocar`, a vitória e o XP, e `abrirBau`
- `lib/ui/telas/combate/folha_vitoria.dart` e `lib/ui/jogo/monstro_montado.dart`
- `tool/simulacao/balanceamento_test.dart`, `test/game/combate_test.dart`, `test/game/taverna_test.dart`

## Entregas (ordem de commits)
1. `feat(game): add taming chance and action (T8.08)`, com testes:
   - a chance com PV cheio (0,15), com 1 PV (perto de 0,85) e atordoado (+0,15);
   - chefe dá 0;
   - sem isca não faz nada;
   - sucesso com vaga entra na equipe; equipe cheia fica pendente;
   - falha gasta a isca e o monstro age.
2. `feat(estado): wire taming, bait drops and the bait upgrade (T8.08)`, com o controller, o baú, a Taverna, os testes e o simulador.
3. `feat(game): evolve creatures at level 4 (T8.09)`, com testes:
   - a evolução no nível 4 é determinística;
   - o sufixo é aplicado;
   - o JSON vai e volta, inclusive o antigo sem `evoluida`.
4. `feat(ui): show xp gain and evolution on the victory sheet (T8.09)`, com o teste de widget da folha: "Evoluiu!" aparece; e o teste do `MonstroMontado` evoluído: o tamanho é 1,1×.

## Scope: files allowed to change
- `lib/game/**`, exceto `juiz_local.dart`
- `lib/estado/**`
- `lib/ui/telas/combate/folha_vitoria.dart`, `lib/ui/jogo/monstro_montado.dart`
- `lib/ui/telas/taverna/`, só se a melhoria nova precisar de texto ou ícone na lista
- `test/**`, `tool/simulacao/balanceamento_test.dart`
- o `Estado` de T8.08 ("regra feita, falta botão") e de T8.09 em `docs/tasks/F8-domador.md`, e o Result deste brief

## Out of scope
- `lib/ui/telas/combate/tela_combate.dart`, `botoes_combate.dart` e `lib/ui/telas/inicio/`: o Neon refaz a tela de combate em paralelo.
- `lib/ia/**`, `assets/**`, `tema.dart`, `pubspec.yaml`, `docs/knowledge/`, `docs/status.md`.

## Acceptance
- `bash tool/check.sh` passa.
- `SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart` passa. Cole as tabelas no Result.
- `grep -rn "Random(" lib/game` não acha nada novo.

## Constraints
- Dart puro em `lib/game/`. Todo número novo fica em `Regras`.
- Nada aleatório fora do `Rng` com a semente; a evolução usa hash estável.
- Textos em PT-BR, sentence case, sem emoji. Identificadores em português.
- Sem dependência nova. Commits em inglês, sem linhas de atribuição.

## Result

- **T8.08 (Domar — regra, controller, iscas e Taverna):**
  - `lib/game/combate.dart`: `chanceDomar(Monstro)`, `domar(EstadoCombate, Rng)`, eventos `TipoEventoCombate.domado` e `TipoEventoCombate.domarFalhou`, e `EstadoCombate.domadaPendente`.
  - `lib/game/regras.dart`: constantes `chanceDomarBase` (0.15), `chanceDomarFerido` (0.70), `bonusDomarAtordoado` (0.15), `chanceDomarMax` (0.95), `nivelDomado(andar)`, `chanceIscaBau` (0.20), `custosBolsaDeIscas` (`[40, 80]`), `bonusIscaBolsaDeIscas` (1) e `nivelEvolucao` (4).
  - `lib/game/modelos/meta.dart` e `lib/game/taverna.dart`: melhoria `Melhoria.bolsaDeIscas` (+1 isca inicial por nível, até 2 níveis).
  - `lib/estado/partida_controller.dart`: `domar()`, `chanceDomarAtual`, `domadaPendente`, `soltarParaDomar(int indice)`, `desistirDomada()`, vitória por domar sem loot, e `abrirBau` sorteando +1 isca com `Regras.chanceIscaBau` quando `itemSorteado == null`.
  - `tool/simulacao/balanceamento_test.dart`: bot esperto doma quando `chanceDomarAtual >= 0.5`, há isca e a equipe tem vaga.

- **T8.09 (Nível 4 e evolução):**
  - `lib/game/evolucao.dart`: `evoluirCriatura(Criatura)` com hash FNV-1a determinístico sobre o nome (sem `Random`), sufixos PT-BR em `sufixosEvolucao` e substituição de `chifres == nenhum`, `bracos == a` e `pernas == a`.
  - `lib/game/modelos/criatura.dart`: campo `bool evoluida` (padrão `false` no `fromJson`) e evolução automática em `ganharXp` ao atingir `Regras.nivelEvolucao`.
  - `lib/ui/jogo/monstro_montado.dart`: parâmetro opcional `bool evoluida = false` desenhando a criatura 1,1× maior.
  - `lib/estado/partida_controller.dart` e `lib/ui/telas/combate/folha_vitoria.dart`: `PartidaController.ultimoGanhoXp` (`GanhoXp`) e parâmetro opcional `ganhoXp` em `mostrarFolhaVitoria` / `FolhaVitoria` exibindo barra de XP animada (`Tempos.barraValor`, respeitando `reduzirMovimento`), selo `"Subiu para o nível N"` e selo `"Evoluiu!"`.
  - **Para ligar `tela_combate.dart` após o merge:** passar `ganhoXp: controller.ultimoGanhoXp` ao chamar `mostrarFolhaVitoria(...)` / `FolhaVitoria(...)`, e `evoluida: criatura.evoluida` ao instanciar `MonstroMontado(...)` para criaturas da equipe.

- **Simulador (`SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart`):**

### Bot burro
Jogadores: 200 · partidas por jogador: 10
| Partida | Vitórias | Andar médio | Turnos/combate | Turnos/partida |
|---|---|---|---|---|
| 1 | 2.0% | 6.8 | 3.6 | 14 |
| 2 | 3.0% | 7.0 | 3.7 | 15 |
| 3 | 3.5% | 7.1 | 3.7 | 16 |
| 4 | 14.0% | 7.5 | 3.7 | 16 |
| 5 | 8.0% | 7.7 | 3.7 | 17 |
| 6 | 11.5% | 7.8 | 3.8 | 18 |
| 7 | 7.5% | 7.9 | 3.8 | 18 |
| 8 | 8.0% | 7.8 | 3.8 | 18 |
| 9 | 12.0% | 7.8 | 3.8 | 18 |
| 10 | 11.0% | 7.8 | 3.8 | 19 |

Venceram em até 10 partidas: 106/200
Partidas até a 1ª vitória: mediana 6, p25 4, p75 8
Andares: 8
Andar de morte na 1ª partida: 3:4 4:15 5:31 6:30 7:13 8:107
Andar de morte na 5ª partida: 4:1 5:8 6:14 7:8 8:169

### Bot esperto
Jogadores: 200 · partidas por jogador: 10
| Partida | Vitórias | Andar médio | Turnos/combate | Turnos/partida |
|---|---|---|---|---|
| 1 | 59.5% | 7.9 | 4.3 | 20 |
| 2 | 72.0% | 7.9 | 4.3 | 21 |
| 3 | 79.0% | 8.0 | 4.0 | 20 |
| 4 | 84.0% | 8.0 | 4.1 | 20 |
| 5 | 88.0% | 8.0 | 4.2 | 20 |
| 6 | 95.5% | 8.0 | 4.3 | 21 |
| 7 | 95.5% | 8.0 | 4.3 | 20 |
| 8 | 95.5% | 8.0 | 4.3 | 21 |
| 9 | 96.5% | 8.0 | 4.1 | 20 |
| 10 | 98.0% | 8.0 | 4.2 | 21 |

Venceram em até 10 partidas: 200/200
Partidas até a 1ª vitória: mediana 1, p25 1, p75 2
Andares: 8
Andar de morte na 1ª partida: 3:1 4:2 5:2 6:1 8:194
Andar de morte na 5ª partida: 4:1 8:199

## Review

Claude, 24/11: gate verde (check.sh), diff dentro do escopo, conferido no web a 360x640. Ajustes do Claude no main: sufixos de evolução de dois gêneros (a5fcd49), botão Domar, troca com equipe cheia e XP na vitória (151ab7f), rótulos secundários com FittedBox. Mesclada.
