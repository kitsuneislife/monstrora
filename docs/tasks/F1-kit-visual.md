# F1 · Kit visual (port do Stud UI)

> **Summary.** Tokens do Stud UI viram `lib/app/tema.dart` por script; componentes Chunk, TextoContornado, Painel, BarraStatus, PilulaMoeda, Fita, Selo, Toast e ItemCard em `lib/ui/kit/`; vitrine `/kit` com goldens; ícones SVG próprios. Faixa 7–20%. Dias D1–D2. Nenhum PNG do Stud UI entra no app.

### T1.01 · Gerador de tema a partir dos tokens
- Estado: pendente
- Progresso ao concluir: 8%
- Tamanho: M
- Executor: agente
- Depende de: T0.01
- Requisitos: RF-10, RNF-07
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#origem-dos-tokens)
- Arquivos: `tool/stud_tokens/tokens.json`, `tool/gerar_tema.mjs`, `lib/app/tema.dart` (GERADO), `lib/app/tempos.dart`
- Fazer:
  - Copiar `tokens/tokens.json` do Stud UI (`<stud-ui>/tokens/tokens.json`) para `tool/stud_tokens/`. Só esse arquivo.
  - `gerar_tema.mjs` (Node puro, sem npm install): lê o JSON e escreve `tema.dart` com `class Matiz { top, base, bottom, edge, shade }`, `abstract final class Matizes { static const sky = Matiz(...); ... }` para todos os `hues`, `Papel` (paper..paper-4), e os grupos de raio, contorno, lip e espaçamento que existirem no JSON. Adicionar à mão no gerador as cores do jogo: `noiteTopo #2B3290`, `noiteBase #0A1440`, `tinta #0E1B4A`, e as cores de raridade (comum cinza-azul, incomum green, raro sky, épico purple, lendário gold).
  - `ThemeData` base em `tema.dart` com Figtree como fonte padrão e fundo `noiteBase`.
  - `tempos.dart`: todas as durações da tabela de movimento (`toque = 80ms`, `pop = 220ms`, `flash = 80ms`, `squash = 120ms`, `numeroSobe = 600ms`, `pausaCritico = 60ms`, `tremidaCritico = 350ms`, `danoHeroi = 150ms`, `barraValor = 250ms`, `barraRastro = 500ms`, `dadoMinimo = 1200ms`, `letra = 25ms`, `ouroVoa = 500ms`, `lendario = 1500ms`).
- Aceite:
  - `node tool/gerar_tema.mjs` regenera `tema.dart` idêntico (idempotente).
  - Nenhuma cor de `tema.dart` digitada à mão fora do gerador.
- Verificar: `node tool/gerar_tema.mjs && git diff --exit-code lib/app/tema.dart && flutter analyze`

### T1.02 · Widget Chunk
- Estado: pendente
- Progresso ao concluir: 10%
- Tamanho: M
- Executor: agente
- Depende de: T1.01
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#componentes-libuikit), seção 13 do [PRD](../prd/masmorra-viva-prd-v1.1.html) (receita do Chunk)
- Arquivos: `lib/ui/kit/chunk.dart`, `test/ui/chunk_test.dart`
- Fazer:
  - `Chunk({required Matiz matiz, double raio, double lip, required Widget child, VoidCallback? onTap, bool habilitado = true, String? semantica})`.
  - Gradiente vertical top/base/bottom (stops 0, .5, 1), borda 3 px `edge`, `BoxShadow` sem blur deslocado `lip` na cor `edge`; ao pressionar, conteúdo desce `lip` e a sombra vai a 0 em `Tempos.toque`.
  - Faixa de brilho no topo (branco ~35%) e faixa escura embaixo, dentro de um `ClipRRect`.
  - Desabilitado: matiz cinza (derivado de `cloud`/`paper-4`), sem onTap.
  - Alvo de toque mínimo 48 dp; `Semantics(button: true, label: semantica)`.
  - Gancho opcional `onPressSom`/haptic deixado como callback global em `servicos/` (implementado em T6.04).
- Aceite:
  - Teste de widget: tap chama onTap; desabilitado não chama; tamanho ≥ 48×48.
- Verificar: `bash tool/check.sh`

### T1.03 · Widget TextoContornado
- Estado: pendente
- Progresso ao concluir: 11%
- Tamanho: P
- Executor: agente
- Depende de: T1.01, T0.05
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#componentes-libuikit)
- Arquivos: `lib/ui/kit/texto_contornado.dart`
- Fazer:
  - `TextoContornado(String texto, {required Color contorno, double tamanho = 20, Color cor = branco})`. Stack de dois `Text` Fredoka 700: o de baixo com `foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = tamanho * 0.16 * 2..color = contorno` e o de cima preenchido, mais `Shadow(offset: Offset(0, 2))`.
  - Respeitar `textScaler` até 1,3× (clamp).
  - Widget const-friendly; não reconstrói o Paint sem mudar texto/tamanho.
- Aceite:
  - Renderiza com contorno visível sobre `Matizes.sky.base` na vitrine.
- Verificar: `bash tool/check.sh`

### T1.04 · Painel e FundoMasmorra
- Estado: pendente
- Progresso ao concluir: 12%
- Tamanho: M
- Executor: agente
- Depende de: T1.01
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#fundo)
- Arquivos: `lib/ui/kit/painel.dart`, `lib/ui/kit/fundo_masmorra.dart`
- Fazer:
  - `Painel`: papel branco, borda 3 px `navy.edge`, raio grande, sombra difusa leve, padding do token de espaçamento, título opcional numa fita/cabeçalho colorido por matiz.
  - `FundoMasmorra`: gradiente `noiteTopo → noiteBase` + `CustomPaint` de pontinhos 5% branco, com `RepaintBoundary` e `isComplex: true`, `shouldRepaint` false.
  - Texto padrão dentro do painel em `tinta`.
- Aceite:
  - Vitrine mostra painel com título sobre o fundo noturno; nenhum preto.
- Verificar: `bash tool/check.sh`

### T1.05 · BarraStatus com rastro
- Estado: pendente
- Progresso ao concluir: 14%
- Tamanho: M
- Executor: agente
- Depende de: T1.03
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#movimento-e-feedback)
- Arquivos: `lib/ui/kit/barra_status.dart`, `test/ui/barra_status_test.dart`
- Fazer:
  - `BarraStatus({required int valor, required int maximo, Matiz matiz = red, String rotulo = 'Vida', List<double> marcas = const []})`.
  - Trilha `paper-3`, preenchimento com gradiente do matiz, texto "22 / 30" contornado no centro.
  - Ao diminuir: preenchimento cai em `Tempos.barraValor`; rastro claro cai depois em `Tempos.barraRastro`. Ao aumentar: sobe direto.
  - `marcas`: linhas verticais (usadas no chefe em 0,6 e 0,25).
  - `Semantics(label: '$rotulo: $valor de $maximo')`.
- Aceite:
  - Teste: semântica correta; valor acima do máximo é limitado; animação termina após 750 ms (`pumpAndSettle`).
- Verificar: `bash tool/check.sh`

### T1.06 · PilulaMoeda
- Estado: pendente
- Progresso ao concluir: 14%
- Tamanho: P
- Executor: agente
- Depende de: T1.03
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#componentes-libuikit)
- Arquivos: `lib/ui/kit/pilula_moeda.dart`
- Fazer:
  - Pílula navy com ícone de moeda (placeholder até T1.10) e número em Fredoka contornado; separador de milhar com ponto ("1.280").
  - Quando o valor aumenta: pulinho (escala 1 → 1,15 → 1, ~300 ms) e contagem do número.
  - Expor uma `GlobalKey`/posição para as moedas voarem até ela (usada em T6.01).
- Aceite:
  - Vitrine: botão de teste soma 10 e a pílula pula.
- Verificar: `bash tool/check.sh`

### T1.07 · Fita, Selo e Toast
- Estado: pendente
- Progresso ao concluir: 16%
- Tamanho: M
- Executor: agente
- Depende de: T1.03
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#componentes-libuikit)
- Arquivos: `lib/ui/kit/fita.dart`, `lib/ui/kit/selo.dart`, `lib/ui/kit/toast.dart`
- Fazer:
  - `Fita(texto, matiz)`: ribbon com pontas recortadas (CustomClipper), texto contornado.
  - `Selo(texto, matiz, {icone})`: badge pequeno arredondado; sempre com texto (cor nunca é a única pista).
  - `Toast`: função `mostrarToast(context, texto, {matiz})` com overlay, pop de entrada (`Tempos.pop`, curva `Curves.easeOutBack`), some em 2 s; sombra difusa.
- Aceite:
  - Vitrine mostra fita "Lendário", selos "fraca a fogo" (orange) e "atordoar" (purple), e um toast.
- Verificar: `bash tool/check.sh`

### T1.08 · ItemCard por raridade
- Estado: pendente
- Progresso ao concluir: 17%
- Tamanho: M
- Executor: agente
- Depende de: T1.04, T1.07
- Requisitos: RF-10, RF-13
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#raridade), [game-design.md](../knowledge/game-design.md#itens-e-raridade)
- Arquivos: `lib/ui/kit/item_card.dart`
- Fazer:
  - Recebe dados simples (nome, raridade como enum local ou do `game/`, slot, bônus, efeito, descrição, ícone) e desenha: borda e fundo pela cor de raridade, nome da raridade escrito num selo, selos de slot/bônus/efeito, descrição em Figtree.
  - Versão compacta (para mochila e Codex) e completa.
  - Se o enum `Raridade` ainda não existir em `game/`, criar em `lib/game/modelos/item.dart` só o enum (T2.03 completa o modelo).
- Aceite:
  - Vitrine mostra os 5 cartões, cada um com o nome da raridade escrito.
- Verificar: `bash tool/check.sh`

### T1.09 · Vitrine /kit e goldens
- Estado: pendente
- Progresso ao concluir: 18%
- Tamanho: P
- Executor: agente
- Depende de: T1.02, T1.03, T1.04, T1.05, T1.06, T1.07, T1.08
- Requisitos: RF-10
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#testes)
- Arquivos: `lib/ui/telas/debug/vitrine_kit.dart`, `test/ui/kit_golden_test.dart`, `test/ui/goldens/*.png`
- Fazer:
  - Tela de vitrine com todos os componentes em cada matiz, acessível por botão de debug na tela inicial (só `kDebugMode`).
  - Golden tests de Chunk (normal, pressionado, desabilitado), Painel e BarraStatus, carregando as fontes reais no teste (`FontLoader`).
- Aceite:
  - `flutter test` gera e passa os goldens; rodar de novo não muda os PNG.
- Verificar: `flutter test --update-goldens test/ui && bash tool/check.sh`

### T1.10 · Ícones SVG base
- Estado: pendente
- Progresso ao concluir: 20%
- Tamanho: M
- Executor: agente
- Depende de: T0.02
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#arte)
- Arquivos: `assets/icones/*.svg`, `lib/ui/kit/icone.dart`
- Fazer:
  - Desenhar em SVG, no estilo do kit (forma cheia, contorno da cor escura, luz em cima à esquerda, viewBox 64×64): atacar (espada), defender (escudo), feitiço (estrela/varinha), item (poção), combate (caveira simpática ou espadas cruzadas), evento (ponto de interrogação), baú, fogueira, chefe (coroa), ouro (moeda), vida (coração), estrela de criatividade, d20, mochila, codex (livro), engrenagem, e ícones de item (espada, machado, cajado, adaga, armadura, escudo, capa, anel, colar, amuleto, meia, chapéu).
  - `Icone(nome, {tamanho})` usando `flutter_svg`, com enum de nomes.
  - Nada de PNG do Stud UI (licença).
- Aceite:
  - Todos os ícones aparecem na vitrine sem erro de parse.
- Verificar: `bash tool/check.sh`
