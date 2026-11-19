import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:masmorra_viva/app/tema.dart';
import 'package:masmorra_viva/ui/kit/barra_status.dart';
import 'package:masmorra_viva/ui/kit/chunk.dart';
import 'package:masmorra_viva/ui/kit/fita.dart';
import 'package:masmorra_viva/ui/kit/fundo_masmorra.dart';
import 'package:masmorra_viva/ui/kit/icone.dart';
import 'package:masmorra_viva/ui/kit/item_card.dart';
import 'package:masmorra_viva/ui/kit/painel.dart';
import 'package:masmorra_viva/ui/kit/pilula_moeda.dart';
import 'package:masmorra_viva/ui/kit/selo.dart';
import 'package:masmorra_viva/ui/kit/texto_contornado.dart';
import 'package:masmorra_viva/ui/kit/toast.dart';

typedef _MatizVitrine = ({String rotulo, Matiz matiz});

typedef _ItemVitrine = ({
  String nome,
  Raridade raridade,
  String slot,
  String bonus,
  String? efeito,
  String descricao,
  NomeIcone icone,
});

/// Tela de depuração que exibe todos os componentes do kit visual Stud UI.
class VitrineKit extends StatefulWidget {
  /// Cria a vitrine interativa de componentes do kit visual.
  const VitrineKit({super.key});

  /// Chave do botão que soma 10 moedas na pílula de ouro.
  static const Key chaveSomarOuro = Key('vitrine-somar-ouro');

  /// Chave do botão que dispara o toast de demonstração.
  static const Key chaveTestarToast = Key('vitrine-testar-toast');

  /// Chave do botão que aplica dano na barra de vida do herói.
  static const Key chaveDanoHeroi = Key('vitrine-dano-heroi');

  /// Chave do botão que cura a barra de vida do herói.
  static const Key chaveCurarHeroi = Key('vitrine-curar-heroi');

  @override
  State<VitrineKit> createState() => _VitrineKitState();
}

class _VitrineKitState extends State<VitrineKit> {
  static const int _vidaMaxHeroi = 30;
  static const int _vidaMaxChefe = 120;
  static const double _larguraMaxima = 680;

  static const List<_MatizVitrine> _matizesChunk = [
    (rotulo: 'Céu', matiz: Matizes.sky),
    (rotulo: 'Verde', matiz: Matizes.green),
    (rotulo: 'Vermelho', matiz: Matizes.red),
    (rotulo: 'Ouro', matiz: Matizes.gold),
    (rotulo: 'Roxo', matiz: Matizes.purple),
    (rotulo: 'Rosa', matiz: Matizes.pink),
    (rotulo: 'Laranja', matiz: Matizes.orange),
    (rotulo: 'Marinho', matiz: Matizes.navy),
    (rotulo: 'Nuvem', matiz: Matizes.cloud),
  ];

  static const List<_ItemVitrine> _itensExemplo = [
    (
      nome: 'Adaga enferrujada',
      raridade: Raridade.comum,
      slot: 'Arma',
      bonus: '+2 ATQ',
      efeito: null,
      descricao: 'Lâmina simples encontrada na entrada da masmorra.',
      icone: NomeIcone.adaga,
    ),
    (
      nome: 'Escudo de carvalho',
      raridade: Raridade.incomum,
      slot: 'Armadura',
      bonus: '+3 DEF',
      efeito: null,
      descricao: 'Madeira reforçada com rebites de ferro batido.',
      icone: NomeIcone.escudo,
    ),
    (
      nome: 'Cajado da centelha',
      raridade: Raridade.raro,
      slot: 'Arma',
      bonus: '+5 ATQ',
      efeito: 'Queimar',
      descricao: 'Canaliza fagulhas arcanas em cada ataque.',
      icone: NomeIcone.cajado,
    ),
    (
      nome: 'Manto das sombras',
      raridade: Raridade.epico,
      slot: 'Armadura',
      bonus: '+6 DEF',
      efeito: 'Escudo',
      descricao: 'Tecido leve que desvia golpes na penumbra.',
      icone: NomeIcone.capa,
    ),
    (
      nome: 'Coroa solar',
      raridade: Raridade.lendario,
      slot: 'Amuleto',
      bonus: '+8 ATQ',
      efeito: 'Atordoar',
      descricao: 'Relíquia dourada que cega guardiões antigos.',
      icone: NomeIcone.amuleto,
    ),
  ];

  final GlobalKey _chaveMoeda = GlobalKey();
  int _vidaHeroi = 22;
  int _vidaChefe = 84;
  int _ouro = 1280;
  int _indiceSelecionado = 4;

  void _alterarVidaHeroi(int delta) {
    setState(() {
      _vidaHeroi = (_vidaHeroi + delta).clamp(0, _vidaMaxHeroi);
    });
  }

  void _alterarVidaChefe(int novoValor) {
    setState(() {
      _vidaChefe = novoValor.clamp(0, _vidaMaxChefe);
    });
  }

  void _somarOuro() {
    setState(() {
      _ouro += 10;
    });
  }

  @override
  Widget build(BuildContext context) {
    final podeVoltar = Navigator.maybeOf(context)?.canPop() ?? false;

    return FundoMasmorra(
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: Fontes.texto,
          fontSize: 15,
          color: CoresJogo.branco,
          decoration: TextDecoration.none,
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Espaco.s4),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _larguraMaxima),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _cabecalho(context, podeVoltar),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Botões Chunk'),
                      const SizedBox(height: Espaco.s3),
                      _secaoChunks(context),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Texto contornado'),
                      const SizedBox(height: Espaco.s3),
                      _secaoTextoContornado(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Painel sobre fundo noturno'),
                      const SizedBox(height: Espaco.s3),
                      _secaoPainel(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Barras de vida e marcas de chefe'),
                      const SizedBox(height: Espaco.s3),
                      _secaoBarras(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Moedas'),
                      const SizedBox(height: Espaco.s3),
                      _secaoMoedas(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Fita, selos e toast'),
                      const SizedBox(height: Espaco.s3),
                      _secaoFitaSeloToast(context),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Cartões de item (completo)'),
                      const SizedBox(height: Espaco.s3),
                      _secaoItensCompletos(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Cartões de item (compacto)'),
                      const SizedBox(height: Espaco.s3),
                      _secaoItensCompactos(),
                      const SizedBox(height: Espaco.s6),
                      _tituloSecao('Ícones SVG (28)'),
                      const SizedBox(height: Espaco.s3),
                      _secaoIcones(),
                      const SizedBox(height: Espaco.s6),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecalho(BuildContext context, bool podeVoltar) {
    return Row(
      children: [
        if (podeVoltar) ...[
          Chunk(
            matiz: Matizes.navy,
            semantica: 'Voltar',
            onTap: () => Navigator.of(context).pop(),
            child: TextoContornado(
              'Voltar',
              contorno: Matizes.navy.edge,
              tamanho: 15,
            ),
          ),
          const SizedBox(width: Espaco.s3),
        ],
        Expanded(
          child: TextoContornado(
            'Vitrine do kit visual',
            contorno: CoresJogo.tinta,
            tamanho: 24,
          ),
        ),
      ],
    );
  }

  Widget _tituloSecao(String titulo) {
    return TextoContornado(titulo, contorno: CoresJogo.tinta, tamanho: 18);
  }

  Widget _secaoChunks(BuildContext context) {
    return Wrap(
      spacing: Espaco.s3,
      runSpacing: Espaco.s3,
      children: [
        for (final entrada in _matizesChunk)
          Chunk(
            matiz: entrada.matiz,
            onTap: () => mostrarToast(
              context,
              'Botão ${entrada.rotulo.toLowerCase()} acionado.',
              matiz: entrada.matiz,
            ),
            child: TextoContornado(
              entrada.rotulo,
              contorno: entrada.matiz.edge,
              tamanho: 15,
            ),
          ),
        Chunk(
          matiz: Matizes.red,
          habilitado: false,
          onTap: () {},
          child: TextoContornado(
            'Desabilitado',
            contorno: Matizes.desabilitado.edge,
            tamanho: 15,
          ),
        ),
      ],
    );
  }

  Widget _secaoTextoContornado() {
    return Container(
      padding: const EdgeInsets.all(Espaco.s4),
      decoration: BoxDecoration(
        color: Matizes.sky.base,
        borderRadius: BorderRadius.circular(Raios.md),
        border: Border.all(color: Matizes.sky.edge, width: Contornos.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextoContornado(
            'Masmorra Viva',
            contorno: Matizes.sky.edge,
            tamanho: 28,
          ),
          const SizedBox(height: Espaco.s1),
          TextoContornado(
            'Texto contornado em Fredoka sobre fundo azul.',
            contorno: Matizes.sky.edge,
            tamanho: 16,
          ),
        ],
      ),
    );
  }

  Widget _secaoPainel() {
    return const Painel(
      titulo: 'Diário da masmorra',
      matizTitulo: Matizes.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Painel em papel branco com cabeçalho colorido sobre o fundo noturno.',
          ),
          SizedBox(height: Espaco.s2),
          Text('Texto padrão em cor tinta, sem usar preto puro.'),
        ],
      ),
    );
  }

  Widget _secaoBarras() {
    return Painel(
      titulo: 'Combate',
      matizTitulo: Matizes.red,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Herói'),
          const SizedBox(height: Espaco.s2),
          BarraStatus(
            valor: _vidaHeroi,
            maximo: _vidaMaxHeroi,
            matiz: Matizes.green,
            rotulo: 'Vida do herói',
          ),
          const SizedBox(height: Espaco.s3),
          Wrap(
            spacing: Espaco.s3,
            runSpacing: Espaco.s2,
            children: [
              Chunk(
                key: VitrineKit.chaveDanoHeroi,
                matiz: Matizes.red,
                onTap: () => _alterarVidaHeroi(-5),
                child: TextoContornado(
                  'Dano (-5)',
                  contorno: Matizes.red.edge,
                  tamanho: 15,
                ),
              ),
              Chunk(
                key: VitrineKit.chaveCurarHeroi,
                matiz: Matizes.green,
                onTap: () => _alterarVidaHeroi(5),
                child: TextoContornado(
                  'Curar (+5)',
                  contorno: Matizes.green.edge,
                  tamanho: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: Espaco.s4),
          const Text('Chefe (marcas em 60% e 25%)'),
          const SizedBox(height: Espaco.s2),
          BarraStatus(
            valor: _vidaChefe,
            maximo: _vidaMaxChefe,
            matiz: Matizes.red,
            rotulo: 'Vida do chefe',
            marcas: const [0.6, 0.25],
          ),
          const SizedBox(height: Espaco.s3),
          Wrap(
            spacing: Espaco.s3,
            runSpacing: Espaco.s2,
            children: [
              Chunk(
                matiz: Matizes.orange,
                onTap: () => _alterarVidaChefe(math.max(0, _vidaChefe - 20)),
                child: TextoContornado(
                  'Dano no chefe (-20)',
                  contorno: Matizes.orange.edge,
                  tamanho: 15,
                ),
              ),
              Chunk(
                matiz: Matizes.sky,
                onTap: () => _alterarVidaChefe(_vidaMaxChefe),
                child: TextoContornado(
                  'Restaurar chefe',
                  contorno: Matizes.sky.edge,
                  tamanho: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _secaoMoedas() {
    return Wrap(
      spacing: Espaco.s3,
      runSpacing: Espaco.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PilulaMoeda(valor: _ouro, chaveAlvo: _chaveMoeda),
        Chunk(
          key: VitrineKit.chaveSomarOuro,
          matiz: Matizes.gold,
          onTap: _somarOuro,
          child: TextoContornado(
            'Somar 10',
            contorno: Matizes.gold.edge,
            tamanho: 15,
          ),
        ),
      ],
    );
  }

  Widget _secaoFitaSeloToast(BuildContext context) {
    return Wrap(
      spacing: Espaco.s3,
      runSpacing: Espaco.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Fita('Lendário', matiz: Matizes.gold),
        const Selo('fraca a fogo', matiz: Matizes.orange),
        const Selo('atordoar', matiz: Matizes.purple),
        Chunk(
          key: VitrineKit.chaveTestarToast,
          matiz: Matizes.sky,
          onTap: () => mostrarToast(
            context,
            'Aviso exibido com sucesso.',
            matiz: Matizes.green,
          ),
          child: TextoContornado(
            'Testar toast',
            contorno: Matizes.sky.edge,
            tamanho: 15,
          ),
        ),
      ],
    );
  }

  Widget _secaoItensCompletos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _itensExemplo.length; i++) ...[
          if (i > 0) const SizedBox(height: Espaco.s3),
          ItemCard(
            nome: _itensExemplo[i].nome,
            raridade: _itensExemplo[i].raridade,
            slot: _itensExemplo[i].slot,
            bonus: _itensExemplo[i].bonus,
            efeito: _itensExemplo[i].efeito,
            descricao: _itensExemplo[i].descricao,
            icone: _itensExemplo[i].icone,
          ),
        ],
      ],
    );
  }

  Widget _secaoItensCompactos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _itensExemplo.length; i++) ...[
          if (i > 0) const SizedBox(height: Espaco.s2),
          ItemCard(
            nome: _itensExemplo[i].nome,
            raridade: _itensExemplo[i].raridade,
            slot: _itensExemplo[i].slot,
            bonus: _itensExemplo[i].bonus,
            efeito: _itensExemplo[i].efeito,
            descricao: _itensExemplo[i].descricao,
            icone: _itensExemplo[i].icone,
            compacto: true,
            selecionado: _indiceSelecionado == i,
            onTap: () => setState(() => _indiceSelecionado = i),
          ),
        ],
      ],
    );
  }

  Widget _secaoIcones() {
    return Painel(
      titulo: 'Ícones do kit',
      matizTitulo: Matizes.navy,
      child: Wrap(
        spacing: Espaco.s3,
        runSpacing: Espaco.s3,
        children: [
          for (final nome in NomeIcone.values)
            Container(
              width: 74,
              padding: const EdgeInsets.symmetric(
                horizontal: Espaco.s1,
                vertical: Espaco.s2,
              ),
              decoration: BoxDecoration(
                color: Papel.paper2,
                borderRadius: BorderRadius.circular(Raios.sm),
                border: Border.all(color: Papel.paper4, width: Contornos.sm),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icone(nome, tamanho: 32, semantica: nome.name),
                  const SizedBox(height: Espaco.s1),
                  Text(
                    nome.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: Papel.tinta2),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
