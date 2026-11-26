# Gerar arte e música no Gemini pelo navegador

> **Summary.** Como o agente gera imagem e música no app web do Gemini (gemini.google.com, conta do Kit, cota da assinatura) pelo navegador embutido e puxa os arquivos para o disco. Foi o fluxo usado em 25/11/2026 para a arte e as 5 faixas ([arte](../../assets/arte/README.md), [música](../../assets/musica/README.md)). Scripts em [tool/gemini/](../../tool/gemini/).

## Por que o navegador

- A assinatura (Google AI Pro) não dá acesso à API; imagem e vídeo pela API são pagos à parte [inferred].
- O gerador de imagem do Antigravity (subagente `image-generator`, `gemini-3.1-flash-image`) deu 503 "no capacity" no teste de 25/11 [measured]. Fica como plano B.

## Fluxo

1. Abra `https://gemini.google.com/app` no navegador embutido (a sessão já está logada).
2. **Imagem:** peça em inglês, com formato e paleta explícitos (ex.: "vertical 9:16 mobile game title screen background ..., navy #0A1440, indigo #2B3290"). Para editar, peça na mesma conversa.
3. **Música:** ative "Criar música" no menu "+" antes de cada pedido (o chip às vezes some depois de uma faixa). Use prompts curtos de estilo e clima: um prompt técnico demais fez o Gemini responder com partitura em texto [measured]. A faixa sai como `<video>` (mp4 com capa + AAC) e leva de segundos a alguns minutos.
4. Espere o resultado por JS, sem screenshots, com um laço que sai quando aparece a mídia ou o texto "went wrong":
   ```js
   for(let i=0;i<40;i++){const v=[...document.querySelectorAll('video')].filter(x=>x.currentSrc||x.src); if(v.length>=N || /went wrong/.test(document.body.innerText.slice(-400))) break; await new Promise(r=>setTimeout(r,1000));}
   ```
5. Puxe o arquivo para o disco (abaixo), trate e registre o prompt no README da pasta do asset.

## Tirar o arquivo do navegador

O botão de download do Gemini não salva arquivo no painel embutido, `fetch` para localhost é bloqueado e `window.open` de uma página local quebrou a aba [measured]. O que funciona é navegar a aba até o receptor local com os dados no hash da URL:

1. `python3 -I tool/gemini/recv.py <pasta-de-saída>` (em segundo plano, porta 8799). Cada `GET /?n=<nome>#<base64>` vira o arquivo `<nome>`.
2. **Imagem** (cabe numa URL): desenhe a `<img>` num canvas e navegue:
   ```js
   const im=[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>300).at(-1); const c=document.createElement('canvas'); c.width=im.naturalWidth; c.height=im.naturalHeight; c.getContext('2d').drawImage(im,0,0); const d=c.toDataURL('image/png').split(',')[1]; setTimeout(()=>{location.href='http://127.0.0.1:8799/?n=nome.b64#'+d},50); d.length
   ```
   Depois `base64 -d -i nome.b64 -o nome.png`.
3. **Música** (~9,5 MB, passa do limite de URL): baixe com `fetch(v.currentSrc,{credentials:'include'})`, guarde o blob no IndexedDB do próprio Gemini (banco `kitdl`, store `f`, chave = nome da faixa) para sobreviver às navegações, e envie em pedaços de 1,4 MB: para cada pedaço `i`, navegue para o Gemini, leia o blob, `b.slice(i*1400000,(i+1)*1400000)` em base64 e navegue para `?n=<faixa>.<i>.b64`. O `browser_batch` aceita no máximo 25 ações, então vai uma faixa por batch (3 ações por pedaço).
4. Remonte e confira o tamanho em bytes contra `blob.size`:
   ```sh
   for i in $(seq 0 6); do base64 -d -i menu.$i.b64; done > menu.mp4
   ```
5. Música: `python3 -I tool/gemini/loop.py menu.mp4 assets/musica/menu.m4a` (corta silêncio e o final, crossfade de 2,5 s, ~-18 LUFS, AAC 112 kbps). Precisa de numpy e ffmpeg.
6. Pare o `recv.py` no fim.

## Mandar uma imagem de referência para o Gemini

O painel não tem upload de arquivo, e `cmd+v`, `navigator.clipboard.read()` e iframe de localhost falham no Gemini [measured, 25/11]. O que funciona é levar os bytes pelo hash de uma URL do próprio domínio do Gemini:

1. Sirva a pasta da imagem em `127.0.0.1:8798` com uma página `hop.html` que faz `fetch` da imagem, converte para base64 e navega para `https://gemini.google.com/robots.txt#<nome>|<base64>`.
2. Já em `robots.txt` (mesma origem do app), decodifique o hash e guarde o `Blob` no IndexedDB (`kitdl`, store `f`). Espere a navegação terminar antes de rodar o JS.
3. Navegue para `/app`, leia o blob e dispare um `ClipboardEvent('paste')` com um `DataTransfer` contendo o `File` em `rich-textarea .ql-editor`. Confira por screenshot que a miniatura entrou; às vezes precisa repetir.

Prompt: com a imagem anexada e "SAME visual style", o Gemini só retraça o rascunho. Diga que a imagem é apenas a lista do que desenhar e as cores, que os desenhos são rascunhos e que ele não deve copiá-los, e descreva o estilo desejado (folhas de ícones, 25/11) [measured].

## A testar para otimizar [unverified]

- **Claude in Chrome**: no Chrome real o botão de download do Gemini deve salvar direto em `~/Downloads`, o que eliminaria o receptor e os pedaços. É o primeiro teste da próxima vez.
- Pedaços maiores (o Chrome aceita URLs de ~2 MB) reduziriam o número de idas e voltas.
