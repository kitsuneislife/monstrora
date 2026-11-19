# Game design e números

> **Summary.** Três camadas de loop: combate (~30 s), partida (~5 min, 8 andares, chefe no 8) e meta (Taverna, Codex, recorde). Todos os números vivem em `lib/game/regras.dart`. Valores do PRD estão marcados [PRD]; valores que o PRD deixou em aberto estão marcados [provisório] e registrados em [decisoes.md](decisoes.md). Balanceamento final no playtest (T7.05).

## Loop de jogo

| Camada | Duração | Sequência |
|---|---|---|
| Combate | ~30 s | Monstro entra com fala → Atacar · Defender · Item · Feitiço Livre → dano, tremida, narração → loot |
| Partida | ~5 min | Mapa de 8 andares → escolhe caminho → Combate · Evento · Baú · Fogueira → chefe no andar 8 → vitória ou morte |
| Meta | dias | Ouro guardado → Taverna (melhorias permanentes) → Codex de lendários → recorde de profundidade |

## Aleatoriedade

Toda aleatoriedade passa por um gerador com semente (`Rng` em `lib/game/rng.dart`, wrapper de `Random(seed)`). A partida guarda a semente e o número de sorteios para ser reproduzível em teste e retomável depois do save. [PRD]

## Herói

| Atributo | Inicial | Função |
|---|---|---|
| Vida (PV) | 30 | Chegou a 0, a partida acaba [PRD] |
| Ataque (ATQ) | 5 | Base do dano do Atacar [PRD] |
| Defesa (DEF) | 1 | Subtrai do dano recebido [PRD] |
| Feitiços por combate | 1 | 2 com Segunda Faísca [PRD] |
| Slots | 3 | arma (+ATQ), armadura (+DEF), amuleto (+PV máx) [slot→atributo: provisório] |
| Poções | 0 | 1 com Mochila Velha; máx. 3 na mochila [máx: provisório] |

## Combate

Um contra um, por turnos. O herói age primeiro, o monstro responde.

```
// Atacar
dano = max(1, ATQ + d6() - DEF_alvo)                         [PRD]

// Defender: o próximo golpe recebido cai pela metade (arredonda pra baixo) e o herói recupera 1 PV  [PRD]

// Monstro do andar a
PV_monstro  = 8 + 4*a      // andar 1: 12 · andar 7: 36       [PRD]
ATQ_monstro = 2 + a        // andar 1: 3  · andar 7: 9        [PRD]
DEF_monstro = floor(a/3)   // 0, 0, 1, 1, 1, 2, 2             [provisório]
dano_monstro = max(1, ATQ_monstro + d6() - 3 - DEF_heroi)     [provisório: -3 deixa o andar 1 tirar 1–6]

// Chefe (andar 8, a = 8): PV × 2,5 e ATQ + 2                   [PRD]
//   PV = round((8 + 32) * 2.5) = 100 · ATQ = 12
//   3 fases: 100%, 60%, 25% da vida. Ao cruzar 60% e 25% troca de fase e solta a fala da fase.
//   Fase 2: +1 ATQ. Fase 3: +2 ATQ e ataca com d6 duas vezes, fica com o maior  [provisório]
```

- **Item** (botão): usa uma poção. Poção cura 50% da vida máxima, gasta o turno. [provisório]
- **Feitiço Livre**: ver [feitico-livre.md](feitico-livre.md). Gasta o turno.
- **Fugir**: só via Feitiço Livre (`efeito: fugir`), sai sem loot, bloqueado no chefe.

### Status (duram em turnos do monstro)

| Status | Origem | Efeito |
|---|---|---|
| queimando | feitiço `queimar`, item `queimar` | Perde `valor/3` (mín. 1) no início do turno do monstro, 3 turnos [PRD p/ feitiço] |
| atordoado | feitiço `atordoar`, `congelar` | Monstro perde o turno (1; `forte` = 2) [PRD] |
| enfraquecido | feitiço `enfraquecer` | ATQ do monstro × 0,6 por 2 turnos [provisório] |
| escudo | feitiço `escudo` | Absorve `valor` de dano antes da vida, até o fim do combate [provisório] |

### Recompensa de combate

- Ouro: `3 + andar` por monstro, chefe 20. [provisório; mira 30–80 por partida segundo o PRD]
- Item: 30% de chance após vitória. [provisório]

## Mapa

- Grade de 8 andares × 3 colunas. Cada andar tem 2 ou 3 salas. Cada sala liga a 1–2 vizinhas do andar seguinte (coluna igual ou adjacente), no método "grade com caminhos". [PRD]
- Andar 7 sempre tem pelo menos uma fogueira; andar 8 é uma sala só, o chefe. [PRD]
- Andar 1 é só combate (apresenta o jogo rápido). [provisório]
- Invariante testado com 1.000 sementes: de qualquer sala existe caminho até o chefe e o andar 7 tem fogueira. [PRD]

| Sala | Matiz | Peso | O que acontece | IA? |
|---|---|---|---|---|
| Combate | red | 50% | Monstro gerado; vencer rende ouro e às vezes item | Sim |
| Evento | purple | 20% | Situação com 3 escolhas | Sim |
| Baú | orange | 15% | Item garantido, raro ou melhor | Sim (nome e descrição) |
| Fogueira | green | 15% | Recupera 40% da vida máxima | Não |

## Itens e raridade

O código sorteia slot, raridade e bônus. A IA só cria nome, descrição e (épico+) escolhe um efeito especial da lista.

| Raridade | Chance | Bônus | Efeito especial | Revelação |
|---|---|---|---|---|
| Comum | 50% | +1 a +2 | — | Pop simples |
| Incomum | 25% | +2 a +3 | — | Pop e brilho |
| Raro | 15% | +3 a +4 | — | Anel de luz |
| Épico | 8% | +5 a +6 | 1 da lista | Raios girando |
| Lendário | 2% | +7 a +9 | 1 da lista | Raios, brilhos, fita, entra no Codex |

Baú: sorteia só entre raro, épico e lendário, com os pesos relativos 15 : 8 : 2. Amuleto multiplica o bônus por 2 em PV (bônus +3 → +6 PV máx). [provisório]

### Efeitos especiais de item [nomes: PRD · números: provisório]

| Efeito | Comportamento |
|---|---|
| queimar | 25% de chance ao Atacar de aplicar queimando (2 por turno, 3 turnos) |
| congelar | 15% de chance ao Atacar de atordoar 1 turno |
| roubo_vida | Cura 20% do dano causado pelo Atacar (mín. 1) |
| espinhos | Devolve 2 de dano ao monstro a cada golpe recebido |
| sorte | +1 no d6 do Atacar e +10% na chance de item |
| segunda_chance | Uma vez por partida, ao chegar a 0 PV volta com 30% da vida |

## Eventos

A IA escreve título, texto e 3 opções; cada opção traz `efeito` e `intensidade` de listas fechadas. O código aplica os números. [números: provisório]

| efeito | leve | media | forte |
|---|---|---|---|
| ganha_ouro | +5 | +10 | +20 |
| perde_vida | −3 | −6 | −10 (nunca mata: mín. 1 PV) |
| cura | +5 | +10 | +15 |
| ganha_item | comum/incomum | raro | épico |
| maldicao | −1 ATQ | −1 ATQ e −1 DEF | −2 ATQ (até o fim da partida, mínimo 1) |
| nada | — | — | — |

## Taverna (meta-progressão)

| Melhoria | Efeito | Custo por nível |
|---|---|---|
| Coração de Pedra | +5 de vida máxima | 20 · 40 · 80 |
| Braço Forte | +1 de ataque | 30 · 60 · 120 |
| Pele Grossa | +1 de defesa | 30 · 60 · 120 |
| Segunda Faísca | +1 Feitiço Livre por combate | 150 |
| Mochila Velha | Começa a partida com uma poção | 50 |

Uma partida rende 30 a 80 de ouro conforme a profundidade, mais o bônus de criatividade dos feitiços. A primeira melhoria sai depois da primeira morte. O ouro ganho na partida é mantido ao morrer. [PRD]

## Codex

Lista de itens lendários já encontrados (nome, descrição, efeito, data). Persistido na meta, aberto pela Taverna. [PRD]

## Recorde e estatísticas (Could)

Maior andar alcançado, partidas jogadas, vitórias, feitiço com mais estrelas. Mostrados na tela de fim. [PRD RF-17]
