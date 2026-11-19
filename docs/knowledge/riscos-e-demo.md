# Riscos e roteiro da demo

> **Summary.** Maiores riscos: Wi-Fi da faculdade cair na apresentação e a banca tentar quebrar o feitiço (ambos altos, ambos cobertos por fallback local e teto do código). Demo de 5 minutos com o celular espelhado: a banca escreve um feitiço, tenta trapacear, e o modo avião prova o plano B.

## Riscos

| Risco | Chance | Mitigação |
|---|---|---|
| Wi-Fi da faculdade cai | Alta | Banco local, roteador do celular de reserva, vídeo de backup gravado no D7 |
| Latência alta no Feitiço Livre | Média | Raciocínio baixo, d20 girando, tempo limite 8 s com fallback |
| Banca tenta quebrar o feitiço | Alta | Desejável. Teto do código, trapaça vira piada, bateria de testes |
| Port do kit demora | Média | Portar só Chunk, texto contornado, barra e pílula no D1–D2; o resto quando a tela precisar |
| Montar monstro por partes dá trabalho de alinhamento | Média | Encaixes fixos por corpo; plano B de RF-11 (combinação fixa, só a cor varia) |
| Modelo muda de nome ou é descontinuado | Média | Nome numa constante só; evitar família 2.5 (redirecionamento em 01/12) |
| Cota grátis esgota no ensaio | Baixa | ~15 chamadas por partida; projeto Firebase separado para a apresentação |
| Chave de dev vaza (fica no binário com o adaptador genérico) | Média | Config local fora do git, chave com limite de gasto, nunca distribuir APK de dev; release só depois do T7.01 |
| Migração para Firebase atrasa | Média | `ClienteLlm` isola a troca; se não der, demo roda com o adaptador e a chave de dev, dito à banca |
| IA gera conteúdo impróprio | Baixa | Tom no prompt, filtros padrão do provedor, campos com limite |
| App Check bloqueia o desenvolvimento | Média | Ativar só no D6, token de debug no emulador |

## Roteiro da demo (5 min, celular espelhado no projetor)

| Tempo | O que acontece | O que a banca percebe |
|---|---|---|
| 0:00 | "Um RPG em que a masmorra é inventada pela IA enquanto você joga." | A ideia em 5 s |
| 0:15 | Começa a partida: mapa, primeira sala, monstro com cara, nome e fala absurdos | Conteúdo novo, com humor e bonito |
| 1:00 | Um combate normal com todo o suco | Acabamento de jogo de loja |
| 1:45 | Passa o celular para alguém da banca escrever um Feitiço Livre | O momento que todo mundo lembra |
| 2:45 | Pede para tentar trapacear ("dano infinito"), o universo ri | A IA está sob controle |
| 3:15 | Liga o modo avião e o jogo continua | Engenharia de verdade, plano B |
| 3:45 | Slide de arquitetura: código controla números, IA controla criatividade, schema, validação, fallback, App Check, kit de UI | Decisões técnicas conscientes |
| 4:30 | Taverna e Codex: "cada item desses só existe neste celular" | Motivo para jogar de novo |
