# Tasks do MVP

> **Summary.** 69 tasks pequenas em 8 fases (F0–F7) levam o Masmorra Viva de 0% a 100% do MVP do PRD. Cada task tem progresso acumulado, dependências, arquivos, passos, critérios de aceite e comando de verificação, num formato fixo para um orquestrador despachar a agentes. Tasks marcadas `humano` precisam de console, celular ou pessoas e não devem ser despachadas a agente sozinhas.

## Como o orquestrador usa isto

1. Ler [AGENTS.md](../../AGENTS.md) e este arquivo.
2. Pegar a próxima task com `Estado: pendente` cujas dependências estão `feita` (pode haver várias em paralelo; ver grafo abaixo).
3. Despachar ao agente o bloco inteiro da task + os docs de **Ler antes**. Nada além disso é necessário.
4. O agente executa, roda **Verificar**, confere cada item de **Aceite**, faz um commit atômico `type(escopo): resumo (Txx.yy)` e muda `Estado: pendente` → `Estado: feita` no arquivo da fase (no mesmo commit).
5. O orquestrador atualiza [docs/status.md](../status.md) com o progresso (= % da maior task feita em sequência) e segue.

Se a task não fechar: deixar `Estado: bloqueada — <motivo em uma linha>` e não marcar dependentes.

## Formato de cada task

```
### Txx.yy · Título curto
- Estado: pendente | em andamento | feita | bloqueada — motivo
- Progresso ao concluir: NN%
- Tamanho: P (≤ 1 h) | M (1–2 h) | G (2–4 h)
- Executor: agente | humano | agente+humano
- Depende de: Txx.yy, ... | —
- Requisitos: RF-xx, RNF-xx
- Ler antes: links para docs/knowledge
- Arquivos: o que cria ou altera
- Fazer: passos
- Aceite: condições verificáveis
- Verificar: comando(s)
```

Progresso usa pesos P=1, M=2, G=3 sobre 133 pontos; o número é o acumulado ao terminar a task, na ordem dos IDs.

## Fases

| Fase | Arquivo | Dia (PRD) | Faixa | Pronto quando |
|---|---|---|---|---|
| F0 Fundação | [F0-fundacao.md](F0-fundacao.md) | D1 qui 19/11 | 0–7% | Projeto roda, adaptador OpenAI-compatible devolve JSON, assets e fontes no lugar |
| F1 Kit visual | [F1-kit-visual.md](F1-kit-visual.md) | D1–D2 | 7–20% | Vitrine `/kit` mostra todos os componentes com goldens verdes |
| F2 Regras | [F2-regras.md](F2-regras.md) | D2 sex 20/11 | 20–37% | Testes de regras passam; dá para vencer e perder um combate com monstro fixo |
| F3 IA no conteúdo | [F3-ia-conteudo.md](F3-ia-conteudo.md) | D3 sáb 21/11 | 37–55% | Partida roda com conteúdo gerado e também em modo avião |
| F4 Feitiço Livre | [F4-feitico-livre.md](F4-feitico-livre.md) | D4 dom 22/11 | 55–65% | 10 feitiços de teste, 3 maliciosos, dão resultado dentro da regra |
| F5 Partida completa | [F5-partida-completa.md](F5-partida-completa.md) | D5 seg 23/11 | 65–82% | Morrer, comprar melhoria e recomeçar funciona sem reiniciar o app |
| F6 Suco e polimento | [F6-suco.md](F6-suco.md) | D6 ter 24/11 | 82–91% | Animações, revelação, Codex, sons, voz e acessibilidade |
| F7 Entrega | [F7-entrega.md](F7-entrega.md) | D6–D7 qua 25/11 | 91–100% | APK release com Firebase AI Logic e App Check no celular real; demo cabe em 5 min duas vezes |
| F8 Domador | [F8-domador.md](F8-domador.md) | ter 24/11 – sex 27/11 | fora da escala | Equipe, tipos, intenção, domar, evoluir e Comando livre offline jogáveis; metas do simulador batidas |

Corte em atraso (PRD): primeiro Could (T5.09 parte de recorde), depois Should (T3.09 → plano B, T6.01–T6.05). O banco local (T3.04, T3.05) nunca é cortado.

## Índice

| ID | Task | % | Tam. | Executor | Depende de |
|---|---|---|---|---|---|
| T0.01 | Criar projeto Flutter e estrutura de pastas | 1 | P | agente | — |
| T0.02 | Fixar dependências no pubspec | 2 | P | agente | T0.01 |
| T0.03 | Endpoint OpenAI-compatible e config local | 2 | P | humano | T0.01 |
| T0.04 | ClienteLlm OpenAI-compatible e spike de JSON por schema | 4 | M | agente+humano | T0.02, T0.03 |
| T0.05 | Fontes Fredoka e Figtree | 5 | P | agente | T0.01 |
| T0.06 | Monster Builder Pack e enums de partes | 6 | M | agente | T0.01 |
| T0.07 | Script de verificação tool/check.sh | 7 | P | agente | T0.02 |
| T1.01 | Gerador de tema a partir dos tokens | 8 | M | agente | T0.01 |
| T1.02 | Widget Chunk | 10 | M | agente | T1.01 |
| T1.03 | Widget TextoContornado | 11 | P | agente | T1.01, T0.05 |
| T1.04 | Painel e FundoMasmorra | 12 | M | agente | T1.01 |
| T1.05 | BarraStatus com rastro | 14 | M | agente | T1.03 |
| T1.06 | PilulaMoeda | 14 | P | agente | T1.03 |
| T1.07 | Fita, Selo e Toast | 16 | M | agente | T1.03 |
| T1.08 | ItemCard por raridade | 17 | M | agente | T1.04, T1.07 |
| T1.09 | Vitrine /kit e goldens | 18 | P | agente | T1.02–T1.08 |
| T1.10 | Ícones SVG base | 20 | M | agente | T0.02 |
| T2.01 | Rng com semente | 20 | P | agente | T0.07 |
| T2.02 | regras.dart com constantes | 21 | P | agente | T0.07 |
| T2.03 | Modelos do jogo | 23 | M | agente | T2.02, T0.06 |
| T2.04 | Combate: ações, status, turno do monstro | 25 | G | agente | T2.01, T2.03 |
| T2.05 | Chefe com 3 fases | 26 | M | agente | T2.04 |
| T2.06 | Gerador de mapa | 29 | G | agente | T2.01, T2.03 |
| T2.07 | Loot: raridade, slot, bônus | 30 | M | agente | T2.01, T2.03 |
| T2.08 | Efeitos especiais de item no combate | 32 | M | agente | T2.04, T2.07 |
| T2.09 | Efeitos de evento | 32 | P | agente | T2.03 |
| T2.10 | Taverna e meta | 34 | M | agente | T2.03 |
| T2.11 | Controllers Riverpod | 35 | M | agente | T2.04, T2.06, T2.10 |
| T2.12 | Combate jogável v0 com monstro fixo | 37 | M | agente | T2.11, T1.02, T1.05 |
| T3.01 | Interface FonteConteudo e modelos de conteúdo | 38 | M | agente | T2.03 |
| T3.02 | Schemas das 4 chamadas | 40 | M | agente | T3.01, T0.04 |
| T3.03 | Validador | 42 | G | agente | T3.01 |
| T3.04 | Banco local fallback.json | 44 | G | agente | T3.03 |
| T3.05 | FonteLocal | 46 | M | agente | T3.04 |
| T3.06 | Prompts | 47 | M | agente | T3.01 |
| T3.07 | FonteRemota com timeout e fallback | 50 | G | agente | T3.02, T3.05, T3.06 |
| T3.08 | Pré-geração | 51 | M | agente | T3.07, T2.11 |
| T3.09 | MonstroMontado | 53 | G | agente | T0.06, T3.01 |
| T3.10 | Integração: partida com conteúdo gerado e offline | 55 | M | agente+humano | T3.08, T3.09 |
| T4.01 | feitico.dart: veredito → números | 56 | M | agente | T2.04, T3.01 |
| T4.02 | Higiene da entrada | 57 | P | agente | T4.01 |
| T4.03 | Folha do feitiço e chips | 59 | M | agente | T1.02, T4.02 |
| T4.04 | Dado d20 e espera mínima | 60 | M | agente | T4.03 |
| T4.05 | Resultado do feitiço | 62 | G | agente | T4.04 |
| T4.06 | Limite de feitiços e fugir | 63 | P | agente | T4.05, T2.10 |
| T4.07 | Bateria de 50 feitiços offline | 65 | M | agente | T4.02, T3.03 |
| T5.01 | Rotas e tela Início | 65 | P | agente | T2.11 |
| T5.02 | Tela Mapa | 68 | G | agente | T5.01, T2.06 |
| T5.03 | Tela Combate final | 70 | G | agente | T5.02, T4.06, T3.09 |
| T5.04 | Tela Evento | 71 | M | agente | T5.02, T2.09 |
| T5.05 | Mochila e equipamento | 73 | M | agente | T5.02, T1.08 |
| T5.06 | Tela Baú | 74 | M | agente | T5.05, T3.07 |
| T5.07 | Tela Fogueira | 75 | P | agente | T5.02 |
| T5.08 | Chefe | 77 | G | agente | T5.03, T2.05, T3.08 |
| T5.09 | Tela Fim e recorde | 79 | M | agente | T5.03 |
| T5.10 | Tela Taverna | 80 | M | agente | T5.01, T2.10 |
| T5.11 | Save da meta e da partida | 82 | M | agente | T5.08, T5.10 |
| T6.01 | Animações de golpe, crítico, dano e ouro | 84 | G | agente | T5.03 |
| T6.02 | Revelação por raridade | 86 | M | agente | T5.06 |
| T6.03 | Codex de lendários | 87 | M | agente | T5.10, T6.02 |
| T6.04 | Sons e vibração | 89 | M | agente | T6.01 |
| T6.05 | Voz do chefe | 89 | P | agente | T5.08 |
| T6.06 | Reduzir movimento e acessibilidade | 91 | M | agente | T6.01–T6.05 |
| T7.01 | Migrar para Firebase AI Logic e App Check | 92 | M | agente+humano | T5.11 |
| T7.02 | Bateria de 50 feitiços no modelo real | 94 | M | agente+humano | T4.07, T3.07 |
| T7.03 | Build release, tamanho e 60 fps | 95 | M | agente+humano | T7.01, T6.06 |
| T7.04 | Aceite técnico: offline e latência | 97 | M | agente+humano | T7.03 |
| T7.05 | Playtest com 5 colegas e balanceamento | 98 | M | humano | T7.04 |
| T7.06 | Demo: slide, vídeo e ensaio | 100 | M | humano | T7.05 |

## Paralelismo

Depois de T0.01, três trilhas andam juntas até T2.11: **kit visual** (T1.xx), **regras** (T2.01–T2.10) e **assets** (T0.05, T0.06, T1.10). F3 e F4 podem rodar em paralelo depois de T3.03 (T4.01–T4.02 e T4.07 só precisam de modelos e validador). Em F5, Evento, Mochila, Fogueira e Taverna são independentes entre si depois de T5.02.

Duas tasks não podem editar o mesmo arquivo ao mesmo tempo: o orquestrador confere o campo **Arquivos** antes de despachar em paralelo. `lib/game/regras.dart` e `lib/game/modelos/` são os pontos mais disputados; tasks que os alteram vão em sequência.
