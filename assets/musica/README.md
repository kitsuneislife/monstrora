# Música de fundo

> **Summary.** Cinco faixas instrumentais geradas no Gemini (ferramenta "Criar música", app web, 25/11/2026) com o mesmo estilo: ré dórico, flauta e celesta na melodia, pizzicato e marimba. Cada uma foi cortada e emendada para tocar em loop sem costura. Quem toca e cruza as faixas é `lib/servicos/musica.dart`.

| Arquivo | Tela | Pedido ao Gemini (resumo) |
|---|---|---|
| `menu.m4a` | início, taverna, códex, fim | whimsical cozy fantasy menu music, cute monster adventure, magical cave |
| `exploracao.m4a` | mapa, evento, baú | curious light walking tempo (~100 BPM), adventurous but friendly |
| `fogueira.m4a` | fogueira | calm, warm resting place, harp and strings, no drums (~70 BPM) |
| `batalha.m4a` | combate | energetic battle (~130 BPM) with drums, same leitmotif |
| `chefe.m4a` | combate na sala do chefe | epic, dark boss battle, low brass and timpani |

## Tratamento

O Gemini entrega um mp4 (capa + áudio AAC). Um script local (numpy + ffmpeg):

1. decodifica para 44,1 kHz estéreo e corta o silêncio do começo;
2. corta o final que vai sumindo (nível abaixo de 60% da mediana);
3. cruza os últimos 2,5 s com o começo (potência constante) para o loop não ter emenda;
4. normaliza o volume por RMS (alvo ≈ -18 LUFS) com teto de pico em 0,97;
5. codifica AAC 112 kbps em `.m4a` com `faststart`.

AAC em `.m4a` toca em Android, iOS e na web; por isso não é `.ogg`.
