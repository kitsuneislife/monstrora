# Sistema visual

> **Summary.** Visual portado do Stud UI (lib de UI da equipe para Roblox): tokens gerados para `lib/app/tema.dart` por `tool/gerar_tema.mjs`, widget `Chunk` (gradiente, contorno da cor escura, brilho, lip rígido), texto branco sempre contornado, fundo noturno. Roxo só onde a IA age. Nenhum PNG do kit entra no app (licença); ícones em SVG próprios, monstros do Kenney Monster Builder Pack (CC0). Animações com `flutter_animate` nos tempos da tabela abaixo.

## Origem dos tokens

- Fonte: `tokens/tokens.json` do Stud UI (repositório privado da equipe). Para regenerar o tema, copie o arquivo para `tool/stud_tokens/tokens.json`; ele é ignorado pelo git porque a licença não permite publicar (só o JSON; nada de PNG, áudio ou modelos).
- Estrutura: `hues.<nome>.{top, base, bottom, edge, shade, usage}` para sky, green, red, gold, purple, pink, orange, navy, cloud; `surface.paper..paper-4`; e demais grupos (raios, contornos, lip, espaçamento) conforme o arquivo.
- `tool/gerar_tema.mjs` (Node, sem dependências) lê o JSON e escreve `lib/app/tema.dart` com classes `Matiz` (top, base, bottom, edge, shade), `Matizes.sky` etc., `Papel`, `Raios`, `Lip`, `Espaco`. Arquivo gerado tem cabeçalho "GERADO, não edite".
- Medidas de componente: referência em `web/stud-ui.css` do Stud UI.
- RNF-07: nenhuma cor, raio ou fonte fora de `tema.dart`. Código de tela não usa `Color(0x...)` solta (um teste ou lint com grep garante).

## Princípios

- Tocável é gordinho: gradiente top→base→bottom, borda de 3 px na cor `edge`, faixa de brilho no topo, lip rígido (sombra sem blur) que vai a zero ao pressionar.
- Um matiz, um significado. O contorno é a própria cor escurecida (`edge`), nunca preto.
- Texto branco sobre cor sempre com contorno (`TextoContornado`).
- O jogo não usa preto em lugar nenhum.

## Matizes no jogo

| Matiz | Significado |
|---|---|
| sky | Atacar, seleção, sala atual |
| purple | Tudo que vem da IA: feitiço, evento, narração (regra do jogo: roxo só onde a IA age) |
| green | Comprar, equipar, curar, fogueira |
| red | Vida, perigo, combate, chefe |
| gold | Ouro, recompensa, lendário, jogar |
| orange | Baú, fraqueza do monstro |
| cloud | Ação secundária: Defender, Guardar |
| navy · night | HUD e fundo da masmorra |

## Fundo

Gradiente vertical `#2B3290 → #0A1440` com textura de pontinhos em 5% de branco (CustomPaint, cacheado). Cartões de texto em papel branco com tinta `#0E1B4A`.

## Componentes (`lib/ui/kit/`)

| Widget | Papel | Notas |
|---|---|---|
| `Chunk` | Botão/superfície base | matiz, raio, lip, child, onTap, habilitado; cinza quando desabilitado; som + haptic no toque |
| `TextoContornado` | Texto branco com contorno | Stack de dois `Text`: baixo com `Paint..style=stroke`, largura 0,16 em, cor edge; cima branco; sombra 2 px |
| `Painel` | Painel de papel | sombra difusa permitida aqui |
| `BarraStatus` | Vida/progresso | valor cai em 250 ms, rastro claro em 500 ms; `Semantics("Vida: 22 de 30")` |
| `PilulaMoeda` | Ouro no HUD | pulinho ao receber |
| `Fita` | Ribbon (Lendário, Chefe, Recorde) | |
| `Selo` | Badge de efeito/status | sempre com texto escrito |
| `Toast` | Aviso curto | sombra difusa permitida |
| `ItemCard` | Item por raridade | borda e brilho pela raridade, nome da raridade escrito |
| `Brilho`, `Raios` | Efeitos de revelação | `RepaintBoundary`, raios giram em 22 s, brilhos de 1,8 s |

Componentes de jogo (`lib/ui/jogo/`): `MonstroMontado`, `NumeroDano`, `DadoD20`, `TextoMaquina`, `Revelacao`.

## Raridade

A raridade nunca depende só da cor: o nome vai escrito.

| Raridade | Visual |
|---|---|
| Comum | Borda cinza-azul, pop simples |
| Incomum | Verde, pop e brilho |
| Raro | Azul, anel de luz |
| Épico | Roxo, raios girando |
| Lendário | Ouro, raios, brilhos, fita, som de conquista; entra no Codex |

## Tipografia

- **Fredoka 700** (display): títulos, botões, números, nomes. Contorno 0,16 em sobre cor. 18–25 sp em botões, hero 44.
- **Figtree 700** (texto): narração e descrições, corpo 15–16 sp, nunca abaixo de 12 sp.
- TTF embutidos em `assets/fonts/` (OFL), funciona offline.
- Voz da interface: sentence case, verbo no imperativo nos botões ("Atacar", "Equipar"), sem emoji, uma exclamação por tela só em recompensa, erros dizem o que falta ("Faltam 14 de ouro").

## Arte

- **Monstros:** Kenney Monster Builder Pack (CC0), em camadas: corpo, pernas, braços, boca, olhos, chifres. Pontos de encaixe fixos por tipo de corpo em `lib/ui/jogo/encaixes_monstro.dart`.
- **Vida:** respira (escala 1 → 1,02 em 2,4 s), pisca a cada 3–5 s, squash 1,15 × 0,85 por 120 ms ao levar golpe.
- **Ícones:** SVG próprios no estilo do kit (forma cheia, contorno da cor escura, luz em cima à esquerda) via `flutter_svg`, em `assets/icones/`.

## Movimento e feedback

| Momento | Efeito | Tempo |
|---|---|---|
| Pressionar botão | Afunda a altura do lip, clique | 80 ms |
| Abrir painel ou folha | Pop com curva Back out | 220 ms |
| Golpe normal | Flash branco, squash, tremida 6 px, número sobe 40 px | 80 · 120 · 600 ms |
| Crítico | Pausa no impacto, anel dourado, tremida 12 px, número maior em ouro, vibração forte | 60 · 350 ms |
| Herói leva dano | Borda da tela pisca vermelho, vibração leve | 150 ms |
| Barra de vida | Valor cai, depois o rastro | 250 · 500 ms |
| IA pensando | d20 girando com brilhos roxos | mín. 1.200 ms |
| Narração | Máquina de escrever, toque pula | 25 ms/letra |
| Ouro ganho | Moedas voam até a pílula, que pula | 500 ms |
| Lendário | Raios, brilhos, fita, som | 1.500 ms |

Constantes em `lib/app/tempos.dart`. Reduzir movimento (`MediaQuery.disableAnimationsOf` ou toggle nas configurações): pulsos, giros, brilhos e tremidas desligam; flash e números ficam.

## Acessibilidade

- Alvos de toque ≥ 48 dp; controles perto dos polegares, centro livre para o monstro.
- Texto ≥ 12 sp; narração 15–16 sp; escala de fonte do sistema respeitada até 1,3×.
- Cor nunca é a única pista: raridade com nome, sala com ícone, efeito com selo escrito, selecionado ganha anel.
- `Semantics` em botões e barras.
- Contraste ≥ 4,5:1 (texto escuro no papel; texto branco sempre contornado).
- Voz (TTS) opcional, ligada por padrão só nas falas do chefe.

## Performance

Lip e contornos são sombras sem blur e bordas (baratos). Sombra difusa só em painel e toast. `RepaintBoundary` em raios e brilhos. `TextoContornado` só redesenha quando o texto muda.
