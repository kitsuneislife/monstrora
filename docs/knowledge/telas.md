# Telas

> **Summary.** Fluxo: Início → Taverna → Mapa → Sala (combate, evento, baú, fogueira) ↺ → Chefe → Fim (vitória ou morte) → Taverna. Codex abre pela Taverna. A partida é salva ao sair de cada sala. Mockups de referência no [PRD, seção 10](../prd/masmorra-viva-prd-v1.1.html). Código em `lib/ui/telas/`, rotas em `lib/app/rotas.dart`.

## Fluxo

```
Início ──▶ Taverna ──▶ Mapa ──▶ Sala ──┐
              ▲  │        ▲            │ (sala resolvida, salva)
              │  ▼        └────────────┘
              │ Codex     Mapa ──▶ Chefe (andar 8)
              │                      │
              └──────── Fim ◀────────┘ (ou morte em qualquer sala)
```

Navegação com `Navigator` simples (sem go_router): a partida é um fluxo linear. Botão voltar do Android na partida pede confirmação para sair ao mapa/Taverna (a partida fica salva).

## Início (`inicio`)

Logo "Masmorra Viva" em Fredoka contornado, fundo noturno, botão dourado **Jogar** (vai à Taverna) e **Continuar** (só se há partida salva). Ícone de configurações: reduzir movimento, som, vibração, voz do chefe.

## Taverna (`taverna`)

Pílula de ouro no topo. Lista das 5 melhorias: nome, efeito, custo do próximo nível. Compra em verde; sem ouro, botão cinza e a linha diz "Faltam N de ouro"; nível máximo mostra "Tem". Botão **Codex**. Botão dourado **Descer à masmorra** inicia a partida com os bônus aplicados. Na primeira morte, a Taverna aparece com um toast "Seu ouro ficou com você".

## Mapa (`mapa`)

"Andar N de 8" no topo, HUD com vida e ouro. Grade de 8 andares rolável verticalmente (andar 1 embaixo). Cada sala: círculo com matiz e ícone do tipo; caminho feito apagado; sala atual com anel branco; salas alcançáveis pulsam; as outras ficam opacas. Tocar numa alcançável entra na sala.

## Combate (`combate`)

- Topo: "Andar N de 8", nome do monstro (Fredoka), selos "fraca a fogo" (orange) e personalidade.
- Centro: monstro montado (respira, pisca, se espreme ao levar golpe), barra de vida dele com rastro.
- Card de papel com a narração (Figtree, máquina de escrever).
- Base: barra de vida do herói, e botões **Atacar** (sky), **Defender** (cloud), **Item** (green, mostra poções), **Feitiço Livre** (purple, pulsando, mostra "1 de 1").
- Entrada: fala de entrada do monstro. Vitória: fala de derrota, ouro voando, chance de loot (revelação), botão **Continuar** volta ao mapa. Derrota: tela Fim.

## Folha do Feitiço Livre (sobre o combate)

Antes: folha roxa "Feitiço 1 de N", título "O que você faz?", campo de texto com contador `52/120`, dica "Vale qualquer ideia", 3 chips de sugestão, botão **Lançar**. Ao lançar: d20 girando com brilhos roxos, texto "O destino decide…".
Depois: selos do efeito (ex.: "atordoar" "forte"), status no monstro ("Atordoada 2 turnos"), narração em máquina de escrever, 5 estrelas acendendo, "+N de criatividade" com ouro voando, botão **Continuar**.

## Evento (`evento`)

Card roxo (IA) com título, texto e 3 botões de opção. Ao escolher: o resultado aparece em máquina de escrever, o efeito vira selo ("+10 de ouro", "−6 de vida"), botão **Continuar**.

## Baú (`bau`)

Baú laranja fechado; tocar abre. Revelação por raridade ([sistema-visual.md](sistema-visual.md#raridade)), ItemCard com nome, slot, bônus, efeito, descrição. Botões **Equipar** (green) e **Guardar** (cloud). Equipar troca o item do slot; o antigo vai para a mochila (máx. 6 itens; cheia → o antigo é descartado com aviso). [provisório: limite da mochila]

## Fogueira (`fogueira`)

Fogueira animada, "Você descansa", vida sobe 40% com barra animada, botão **Continuar**.

## Chefe (`chefe`)

Reaproveita a tela de combate com: barra de vida com marcas em 60% e 25%, fita vermelha "Chefe", fala por fase (com TTS se ligado), Feitiço `fugir` bloqueado. Ao trocar de fase: pausa, tremida, fala nova.

## Fim (`fim`)

Vitória (dourado, "Você venceu a Masmorra") ou morte (vermelho, "Você caiu no andar N"). Resumo: andar alcançado, monstros derrotados, ouro ganho, melhor feitiço (texto + estrelas), recorde (novo recorde ganha fita). Botão **Voltar à Taverna**.

## Codex (`codex`)

Grade de cartões de lendários encontrados; vazios mostram "?" com "Ainda não encontrado". Tocar abre o ItemCard completo.

## Mochila / equipamento

Folha acessível pelo HUD no mapa: 3 slots (arma, armadura, amuleto) e itens guardados. Tocar num item: **Equipar**. Fora do combate só.

## Debug (`debug`, só em modo debug)

Vitrine do kit (`/kit`), semente da partida, forçar FonteLocal, log de latência da IA.
