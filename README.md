<p align="center">
  <img src="docs/readme/banner.jpg" alt="Monstrora: dome monstros e desça a masmorra" width="100%">
</p>

<p align="center">
  Roguelite de domar monstros, feito em Flutter para Android e web.<br>
  Você escolhe uma criatura, desce 8 andares montando uma equipe e enfrenta um chefe de 3 fases.
</p>

<p align="center">
  <a href="#como-se-joga">Como se joga</a> ·
  <a href="#combate">Combate</a> ·
  <a href="#telas">Telas</a> ·
  <a href="#rodar">Rodar</a> ·
  <a href="#como-é-feito">Como é feito</a>
</p>

## Como se joga

<img src="docs/readme/luta.gif" alt="Brasinha lutando contra o chefe Forja Viva de Brasa" width="300" align="right">

1. **Escolha a inicial.** Brasinha, Geada ou Pedregulho.
2. **Trace o caminho.** O mapa mostra as salas dos 8 andares, e você decide por onde descer.
3. **Lute e dome.** Ferir um monstro aumenta a chance de a isca funcionar. Domado, ele entra na equipe, que leva até 3 criaturas.
4. **Suba de nível.** No nível 3 a criatura aprende o golpe forte. No nível 4 ela evolui e ganha um título no nome.
5. **Derrube o chefe.** No andar 8 ele troca de elemento a cada fase.

A descida acaba quando a equipe inteira desmaia. O ouro vai para a Taverna, que deixa a próxima tentativa mais forte, e o Bestiário guarda quem você já domou.

## Combate

O inimigo avisa o que vai fazer no próximo turno: atacar, carregar um golpe, defender ou se curar. Do seu lado dá para golpear, defender, trocar de criatura, usar um item ou jogar uma isca.

**Elementos.** Fogo vence gelo, gelo vence terra, terra vence raio e raio vence fogo. Luz e sombra são fortes uma contra a outra, e golpes neutros não têm vantagem. Vantagem multiplica o dano por 1,5; desvantagem, por 0,5.

**Golpes.** Toda criatura tem a Investida (neutra) e um golpe do próprio elemento. O golpe forte, do nível 3 em diante, precisa de 3 turnos de recarga.

**Domar.** Cada tentativa gasta uma isca. A chance parte de 10% e cresce conforme o monstro perde vida. Atordoado fica mais fácil, elite fica mais difícil e chefe não se doma. Se a isca falhar, o monstro age.

**Traços.** Alguns monstros chegam com uma regra própria: Blindado, Espinhoso, Regenera, Furioso ou Oportunista.

<br clear="right">

## As iniciais

<table align="center">
  <tr>
    <td align="center" width="260"><img src="assets/criaturas/brasinha_frente.webp" alt="Brasinha" height="170"></td>
    <td align="center" width="260"><img src="assets/criaturas/geada_frente.webp" alt="Geada" height="170"></td>
    <td align="center" width="260"><img src="assets/criaturas/pedregulho_frente.webp" alt="Pedregulho" height="170"></td>
  </tr>
  <tr>
    <td align="center"><b>Brasinha</b><br>Fogo<br>Golpes que queimam</td>
    <td align="center"><b>Geada</b><br>Gelo<br>Golpes que atordoam</td>
    <td align="center"><b>Pedregulho</b><br>Terra<br>Golpes que enfraquecem</td>
  </tr>
</table>

## Telas

<table align="center">
  <tr>
    <td align="center"><img src="docs/readme/inicio.webp" alt="Tela inicial" width="210"><br>Início</td>
    <td align="center"><img src="docs/readme/inicial.webp" alt="Escolha da criatura inicial" width="210"><br>Escolha da inicial</td>
    <td align="center"><img src="docs/readme/mapa.webp" alt="Mapa da masmorra" width="210"><br>Mapa</td>
    <td align="center"><img src="docs/readme/luta.webp" alt="Combate contra o Morcego de Óculos" width="210"><br>Combate</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/readme/chefe.webp" alt="Chefe Arquimago do Caos" width="210"><br>Chefe</td>
    <td align="center"><img src="docs/readme/recompensa.webp" alt="Item encontrado depois da vitória" width="210"><br>Recompensa</td>
    <td align="center"><img src="docs/readme/taverna.webp" alt="Árvore de melhorias da Taverna" width="210"><br>Taverna</td>
    <td align="center"><img src="docs/readme/bestiario.webp" alt="Bestiário" width="210"><br>Bestiário</td>
  </tr>
</table>

## A masmorra

| | Sala | O que acontece |
|:---:|---|---|
| <img src="assets/icones/combate.webp" alt="" width="36"> | Luta | Um monstro, ouro, experiência e às vezes um item |
| <img src="assets/icones/atacar.webp" alt="" width="36"> | Elite | Inimigo mais duro, a partir do andar 3, com o dobro de ouro e uma isca |
| <img src="assets/icones/evento.webp" alt="" width="36"> | Evento | Uma escolha com consequência, entre 15 situações |
| <img src="assets/icones/bau.webp" alt="" width="36"> | Baú | Um item raro, épico ou lendário |
| <img src="assets/icones/fogueira.webp" alt="" width="36"> | Fogueira | A equipe descansa e recupera vida |
| <img src="assets/icones/chefe.webp" alt="" width="36"> | Chefe | Três fases no fundo da masmorra |

São 26 criaturas fixas, cada uma com sprite de frente e de costas: 3 iniciais, 20 monstros e 3 chefes.

<p align="center">
  <img src="assets/criaturas/arquimago_do_caos_frente.webp" alt="Arquimago do Caos" height="210">
  <img src="assets/criaturas/forja_viva_de_brasa_frente.webp" alt="Forja Viva de Brasa" height="210">
  <img src="assets/criaturas/geleira_real_de_cristal_frente.webp" alt="Geleira Real de Cristal" height="210">
  <br>
  <sub>Os três chefes: Arquimago do Caos, Forja Viva de Brasa e Geleira Real de Cristal</sub>
</p>

## Entre uma descida e outra

* **Taverna:** o ouro compra melhorias permanentes em três ramos, Vigor, Garra e Domador.
* **Bestiário:** registra as criaturas vistas e domadas. Os marcos de 3, 6, 10 e 15 espécies domadas pagam ouro.
* **Salvamento:** a descida em andamento fica guardada no aparelho, e o botão "Continuar descida" retoma de onde parou.

## Rodar

Precisa do Flutter 3.50 ou mais novo (Dart 3.14). Não precisa de chave de API nem de servidor: o conteúdo do jogo vem em `assets/fallback.json`.

```bash
flutter pub get
```

No navegador:

```bash
flutter run -d chrome
```

APK para Android:

```bash
flutter build apk --release
```

Verificação do projeto (formato, análise, testes e guardas de arquitetura):

```bash
bash tool/check.sh
```

## Como é feito

| Pasta | Papel |
|---|---|
| `lib/game/` | Regras em Dart puro, sem Flutter. Todo número de balanceamento está em `regras.dart` |
| `lib/estado/` | Controllers Riverpod que ligam as regras às telas |
| `lib/ui/` | Telas e kit de componentes |
| `lib/app/` | Rotas, tema gerado e tempos de animação |
| `lib/ia/` | Fonte de conteúdo: local, ou um LLM com API compatível com a da OpenAI, validado antes de chegar à tela |
| `lib/dados/`, `lib/servicos/` | Salvamento, música e efeitos |
| [`tool/`](tool/README.md) | Verificação, geração de tema e arte, simulador de balanceamento |

Pacotes principais: `flutter_riverpod`, `flutter_animate`, `audioplayers` e `shared_preferences`.

O balanceamento passa por um simulador com bots (`tool/simulacao/`). Na [medição de 24/11/2026](docs/log/2026-11-24-balanco-f8g.md), o bot que joga com estratégia venceu 22% das primeiras descidas, e o que aperta qualquer botão não venceu nenhuma.

O projeto também tem um modo de feitiço escrito à mão pelo jogador e julgado por IA. Ele está desligado nesta versão, com o código mantido.

A documentação começa em [docs/index.md](docs/index.md).

## Créditos

| Material | Origem |
|---|---|
| Criaturas, ícones, logo, fundo e as 5 músicas | Gerados no Gemini ([criaturas](assets/criaturas/README.md), [ícones](assets/icones/README.md), [arte](assets/arte/README.md), [música](assets/musica/README.md)) |
| Partes dos monstros gerados por IA | [Kenney](https://www.kenney.nl), Monster Builder Pack (CC0) |
| Efeitos sonoros | [Kenney](https://www.kenney.nl), Interface Sounds e RPG Audio (CC0) |
| Fontes | Fredoka e Figtree ([OFL 1.1](assets/fonts/OFL.txt)) |

O banner é montado a partir dos próprios assets: `uv run --with playwright python tool/readme/banner.py` (usa o Chrome instalado).
