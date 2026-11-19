# F0 · Fundação

> **Summary.** Projeto Flutter criado, dependências fixadas, Firebase configurado, primeira chamada ao Gemini devolvendo JSON por schema, fontes e Monster Builder Pack importados, e um script único de verificação. Faixa 0–7%. Dia D1 (qui 19/11).

### T0.01 · Criar projeto Flutter e estrutura de pastas
- Estado: pendente
- Progresso ao concluir: 1%
- Tamanho: P
- Executor: agente
- Depende de: —
- Requisitos: RNF-03
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#estrutura)
- Arquivos: raiz do repo (`pubspec.yaml`, `lib/`, `android/`, `ios/`, `test/`, `analysis_options.yaml`, `.gitignore`)
- Fazer:
  - `flutter create --org br.edu.masmorra --project-name masmorra_viva --platforms android,ios .` na raiz do repo (não apagar `docs/`, `AGENTS.md`).
  - Criar as pastas vazias de `lib/` da arquitetura (`app`, `game/modelos`, `ia`, `estado`, `ui/kit`, `ui/jogo`, `ui/telas`, `dados`, `servicos`) com um `.gitkeep` onde ficar vazia, e `assets/{monstros,icones,sfx,fonts}`, `tool/`, `test/{game,ia,ui,estado,dados}`.
  - `main.dart` mínimo: `MaterialApp` com uma tela "Masmorra Viva".
  - Orientação travada em retrato (Android manifest, iOS Info.plist).
  - `analysis_options.yaml` com `flutter_lints`.
- Aceite:
  - `flutter run` abre o app num emulador Android com o texto "Masmorra Viva".
  - Estrutura de pastas igual à de `arquitetura.md`.
- Verificar: `flutter analyze && flutter test`

### T0.02 · Fixar dependências no pubspec
- Estado: pendente
- Progresso ao concluir: 2%
- Tamanho: P
- Executor: agente
- Depende de: T0.01
- Requisitos: —
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#pacotes)
- Arquivos: `pubspec.yaml`, `pubspec.lock`
- Fazer:
  - `flutter pub add firebase_core firebase_ai firebase_app_check flutter_riverpod flutter_animate flutter_svg audioplayers flutter_tts shared_preferences`.
  - Trocar os `^x.y.z` por versões exatas (sem `^`) iguais às resolvidas no lock.
  - Declarar `assets/` (monstros, icones, sfx, fallback.json, sugestoes.json) e `fonts:` (vazio por enquanto, preenchido em T0.05).
  - Commitar `pubspec.lock`.
- Aceite:
  - `flutter pub get` sem aviso; nenhuma dependência com `^` (só a restrição `sdk:` em `environment` pode ter).
- Verificar: `flutter pub get && grep -nE '^\s+[a-z_]+: \^' pubspec.yaml` (não deve imprimir nada)

### T0.03 · Projeto Firebase e flutterfire configure
- Estado: pendente
- Progresso ao concluir: 2%
- Tamanho: P
- Executor: humano
- Depende de: T0.01
- Requisitos: RNF-04
- Ler antes: [ia.md](../knowledge/ia.md#modelo-e-configuração)
- Arquivos: `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `firebase.json`
- Fazer (humano no console):
  - Criar projeto Firebase "masmorra-viva-dev" (e mais tarde um separado para a apresentação, ver riscos).
  - Em Firebase AI Logic, habilitar **Gemini Developer API** (sem cartão).
  - Rodar `dart pub global activate flutterfire_cli` e `flutterfire configure` para Android e iOS.
  - Anotar em `docs/knowledge/decisoes.md` o ID do projeto (não é segredo) e os modelos disponíveis no console.
- Aceite:
  - `lib/firebase_options.dart` existe; `Firebase.initializeApp` roda sem erro no emulador.
- Verificar: `flutter run` e ver no log que o Firebase inicializou.

### T0.04 · Spike: Gemini devolve JSON por schema
- Estado: pendente
- Progresso ao concluir: 4%
- Tamanho: M
- Executor: agente+humano (humano roda no emulador e confirma)
- Depende de: T0.02, T0.03
- Requisitos: RF-04, RNF-02
- Ler antes: [ia.md](../knowledge/ia.md)
- Arquivos: `lib/ia/config_ia.dart`, `lib/ia/spike_gemini.dart` (temporário), `docs/knowledge/decisoes.md`
- Fazer:
  - `config_ia.dart`: constantes `nomeModelo`, `timeoutIa = Duration(seconds: 8)`, `tempConteudo = 0.9`, `tempFeitico = 0.6`, `montagemLivre = true`.
  - Chamar o modelo via `FirebaseAI.googleAI().generativeModel(...)` com `responseMimeType: 'application/json'`, schema de um monstro simplificado (nome, descricao, elemento enum) e `ThinkingConfig.withThinkingLevel(ThinkingLevel.low)`.
  - Mostrar o JSON na tela inicial atrás de um botão de debug.
  - Descobrir e registrar em `decisoes.md`: nome exato do modelo (Flash/Flash-Lite mais novo, fora da família 2.5), se o parâmetro é `responseSchema` ou `responseJsonSchema`, se `ThinkingLevel.low` é aceito, latência de 3 chamadas.
- Aceite:
  - Uma chamada real devolve JSON parseável com `elemento` dentro do enum.
  - As 3 pendências de `decisoes.md` ("Pendentes para o D1") resolvidas como decisões D-NN.
- Verificar: `flutter analyze`; execução manual no emulador.

### T0.05 · Fontes Fredoka e Figtree
- Estado: pendente
- Progresso ao concluir: 5%
- Tamanho: P
- Executor: agente
- Depende de: T0.01
- Requisitos: RF-10
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#tipografia)
- Arquivos: `assets/fonts/Fredoka-*.ttf`, `assets/fonts/Figtree-*.ttf`, `assets/fonts/OFL.txt`, `pubspec.yaml`
- Fazer:
  - Baixar do Google Fonts (repositório github.com/google/fonts, licença OFL) Fredoka (pesos 500, 600, 700) e Figtree (500, 700). Incluir as licenças.
  - Declarar as famílias `Fredoka` e `Figtree` no `pubspec.yaml`.
  - Não usar o pacote `google_fonts` (precisa funcionar offline).
- Aceite:
  - Um `Text` com `fontFamily: 'Fredoka'` renderiza a fonte em modo avião.
- Verificar: `flutter analyze`

### T0.06 · Monster Builder Pack e enums de partes
- Estado: pendente
- Progresso ao concluir: 6%
- Tamanho: M
- Executor: agente
- Depende de: T0.01
- Requisitos: RF-11
- Ler antes: [ia.md](../knowledge/ia.md#schemas-de-conteúdo), [sistema-visual.md](../knowledge/sistema-visual.md#arte)
- Arquivos: `assets/monstros/**` (PNG do pacote), `assets/monstros/LICENSE.txt`, `tool/gerar_partes.dart`, `lib/game/modelos/partes_monstro.dart` (GERADO)
- Fazer:
  - Baixar o Kenney Monster Builder Pack (kenney.nl, CC0). Copiar só os PNG das partes usadas (corpos A–F, olhos, bocas, braços, pernas, chifres) nas 6 cores. Manter os nomes originais. Incluir a licença.
  - `tool/gerar_partes.dart` (Dart puro, `dart run tool/gerar_partes.dart`) lê `assets/monstros/` e escreve `partes_monstro.dart` com enums `CorpoMonstro`, `CorMonstro`, `OlhosMonstro`, `BocaMonstro`, `BracosMonstro`, `PernasMonstro`, `ChifresMonstro` (com `nenhum`), cada valor com o caminho do asset por cor quando aplicável. Cabeçalho "GERADO, não edite".
  - Listar no topo do arquivo gerado a contagem de cada parte.
- Aceite:
  - `partes_monstro.dart` compila, não importa Flutter e cada caminho citado existe em `assets/`.
  - Tamanho total de `assets/monstros/` < 8 MB.
- Verificar: `dart run tool/gerar_partes.dart && flutter analyze && du -sh assets/monstros`

### T0.07 · Script de verificação tool/check.sh
- Estado: pendente
- Progresso ao concluir: 7%
- Tamanho: P
- Executor: agente
- Depende de: T0.02
- Requisitos: RNF-03, RNF-07
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#verificação)
- Arquivos: `tool/check.sh`
- Fazer:
  - Script bash com `set -euo pipefail`: `dart format --output=none --set-exit-if-changed lib test tool`, `flutter analyze`, `flutter test`.
  - Falhar se `grep -rn "package:flutter" lib/game` encontrar algo.
  - Falhar se `grep -rnE "Color\(0x" lib/ui lib/app --exclude=tema.dart` encontrar algo (RNF-07).
- Aceite:
  - `tool/check.sh` passa no projeto atual e falha se alguém pôr `import 'package:flutter/material.dart';` em `lib/game/`.
- Verificar: `bash tool/check.sh`
