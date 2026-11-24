# Estudo: virar um roguelite de domar criaturas

> **Summary.** O combate atual não pede decisão: atacar é sempre a melhor jogada, os andares 1 a 6 não ameaçam e toda a dificuldade fica no chefe (medido no simulador). A proposta é trocar o herói solitário por um domador com uma equipe de até 3 criaturas: tipos com dica na tela, intenção do inimigo, troca de criatura, domar com isca e evolução. O mapa, as salas, os itens, a IA e o `MonstroMontado` ficam. Plano de execução em [F8-domador.md](../tasks/F8-domador.md).

Data: 24/11/2026. Modo: estudo e plano, sem código ainda.

## 1. Diagnóstico

Medido com o bot de [tool/simulacao/balanceamento_test.dart](../../tool/simulacao/balanceamento_test.dart), 200 jogadores x 15 partidas, `FonteLocal` [measured]:

| Métrica | Valor |
|---|---|
| Vitória na 1ª partida | 2% |
| Andar médio alcançado na 1ª partida | 6,7 de 8 |
| Turnos de combate na partida inteira | ~11 |
| Partidas até a 1ª vitória | mediana 10 (p25 8, p75 12) |
| Andar de morte na 1ª partida | 4:12 · 5:37 · 6:37 · 7:24 · 8:90 (45% morrem no chefe) |

Leitura [inferred]:

- **Nenhuma decisão no combate.** Os monstros dos andares 1–6 caem em 1–2 golpes. "Atacar" domina "Defender"; poção só importa no chefe.
- **Curva em degrau.** O jogo é fácil até virar uma parede no chefe. A primeira vitória exige ~10 partidas de grind na Taverna, longe da meta da T7.05 (1 em 5 vence).
- **O Feitiço Livre some sem IA.** O fallback devolve sempre `nada` ([feitico-livre.md](feitico-livre.md)). Na demo sem rede, a mecânica-vitrine não faz nada.
- **Pouco vínculo.** O herói não tem identidade e os monstros só aparecem para morrer. O `MonstroMontado` gera criaturas únicas, mas o jogador nunca fica com nenhuma.
- **UI.** A top bar ocupa demais (barra de PV grande, pílulas apertadas numa segunda linha). No mapa os ícones são pequenos e o chefe nasce fora da tela. No baú você abre duas vezes e a tela fica vazia. Os botões parecem ativos enquanto o texto ainda digita.

## 2. O que a pesquisa diz

| Fonte | Lição para nós |
|---|---|
| Slay the Spire: intenção do inimigo ([explicação](https://saschb2b.github.io/game-mechanics/concepts/enemy-intent-telegraph), [wiki](https://wikipedia.com/wiki/Slay_the_Spire)) | Mostrar o próximo golpe inimigo vira cada turno um quebra-cabeça (bloquear, trocar ou correr para matar). Só funciona se o inimigo sobrevive a algumas rodadas, então os monstros precisam de mais PV. |
| PokéRogue ([VideoGamer](https://www.videogamer.com/news/fan-made-roguelike-that-reinvents-pokemon-has-over-a-million-players-now), [jmduke](https://jmduke.com/posts/pokerogue.html)) | O loop que prende é capturar, montar a equipe e evoluir, com o registro (dex) persistindo entre partidas. O motor de batalha pode ser simples e legível. Saiu de ~100 mil para 1 milhão de jogadores em um mês. |
| Decktamer ([Sprites & Dice](https://spritesanddice.com/reviews/decktamer-first-look-dark-brutal-and-delightful-deckbuilder/)) | Domar custa um recurso escasso, e criaturas que caem saem da partida. Perder dói, então cada captura vale. |
| Dicefolk ([God is a Geek](https://godisageek.com/reviews/dicefolk-review/)) | Equipe pequena com rotação; cada recrutamento é uma escolha; a partida inteira cabe em menos de 1 hora. |
| Montabi ([GMG](https://www.greenmangaming.com/blog/montabi-turns-pokemon-into-an-exceptional-roguelike/)) | A graça do roguelite de domar é montar sinergia na hora, com o que aparece, em vez de planejar a equipe antes. |
| Aethermancer ([Destructoid](https://www.destructoid.com/reviews/aethermancer-early-access-review/)) | Uma equipe de 3 e escolhas entre lutas sustentam o gênero mesmo com escopo pequeno. |
| Cassette Beasts ([blog](https://cassettebeasts.com/?p=624), [Destructoid](https://www.destructoid.com/cassette-beasts-is-a-strange-but-exciting-take-on-pokemon/)) | Tabela de tipos só funciona se o jogo mostra o resultado na hora. Ninguém deve precisar decorar a tabela. |

Convergência [inferred]: equipe pequena, captura com custo, dica de tipo na tela, inimigo que avisa o que vai fazer e um registro que cresce entre partidas. Todas as fontes concordam. A evidência é de crítica e de devs, sem métricas de retenção publicadas além do PokéRogue.

Limite legal e de escopo: usamos só mecânicas de gênero (domar, tipos, evoluir). Nada de nomes, criaturas, sons ou arte de jogos existentes. A arte segue sendo o Monster Builder da Kenney (CC0) mais SVG nosso.

## 3. Design recomendado: "Domador da Masmorra"

### Loop

1. A Taverna leva à **escolha de 1 entre 3 criaturas iniciais**: fogo, gelo ou terra, cada uma com aparência fixa.
2. O mapa continua igual (8 andares, as mesmas salas).
3. **Combate:** a sua criatura ativa contra o monstro.
4. Depois de vencer: XP e loot. Durante a luta você pode **domar** o monstro.
5. **Fogueira:** reanima as criaturas desmaiadas e cura a equipe.
6. **Chefe:** 3 fases, e o elemento muda a cada fase, o que obriga a trocar de criatura.
7. Ao morrer, o ouro e o **Bestiário** (o Codex de hoje) ficam.

### Combate (1 contra 1, troca livre)

- Cada criatura tem PV, ATQ, DEF, elemento, nível e **2 golpes**: um neutro e um do seu elemento. Do nível 3 em diante, um terceiro golpe forte com recarga.
- **Tabela curta:** um anel de 4 (fogo > gelo > terra > raio > fogo) mais luz e sombra fortes uma contra a outra.
  - Vantagem dá dano ×1,5 (×2 é forte demais com só 2 golpes).
  - Desvantagem dá ×0,5.
  - A `fraqueza` do monstro passa a sair do elemento dele; a IA não decide mais.
- **Dica sempre visível:** cada botão de golpe mostra "Forte", "Fraco" ou nada contra o alvo atual.
- **Intenção do inimigo** em cima do monstro: "Golpe 7", "Carregando gelo 12" (vem no turno seguinte), "Defendendo" ou "Cura". A resposta boa varia (trocar para quem resiste, defender, matar antes), e isso acaba com "atacar sempre".
- **Trocar** gasta o turno, mas a criatura que entra recebe o golpe já com a resistência dela.
- **Defender** fica: corta o dano pela metade e dá +1 de carga ao próximo golpe forte.
- Poções valem para a criatura ativa.
- **Desmaiar:** a criatura fica fora até a próxima fogueira. Se as 3 desmaiarem, a partida acaba.
- Os **itens viram relíquias da equipe**: arma soma ATQ a todas, armadura soma DEF, amuleto soma PV. O `inventario.dart` e o baú continuam valendo, só muda a quem o bônus se aplica.

### Domar

- Botão **"Domar"** com **iscas** (começa com 2; vêm de baús, eventos e da Taverna).
- Chance = `base 15% + 70% × (1 − pv/pvMax)`, mostrada em % no botão. Monstro atordoado ganha +15%. Chefe não pode ser domado.
- Se falha, perde a isca e o turno. A tensão de "baixar a vida sem matar" é o centro do gênero.
- Equipe cheia (3): você escolhe quem solta ou desiste da captura.
- A criatura domada entra no nível do andar, com o nome e a aparência que a IA ou o fallback gerou.

### Progressão na partida

- XP por vitória vai para a criatura ativa; criaturas no banco ganham metade. Cada nível dá +PV, +ATQ e +DEF.
- **Evolução no nível 4:**
  - o `MonstroMontado` ganha partes extras (chifres, asas ou detalhe) e fica 10% maior;
  - o nome ganha um sufixo gerado ("Brasa" vira "Brasa Ancestral");
  - entra um golpe novo.
  - É barato, porque o pack já tem as partes, e vira o momento "uau" da demo.

### Feitiço Livre vira "Comando livre"

- Uma vez por combate o jogador escreve uma ordem ("morde a perna e congela").
- Com IA, o fluxo, o validador e a fórmula atuais continuam valendo.
- Sem IA, um **juiz local por palavras-chave** trata a ordem (`gelo/frio/neve`, `cura/curar`, `escudo/proteger`, `fogo/queima` e assim por diante):
  - acha o efeito e o elemento;
  - a potência depende de o elemento combinar com a criatura ativa;
  - só devolve "Nada acontece" sem nenhuma palavra reconhecida.
- Isso conserta a demo offline.

### Meta (Taverna e Bestiário)

- Bestiário: cada espécie vista ou domada fica registrada, com o desenho; vale como o "álbum".
- Melhorias:
  - as atuais mudam de alvo (PV, ATQ e DEF da equipe);
  - "Mochila velha" vira +1 isca inicial;
  - "Segunda faísca" vira +1 Comando livre;
  - uma nova, "Ninho", libera uma 4ª criatura inicial (sombra).

### Ritmo-alvo (o simulador mede)

- Combate comum: 3 a 5 turnos (hoje 1 ou 2), com PV dos monstros ×1,6.
- Partida: 10 a 15 min.
- 1ª vitória: entre a 3ª e a 5ª partida, com 20 a 30% de vitórias na 1ª partida de um bot que usa vantagem de tipo.
- O bot ganha uma política "esperta" (troca pela vantagem, doma abaixo de 40% de PV), e a distância entre o bot burro e o esperto mostra se as decisões importam.

### UI que muda junto

- **Top bar compacta, 1 linha:** 3 retratos da equipe com mini barra de PV (a ativa destacada), ouro e iscas. Some a barra grande de PV e a segunda linha de pílulas.
- **Combate:**
  - o inimigo fica no alto à direita e a sua criatura embaixo à esquerda (convenção do gênero, arte nossa);
  - a intenção do inimigo aparece em cima dele;
  - 2 ou 3 botões de golpe com a dica de tipo, mais Trocar, Domar (%), Poção e Comando livre.
- **Mapa:** ícones maiores, rolagem até o andar atual e o chefe visível no topo.
- **Baú:** abre uma vez só, e o loot da vitória mostra o item na folha, sem uma segunda tela.
- Texto digitando: o toque completa o texto em vez de ser ignorado.

### O que fica de fora (corte consciente)

- Sem batalha dupla nem habilidade passiva por espécie.
- Sem árvore de golpes: são 2 ou 3 golpes fixos por elemento, de uma tabela.
- Sem troca entre jogadores nem online.
- Sem cruzar criaturas.
- O Firebase (T7.01) só entra se sobrar tempo; o adaptador atual basta para a demo.

## 4. O que já existe e é reaproveitado

| Peça | Arquivo | Uso novo |
|---|---|---|
| `Elemento`, `fraqueza` | `lib/game/modelos/conteudo.dart` | elemento da criatura, tabela de tipos |
| `MonstroMontado` e partes | `lib/ui/jogo/monstro_montado.dart`, `partes_monstro.dart` | criaturas da equipe; partes extras na evolução |
| Geração de monstro com nome e falas (IA ou fallback) | `lib/ia/`, `assets/fallback.json` | criatura domada já nasce com nome |
| Status (queimar, atordoar, enfraquecer, escudo) | `lib/game/modelos/status.dart` | efeitos de golpe elemental |
| Eventos de combate e efeitos visuais | `lib/game/combate.dart`, `lib/ui/jogo/` | a mesma fila de eventos, com o golpe da criatura |
| Mapa, salas, eventos, baú, fogueira | `lib/game/mapa.dart`, `evento.dart`, `loot.dart` | sem mudança de regra; a fogueira reanima |
| Feitiço Livre, validador, prompts | `lib/game/feitico.dart`, `lib/ia/` | Comando livre, mais o juiz local |
| Taverna e meta | `lib/game/taverna.dart` | as melhorias mudam de alvo |
| Codex | `lib/ui/telas/codex/` | Bestiário |
| Simulador | `tool/simulacao/` | o gate de balanceamento de cada fase |

## 5. Riscos

- **Refator do combate** (`combate.dart` com 914 linhas, `partida_controller.dart` com 964).
  - Mitigação: `EstadoCombate` ganha `equipe` e `ativa`, e o lugar do herói passa a ser a criatura ativa.
  - Os testes de regra atuais viram a rede de segurança, reescritos onde o herói some.
- **Prazo:** 3,5 dias para F8 e entrega. A ordem do plano põe primeiro o que deixa o jogo divertido (regras e combate), e o corte começa pelo fim (evolução visual, depois Bestiário, depois Comando livre local).
- **Saves antigos:** o formato da `Partida` muda. Um save velho é descartado na carga, com um aviso; a meta (ouro, melhorias) é migrada.
- A apresentação no `status.md` ainda diz 25/11; o plano assume **sexta 27/11** [unverified, confirmar].

## 6. Recomendação

Fazer a virada para domador na ordem de [F8-domador.md](../tasks/F8-domador.md):

1. regras puras com simulador;
2. combate de equipe jogável;
3. domar e evoluir;
4. UI;
5. Comando livre offline;
6. balanceamento, polimento e entrega.

Cada fase termina jogável, e um corte não quebra a demo.
