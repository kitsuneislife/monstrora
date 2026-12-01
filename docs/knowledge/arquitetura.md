# Arquitetura técnica

> **Summary.** App Flutter sem Flame, em quatro camadas: `game/` (regras em Dart puro, sem importar Flutter, 100% testável), `ia/` (FonteConteudo, cliente LLM trocável e banco local), `ui/` (kit portado do Stud UI, componentes de jogo e telas) e `dados/` (save em shared_preferences). Estado com Riverpod. Pacotes fixados no `pubspec.lock` no dia 1. Comando de verificação único: `tool/check.sh`.

## Estrutura

```
lib/
  main.dart
  app/        app.dart, rotas.dart, recursos.dart, movimento.dart, tempos.dart, tema.dart (GERADO)
  game/                       // Dart puro: NUNCA importa package:flutter
    modelos/  criatura, monstro, item, sala, partida, meta, status, conteudo, partes_monstro (GERADO), heroi
    regras.dart               // todas as constantes numéricas
    rng.dart                  // Random com semente
    combate, tipos, tracos, evolucao, iniciais, mapa, loot, inventario, evento, taverna, colecao, resumo
    feitico, entrada_feitico, juiz_local   // Feitiço Livre (congelado)
  ia/
    fonte_conteudo.dart       // interface + modelos de contexto
    fonte_remota.dart  fonte_local.dart
    cliente_llm.dart  cliente_openai_compat.dart   // ClienteFirebase entra no T7.01
    schemas.dart  prompts.dart  validador.dart  prefetch.dart  config_ia.dart  log_ia.dart
  estado/     providers Riverpod: partida_controller, meta_controller, config_controller, providers_ia
  ui/
    kit/      componentes visuais: chunk, painel, barras, pílulas, selos, ícones, fundo
    jogo/     arena, efeitos de combate, sprites das criaturas, monstro montado, números de dano
    telas/    inicio, taverna, mapa, combate, evento, bau, fogueira, fim, codex, mochila, debug
  dados/      save.dart
  servicos/   musica.dart, sons.dart, vibracao.dart, voz.dart
assets/       criaturas/, icones/, arte/, musica/, sfx/, monstros/ (Monster Builder), fonts/,
              fallback.json, sugestoes.json
config/       ia.example.json (versionado), ia.local.json (no .gitignore)
tool/         scripts de apoio (ver tool/README.md)
test/         app/, dados/, estado/, game/, ia/, servicos/, ui/ (goldens)
```

## Camadas e dependências

```
ui/telas ──▶ estado (Riverpod) ──▶ game (regras puras)
   │                │
   └──▶ ui/kit      └──▶ ia (FonteConteudo) ──▶ ClienteLlm (http hoje, firebase_ai no T7.01) | assets/fallback.json
                    └──▶ dados (save)
```

- `game/` não conhece IA nem UI. Recebe conteúdo já validado (modelos de `game/modelos/conteudo.dart`) e o `Rng`.
- `ia/` depende de `game/modelos` para os tipos de retorno. Converte JSON → modelo pelo validador.
- `estado/` orquestra: chama `game/` para regras, `ia/` para conteúdo, `dados/` para salvar.
- `ui/` só lê providers e chama métodos dos controllers. Nada de regra de jogo em widget.

## Modelos (imutáveis, `toJson`/`fromJson`)

- `Heroi`: pvMax, pv, atq, def, equipamento (arma, armadura, amuleto), poções, mochila, status, segundaChanceUsada.
- `Monstro`: conteúdo (nome, aparência, elemento, fraqueza, falas) + pv, pvMax, atq, def, status, ehChefe, fase.
- `Item`: id, slot, raridade, bônus, efeitoEspecial, nome, descricao, icone.
- `Sala`: andar, coluna, tipo, ligações, conteúdo (monstro/evento), resolvida.
- `Partida`: semente, contadorRng, mapa, salaAtual, heroi, ouroGanho, feitiçosMarcantes, monstrosDerrotados, conteudoPreGerado, feitiçosRestantes.
- `Meta`: ouro, níveis das melhorias, codex, recorde, estatísticas, configurações.

## Estado (Riverpod)

- `metaProvider` (`MetaController`): carrega/salva meta, compra melhoria, adiciona ao Codex.
- `partidaProvider` (`PartidaController`): nova partida, escolher sala, ações de combate, feitiço, evento, baú, fogueira, fim. Salva ao sair de cada sala.
- `fonteConteudoProvider`: `FonteRemota` quando há config de IA, sobrescrito por `FonteLocal`/`FonteFalsa` em teste e no toggle de debug.
- `configProvider`: reduzir movimento, som, vibração, voz.

## Save (`lib/dados/save.dart`)

`shared_preferences` com duas chaves JSON: `meta_v1` e `partida_v1`. Versão no JSON; versão desconhecida descarta a partida (nunca a meta). Partida salva ao sair de cada sala e apagada no fim. Ouro da partida é somado à meta na hora em que é ganho (morrer no meio do combate não perde o que já entrou).

## Pacotes

| Pacote | Para quê |
|---|---|
| http | Adaptador OpenAI-compatible (D-15) |
| firebase_core, firebase_ai, firebase_app_check | Só a partir do T7.01 (migração para Firebase AI Logic) |
| flutter_riverpod | Estado |
| flutter_animate | Tremida, flash, pop, números |
| flutter_svg | Ícones vetoriais |
| audioplayers | Efeitos sonoros pré-carregados |
| flutter_tts | Voz do chefe |
| shared_preferences | Save |
| dev: flutter_lints, flutter_test | Lint e testes (goldens com `matchesGoldenFile`) |

Sem Flame. Versões fixadas no dia 1; não atualizar pacote durante a semana.

## Testes

| Arquivo | Cobre |
|---|---|
| `test/game/rng_test.dart` | Determinismo por semente |
| `test/game/combate_test.dart` | Dano mínimo 1, defesa, crítico, queimar 3 turnos, atordoar, escudo, chefe muda de fase em 60% e 25% |
| `test/game/mapa_test.dart` | 1.000 sementes: caminho até o chefe de qualquer sala, fogueira no andar 7, 2–3 salas por andar |
| `test/game/loot_test.dart` | Distribuição de raridade (10.000 sorteios, tolerância ±2 pp), faixas de bônus |
| `test/game/feitico_test.dart` | Fórmula, crítico pela fraqueza, teto, ouro de criatividade, fugir no chefe |
| `test/game/taverna_test.dart` | Custos, níveis máximos, aplicação no herói |
| `test/ia/validador_test.dart` | JSON quebrado, enum inexistente, texto gigante, campo faltando, lista com tamanho errado |
| `test/ia/fallback_test.dart` | `fallback.json` inteiro passa no validador sem ajuste |
| `test/ia/feiticos_maliciosos_test.dart` | 50 entradas: higiene + validador + fórmula nunca passam do teto (offline) |
| `test/ui/kit_golden_test.dart` | Goldens de Chunk, Painel, BarraStatus |
| `test/estado/partida_test.dart` | Partida inteira com `FonteLocal` e semente fixa até vitória/morte |

A bateria contra o modelo real é manual: `dart run tool/bateria_feiticos.dart` (T7.02), resultado anotado em `docs/log/`.

## Verificação

`tool/check.sh` roda `dart format --set-exit-if-changed lib test tool`, `flutter analyze`, `flutter test` e um grep que falha se `lib/game/` importar `package:flutter`. Toda task termina com ele verde.
