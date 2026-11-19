# F0 · Fundação

> **Summary.** Projeto Flutter criado, dependências fixadas, adaptador OpenAI-compatible configurado e devolvendo JSON por schema (Firebase fica para o T7.01, D-15), fontes e Monster Builder Pack importados, e um script único de verificação. Faixa 0–7%. Dia D1 (qui 19/11).

### T0.01 · Criar projeto Flutter e estrutura de pastas
- Estado: feita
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
- Estado: feita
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
  - Nota (D-15): os pacotes `firebase_*` saem no T0.04 e voltam no T7.01.
- Aceite:
  - `flutter pub get` sem aviso; nenhuma dependência com `^` (só a restrição `sdk:` em `environment` pode ter).
- Verificar: `flutter pub get && grep -nE '^\s+[a-z_]+: \^' pubspec.yaml` (não deve imprimir nada)

### T0.03 · Endpoint OpenAI-compatible e config local
- Estado: pendente
- Progresso ao concluir: 2%
- Tamanho: P
- Executor: humano
- Depende de: T0.01
- Requisitos: RNF-04
- Ler antes: [ia.md](../knowledge/ia.md#modelo-e-configuração)
- Arquivos: `config/ia.local.json` (não versionado), `docs/knowledge/decisoes.md`
- Fazer (humano):
  - Escolher o provedor OpenAI-compatible (ex.: endpoint OpenAI-compatible da Gemini API, OpenRouter, ou LM Studio/Ollama local), criar uma chave com limite de gasto.
  - Preencher `config/ia.local.json` com `IA_BASE_URL`, `IA_API_KEY`, `IA_MODELO`, `IA_JSON_SCHEMA` (`true`/`false`), seguindo `config/ia.example.json` (criado no T0.04).
  - Anotar em `decisoes.md` provedor, base URL e modelo (nunca a chave).
- Aceite: `git check-ignore config/ia.local.json` confirma que o arquivo é ignorado; `curl` no `{IA_BASE_URL}/chat/completions` responde 200.
- Verificar: `git check-ignore -v config/ia.local.json`

### T0.04 · ClienteLlm OpenAI-compatible e spike de JSON por schema
- Estado: em andamento
- Progresso ao concluir: 4%
- Tamanho: M
- Executor: agente+humano (humano roda no emulador com a config local)
- Depende de: T0.02, T0.03 (só a execução real; o código e os testes não esperam)
- Requisitos: RF-04, RNF-02
- Ler antes: [ia.md](../knowledge/ia.md#modelo-e-configuração), [decisoes.md](../knowledge/decisoes.md)
- Arquivos: `pubspec.yaml`, `pubspec.lock`, `.gitignore`, `config/ia.example.json`, `lib/ia/config_ia.dart`, `lib/ia/cliente_llm.dart`, `lib/ia/cliente_openai_compat.dart`, `lib/ia/spike_ia.dart` (temporário), `lib/main.dart`, `test/ia/cliente_openai_compat_test.dart`, `docs/knowledge/decisoes.md`
- Fazer:
  - Pubspec: remover `firebase_core`, `firebase_ai`, `firebase_app_check`; adicionar `http` com versão exata.
  - `.gitignore`: `config/ia.local.json`. `config/ia.example.json` com as 4 chaves e valores de exemplo sem segredo.
  - `config_ia.dart`: lê os 4 `String.fromEnvironment`/`bool.fromEnvironment`; `temConfig` falso se faltar URL ou modelo; constantes `timeoutIa = Duration(seconds: 8)`, `tempConteudo = 0.9`, `tempFeitico = 0.6`, `montagemLivre = true`.
  - `cliente_llm.dart`: interface `ClienteLlm.gerarJson(...)` do doc.
  - `cliente_openai_compat.dart`: recebe `http.Client` injetável; monta o corpo com `response_format` `json_schema` (ou `json_object` se a flag for falsa, com o schema no prompt); `Authorization: Bearer` só se houver chave; status ≠ 200 ou corpo sem `choices[0].message.content` lança `ErroLlm` com o motivo (sem logar a chave).
  - Spike: botão de debug na tela inicial pede um monstro simplificado (nome, descricao, elemento enum) e mostra o JSON e a latência.
  - Rodar `flutter run --dart-define-from-file=config/ia.local.json`; registrar em `decisoes.md` as pendências do D1 como D-NN.
- Aceite:
  - Testes com `MockClient` (de `package:http/testing.dart`): corpo da requisição tem modelo, mensagens, temperatura e `response_format` certo nas duas variantes; 200 devolve o conteúdo; 401/500/corpo estranho lançam `ErroLlm`; sem chave não manda `Authorization`.
  - Uma chamada real devolve JSON parseável com `elemento` dentro do enum (humano confirma).
  - `grep -rn firebase lib pubspec.yaml` vazio.
- Verificar: `bash tool/check.sh`

### T0.05 · Fontes Fredoka e Figtree
- Estado: feita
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
- Estado: feita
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
- Estado: feita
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
