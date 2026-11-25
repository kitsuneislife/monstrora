# Estudo: estrutura de UI de jogos mobile (redesign F8)

> **Summary.** Pesquisa de 25/11/2026 para o redesign pedido no playtest: como jogos mobile organizam hub, menus, seleção, mapa e combate, e o que isso decide para a Masmorra Viva. Conclusão: hub de 3 abas com navegação embaixo e um botão de jogar dourado no centro (padrão Clash Royale), árvore de melhorias em ramos com tiers (padrão Hades/roguelites), mapa com nós opacos e legenda (padrão Slay the Spire 2) e ações de combate na zona do polegar.

## Problemas vistos no playtest (24-25/11) [measured]

| Tela | Problema |
|---|---|
| Início | Só título e "Jogar" num fundo roxo; nenhuma promessa do jogo (monstros, masmorra). |
| Taverna | Lista de cartões brancos iguais com "Nível 0/3"; não dá pra ver progresso nem o que vem depois; compra sem recompensa visual. |
| Escolha inicial | Três linhas de lista; a escolha mais importante da partida parece um formulário. |
| Mapa | Nós translúcidos deixam as linhas passarem por trás do botão. |
| Combate | Funciona; falta hierarquia e polimento. |

## O que a pesquisa diz

1. **Navegação embaixo, sempre visível, ação principal no centro.** O Clash Royale coloca a barra de abas embaixo, troca de aba por toque ou deslize e põe o botão de batalha grande e amarelo no meio da aba central; o amarelo fica reservado ao botão mais importante. [The Rookies](https://discover.therookies.co/2020/02/24/game-design-ux-best-practices-detailed-breakdown-of-clash-royale/), [Mechanics of Magic](https://mechanicsofmagic.com/?p=15995), [Game Developer](https://gamedeveloper.com/audio/6-examples-of-ui-design-that-every-game-developer-should-study). Um redesign de portfólio do mesmo jogo aponta menus lotados como o defeito a evitar. [Rhythmd22](https://rhythmd22.github.io/Portfolio/Clash%20Royale%20Redesign.html)
2. **Zona do polegar.** Ações frequentes na metade de baixo; cantos de cima são difíceis com uma mão, então lá só ficam informação e ações raras (configurações). [ejaw 2026](https://ejaw.net/how-mobile-game-ux-interface-design-drives-player-retention-in-2026), [Unity](https://blog.unity.com/en/games/mobile-ui-design-best-practices-part-1)
3. **HUD mostra moeda, progresso e a ação principal; o laço é jogar, ganhar, melhorar, jogar.** [Epic, Fortnite mobile](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite)
4. **Meta-progressão em eixos separados.** O Espelho do Hades organiza melhorias em linhas próprias, com moeda e chave de desbloqueio, e permite trocar a escolha; o objetivo declarado é mudar o estilo da partida, não só inflar números. [saschb2b, Hades](https://saschb2b.github.io/game-mechanics/games/hades/meta-progression), [Prima Games](https://primagames.com/gaming/hades-guide-mirror-of-night-upgrades-fated-list-of-prophecies)
5. **Mapa de roguelite legível.** O Slay the Spire 2 aumentou e coloriu os ícones, garantiu que as linhas contrastem com o fundo, manteve o mapa numa tela e deu legenda e detalhe ao tocar. [slaythespire2.gg](https://slaythespire2.gg/news/qol-changes-slay-the-spire-2), [saschb2b, mapa DAG](https://saschb2b.github.io/game-mechanics/concepts/branching-dag-map), [untapped](https://sts2.untapped.gg/guides/how-to-make-the-best-map-choices-in-slay-the-spire-2)
6. **Título e seleção de personagem.** O botão principal é grande e diferente de tudo; a seleção tem agrupamento claro, contraste e controles previsíveis (setas e deslize no mesmo lugar). [Toptal](https://www.toptal.com/designers/ui/game-ui), [Roblox, estilo de UI](https://create.roblox.com/docs/tutorials/curriculums/user-interface-design/choose-an-art-style), referência visual em [Game UI Database](https://aftermath.site/game-ui-database.md)

A evidência sobre a tela do Espelho em si é fraca (guias de jogador, nenhuma análise de UX); a regra 4 vem do desenho do sistema, não do layout. [inferred]

## Decisões para a Masmorra Viva

| Tela | Decisão | Regra |
|---|---|---|
| Início | Tela-cartaz: logo em duas linhas com brilho, as três iniciais na frente, botão "Jogar" dourado embaixo, "Continuar" logo acima quando houver partida salva, engrenagem no canto. | 2, 6 |
| Hub (antiga Taverna + Escolha inicial) | Uma tela, três abas embaixo: **Taverna** (melhorias) · **Descer** (centro, aba inicial) · **Bestiário**. Topo: recordes e ouro. Troca de aba só por toque: o deslize ficou de fora porque brigaria com o carrossel da aba Descer. | 1, 2, 3 |
| Descer | Vitrine da inicial: criatura grande num pedestal, nome e elemento, setas e três fichas para trocar, botão dourado "Descer" na zona do polegar. A escolha deixa de ser uma tela separada. | 1, 6 |
| Taverna | Três ramos (Vigor, Garra, Domador) em colunas; cada nó mostra ícone, nível em pontinhos e custo; tier 2 trava até investir no ramo. Tocar abre o detalhe com o próximo nível e o botão de comprar; comprar tem pulo e brilho. | 4 |
| Mapa | Nós opacos (fundo sólido por baixo do gradiente), linhas desenhadas por baixo, legenda curta dos tipos de sala. | 5 |
| Combate | Mantém a estrutura; ações na faixa de baixo, hierarquia de cor (golpe principal mais forte), polimento de espaçamento. | 2 |

Ouro continua sendo o dourado da tela, então "Descer" e "Jogar" usam gold e nada mais usa gold como fundo de botão. [inferred]

## Riscos

- Prazo de sexta (27/11): o redesign não pode tocar regras de combate; o backend novo é só a árvore de melhorias, isolado num brief para o Gemini.
- Goldens não renderizam PNG de monstro; a prova visual fica nos prints do web build.
