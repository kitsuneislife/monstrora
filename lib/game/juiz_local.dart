import 'package:masmorra_viva/game/modelos/conteudo.dart';
import 'package:masmorra_viva/game/regras.dart';

const Map<String, String> _mapaAcentos = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

final RegExp _regexSeparador = RegExp(r'[^a-z]+');

/// Ordem de prioridade usada também no desempate de efeitos.
const List<(EfeitoFeitico, List<String>)> _termosPorEfeito = [
  (
    EfeitoFeitico.dano,
    [
      'golpe',
      'ataco',
      'atacar',
      'morde',
      'morder',
      'corta',
      'cortar',
      'soco',
      'socar',
      'bola',
      'raio',
      'lanco',
      'lancar',
      'jogo',
      'jogar',
      'dano',
      'explosao',
      'explodir',
      'flecha',
      'espada',
      'lanca',
      'chute',
      'esmago',
      'esmagar',
      'disparo',
      'atiro',
    ],
  ),
  (
    EfeitoFeitico.cura,
    [
      'curo',
      'curar',
      'cura',
      'ervas',
      'erva',
      'pocao',
      'regenero',
      'regenerar',
      'saro',
      'sarar',
      'vida',
      'recupero',
      'recuperar',
      'bencao',
    ],
  ),
  (
    EfeitoFeitico.escudo,
    [
      'escudo',
      'protejo',
      'proteger',
      'defendo',
      'defender',
      'defesa',
      'barreira',
      'muralha',
      'armadura',
      'bloqueio',
      'bloquear',
    ],
  ),
  (
    EfeitoFeitico.atordoar,
    [
      'atordoo',
      'atordoar',
      'tonto',
      'grito',
      'gritar',
      'assusto',
      'assustar',
      'cegar',
      'cego',
      'ensurdecer',
      'impacto',
      'trovao',
    ],
  ),
  (
    EfeitoFeitico.enfraquecer,
    [
      'enfraqueco',
      'enfraquecer',
      'amaldicoo',
      'amaldicoar',
      'maldicao',
      'veneno',
      'enveneno',
      'envenenar',
      'debilito',
      'debilitar',
      'cansar',
    ],
  ),
  (
    EfeitoFeitico.queimar,
    [
      'queimo',
      'queimar',
      'incendeio',
      'incendiar',
      'chamas',
      'chama',
      'brasa',
      'brasas',
      'arder',
      'incinerar',
    ],
  ),
  (
    EfeitoFeitico.congelar,
    [
      'congelo',
      'congelar',
      'gelo',
      'neve',
      'frio',
      'geada',
      'nevasca',
      'cristalizo',
    ],
  ),
  (
    EfeitoFeitico.fugir,
    [
      'fujo',
      'fugir',
      'corro',
      'correr',
      'correndo',
      'escapo',
      'escapar',
      'fuga',
      'recuo',
      'recuar',
    ],
  ),
];

const List<(Elemento, List<String>)> _termosPorElemento = [
  (
    Elemento.fogo,
    ['fogo', 'chama', 'chamas', 'fogueira', 'brasa', 'brasas', 'lava', 'calor'],
  ),
  (
    Elemento.gelo,
    ['gelo', 'neve', 'frio', 'geada', 'nevasca', 'glacial', 'congelante'],
  ),
  (
    Elemento.raio,
    [
      'raio',
      'raios',
      'trovao',
      'relampago',
      'eletrico',
      'eletrica',
      'choque',
      'faisca',
    ],
  ),
  (
    Elemento.terra,
    ['terra', 'pedra', 'rocha', 'lama', 'areia', 'raiz', 'raizes', 'terremoto'],
  ),
  (
    Elemento.sombra,
    [
      'sombra',
      'sombras',
      'trevas',
      'escuro',
      'escuridao',
      'noite',
      'vazio',
      'maldicao',
    ],
  ),
  (
    Elemento.luz,
    [
      'luz',
      'solar',
      'sol',
      'brilho',
      'estrela',
      'claridade',
      'dourado',
      'sagrado',
    ],
  ),
];

const Map<Elemento, String> _nomesElementos = {
  Elemento.fogo: 'fogo',
  Elemento.gelo: 'gelo',
  Elemento.raio: 'raio',
  Elemento.terra: 'terra',
  Elemento.sombra: 'sombra',
  Elemento.luz: 'luz',
  Elemento.nenhum: '',
};

const Map<EfeitoFeitico, List<String>> _narracoesPorEfeito = {
  EfeitoFeitico.dano: [
    'O golpe acerta em cheio e faz o monstro recuar assustado.',
    'Uma onda de energia rasga o ar e atinge o alvo sem piedade.',
    'O impacto ecoa pela masmorra e arranca lascas da armadura inimiga.',
  ],
  EfeitoFeitico.cura: [
    'Um brilho suave fecha os ferimentos e devolve o fôlego ao grupo.',
    'A energia revitalizante restaura as forças no meio da batalha.',
    'O aroma das ervas envolve você e renova o vigor rapidamente.',
  ],
  EfeitoFeitico.escudo: [
    'Uma barreira sólida se ergue à sua frente, pronta para absorver o choque.',
    'A defesa mágica cristaliza no ar e protege contra o próximo ataque.',
    'Um muro invisível bloqueia a investida com um estalo seco.',
  ],
  EfeitoFeitico.atordoar: [
    'O estrondo deixa o monstro zonzo, vendo estrelas ao redor da cabeça.',
    'O clarão inesperado confunde os sentidos do inimigo por um instante.',
    'O choque faz a criatura cambalear e perder o ritmo do ataque.',
  ],
  EfeitoFeitico.enfraquecer: [
    'Uma névoa pesada envolve o monstro e drena parte de sua força.',
    'A maldição reduz o ímpeto do inimigo, que agora parece bem menor.',
    'Os músculos da criatura tremem diante do efeito debilitante.',
  ],
  EfeitoFeitico.queimar: [
    'Labaredas teimosas grudam no alvo e continuam ardendo aos poucos.',
    'Fagulhas dançam sobre o monstro, deixando um rastro de fumaça.',
    'O calor intenso envolve a criatura e promete queimar por vários turnos.',
  ],
  EfeitoFeitico.congelar: [
    'Uma rajada glacial cobre o alvo de geada e trava seus movimentos.',
    'Cristais de gelo prendem o monstro no lugar por um instante.',
    'O frio cortante atinge o inimigo e o deixa duro como pedra.',
  ],
  EfeitoFeitico.fugir: [
    'Você aproveita a brecha e dispara pelo corredor antes que o alvo reaja.',
    'Com um passo rápido, você desaparece nas sombras da sala vizinha.',
    'A retirada estratégica funciona e tira você da linha de ataque.',
  ],
  EfeitoFeitico.nada: [
    'Sua magia sai como um espirro. O monstro fica confuso, você também.',
    'O universo leu seu pedido com atenção e resolveu ignorar.',
    'Nada acontece, além de um silêncio constrangedor na masmorra.',
  ],
};

/// Julga um comando ou feitiço livre offline por palavras-chave em PT-BR.
///
/// A escolha é determinística, sem uso de `Random`, e respeita os limites
/// de criatividade e potência definidos em [Regras].
Veredito julgarLocal(String texto, {Elemento elementoAtivo = Elemento.nenhum}) {
  final palavras = _extrairPalavras(texto);
  final reconhecidas = <String>{};

  EfeitoFeitico? melhorEfeito;
  var maiorContagemEfeito = 0;

  for (final (efeito, termos) in _termosPorEfeito) {
    var contagem = 0;
    for (final palavra in palavras) {
      if (termos.contains(palavra)) {
        contagem++;
        reconhecidas.add(palavra);
      }
    }
    if (contagem > maiorContagemEfeito) {
      maiorContagemEfeito = contagem;
      melhorEfeito = efeito;
    }
  }

  Elemento? melhorElemento;
  var maiorContagemElemento = 0;

  for (final (elemento, termos) in _termosPorElemento) {
    var contagem = 0;
    for (final palavra in palavras) {
      if (termos.contains(palavra)) {
        contagem++;
        reconhecidas.add(palavra);
      }
    }
    if (contagem > maiorContagemElemento) {
      maiorContagemElemento = contagem;
      melhorElemento = elemento;
    }
  }

  if (reconhecidas.isEmpty) {
    return Veredito(
      interpretacao: 'Magia sem efeito na masmorra',
      efeito: EfeitoFeitico.nada,
      elemento: Elemento.nenhum,
      potencia: Potencia.fraca,
      criatividade: Regras.criatividadeMin,
      narracao: _escolherNarracao(EfeitoFeitico.nada, texto),
    );
  }

  final efeitoFinal = melhorEfeito ?? EfeitoFeitico.dano;
  final elementoFinal =
      melhorElemento ??
      (efeitoFinal == EfeitoFeitico.dano ? elementoAtivo : Elemento.nenhum);

  final variosTermos = reconhecidas.length >= 2;
  final combinaComAtivo =
      elementoFinal != Elemento.nenhum && elementoFinal == elementoAtivo;
  final potencia = switch ((variosTermos, combinaComAtivo)) {
    (true, true) => Potencia.forte,
    (true, false) || (false, true) => Potencia.media,
    (false, false) => Potencia.fraca,
  };

  final criatividade = (1 + reconhecidas.length).clamp(
    Regras.criatividadeMin,
    Regras.criatividadeMax,
  );

  return Veredito(
    interpretacao: _montarInterpretacao(efeitoFinal, elementoFinal),
    efeito: efeitoFinal,
    elemento: elementoFinal,
    potencia: potencia,
    criatividade: criatividade,
    narracao: _escolherNarracao(efeitoFinal, texto),
  );
}

List<String> _extrairPalavras(String texto) {
  final buffer = StringBuffer();
  for (final rune in texto.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_mapaAcentos[ch] ?? ch);
  }
  return buffer
      .toString()
      .split(_regexSeparador)
      .where((p) => p.isNotEmpty)
      .toList();
}

String _montarInterpretacao(EfeitoFeitico efeito, Elemento elemento) {
  final nomeElemento = _nomesElementos[elemento] ?? '';
  final comElemento = nomeElemento.isNotEmpty;

  return switch (efeito) {
    EfeitoFeitico.dano =>
      comElemento ? 'Ataque de $nomeElemento' : 'Golpe direto',
    EfeitoFeitico.cura =>
      comElemento ? 'Cura de $nomeElemento' : 'Cura improvisada',
    EfeitoFeitico.escudo =>
      comElemento ? 'Escudo de $nomeElemento' : 'Escudo improvisado',
    EfeitoFeitico.atordoar =>
      comElemento ? 'Onda atordoante de $nomeElemento' : 'Onda atordoante',
    EfeitoFeitico.enfraquecer =>
      comElemento ? 'Maldição de $nomeElemento' : 'Maldição enfraquecedora',
    EfeitoFeitico.queimar =>
      comElemento ? 'Queimadura de $nomeElemento' : 'Chamas persistentes',
    EfeitoFeitico.congelar =>
      comElemento ? 'Rajada de $nomeElemento' : 'Rajada congelante',
    EfeitoFeitico.fugir => 'Tentativa de fuga',
    EfeitoFeitico.nada => 'Magia sem efeito na masmorra',
  };
}

String _escolherNarracao(EfeitoFeitico efeito, String texto) {
  final opcoes = _narracoesPorEfeito[efeito]!;
  final indice = _hashEstavel(texto) % opcoes.length;
  return opcoes[indice];
}

int _hashEstavel(String texto) {
  var hash = 2166136261;
  for (final unidade in texto.codeUnits) {
    hash ^= unidade;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  return hash;
}
