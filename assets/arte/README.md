# Arte gerada

> **Summary.** Fundo da tela inicial, logo e ícone do app, gerados no Gemini (app web, 25/11/2026) e tratados localmente. A fonte do ícone em 1024 px fica aqui; os tamanhos de Android, iOS e web saem dela.

| Arquivo | Origem | Tratamento |
|---|---|---|
| `fundo_inicio.jpg` | Gemini, edição do primeiro fundo (768x1376, prompt "vertical 9:16 mobile game title screen background ... magical underground dungeon ... navy #0A1440, indigo #2B3290") com as três iniciais (Geada, Brasinha, Pedregulho) de pé no chão | 130 px do teto cortados para o elenco ficar acima dos botões; JPEG q88 |
| `logo.png` | Gemini, folha de 3 logos sobre branco; o do meio ("MONSTRORA") | recorte + fundo branco removido por flood fill a partir da borda (alpha suave na franja) |
| `icone_app.png` | Gemini, monstro rosa de um olho espiando de um arco | close no rosto (recorte 620 px do original 1024), redimensionado para 1024 |

Os ícones maskable da web usam um recorte mais aberto (840 px) para o rosto caber na zona segura de 80%.
