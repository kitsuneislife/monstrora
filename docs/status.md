# Status

> **Summary.** Monstrora (pacote `masmorra_viva`): roguelite de domar em Flutter, jogável em `main` na web e em APK. Falta o playtest (T8.14) e o build com roteiro da demo (T8.15). Histórico até 27/11 em [archive/status-2026-11-27.md](archive/status-2026-11-27.md).

Atualizado: 01/12/2026.

## Estado

- F0 a F6 e as fatias da [F8](tasks/F8-domador.md) até a T8.13 estão em `main`: equipe de até 3, tipos, intenção, domar, evoluir, traços, elites, Bestiário, Taverna, redesign da UI, sprites, ícones, música e animações.
- Feitiço Livre e IA remota congelados desde 24/11 (flags em `recursosProvider`, código mantido).
- Último conserto de jogo, 27/11: áudio no APK release (`path_provider_android` preso em 2.2.x no `pubspec.yaml`; remover quando o upstream corrigir). Testado num Xiaomi real [measured].
- 01/12: [README](../README.md) novo com banner e capturas do build web.
- 01/12: público em [kitsuneislife/monstrora](https://github.com/kitsuneislife/monstrora) (remoto `public`), com histórico reescrito sem `tokens.json`. O `masmorra` segue privado como backup e continua sendo o `origin`.

## Próximo passo

1. Confirmar a data de entrega: [AGENTS.md](../AGENTS.md) diz 25/11 e o status anterior dizia 27/11; as duas já passaram.
2. T8.14: playtest com gente, para conferir o balanço que só o simulador mediu (esperto 22% na 1ª partida, burro 0%).
3. T8.15: build e roteiro da demo sem o Feitiço.
4. Só se a IA voltar: T0.03 (provedor e `config/ia.local.json`), T0.04 ao vivo e [F7](tasks/F7-entrega.md).

## Falhas conhecidas

- Criatura evoluída perde o sprite e vira montagem Kenney: o nome ganha um sufixo e `spriteCriatura` procura pelo nome inteiro [inferred, lido no código].
- Monstro neutro mostra o selo "Fraca a nenhum" no combate [measured].
- O selo de intenção do chefe corta "Carregando golpe..." em 390 px de largura [measured].
- O sprite de frente da Geleira Real de Cristal tem um disco branco atrás do floco do cajado, talvez resto do recorte [unverified].

## Riscos abertos

- Nunca use o `monstrora` como `origin`: o companions sync envia trabalho não commitado ao `origin`.
- Música na web sem teste em iOS/Safari [unverified].
- Sem emulador Android/iOS no host: aceite manual precisa de celular.
- Com a IA ligada, a chave de dev fica no binário até a T7.01.
- Wi-Fi da apresentação (o conteúdo local cobre; levar vídeo de backup).
