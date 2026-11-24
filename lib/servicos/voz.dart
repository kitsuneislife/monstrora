import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:masmorra_viva/estado/config_controller.dart';

/// Contrato mínimo de um motor de síntese de voz (TTS) injetável.
abstract interface class MotorTts {
  /// Verifica se o [idioma] está disponível no dispositivo.
  Future<bool> idiomaDisponivel(String idioma);

  /// Define o [idioma] usado nas próximas falas.
  Future<void> definirIdioma(String idioma);

  /// Define o [tom] da voz (1.0 é o padrão).
  Future<void> definirTom(double tom);

  /// Define a [velocidade] de fala (0.5 é próximo da cadência normal).
  Future<void> definirVelocidade(double velocidade);

  /// Inicia a leitura em voz alta do [texto].
  Future<void> falar(String texto);

  /// Interrompe imediatamente qualquer fala em andamento.
  Future<void> parar();
}

class _MotorFlutterTts implements MotorTts {
  FlutterTts? _tts;

  FlutterTts _obterTts() => _tts ??= FlutterTts();

  @override
  Future<bool> idiomaDisponivel(String idioma) async {
    final resultado = await _obterTts().isLanguageAvailable(idioma);
    return resultado == true || resultado == 1;
  }

  @override
  Future<void> definirIdioma(String idioma) => _obterTts().setLanguage(idioma);

  @override
  Future<void> definirTom(double tom) => _obterTts().setPitch(tom);

  @override
  Future<void> definirVelocidade(double velocidade) =>
      _obterTts().setSpeechRate(velocidade);

  @override
  Future<void> falar(String texto) => _obterTts().speak(texto);

  @override
  Future<void> parar() => _obterTts().stop();
}

/// Serviço de leitura em voz alta das falas do chefe em `pt-BR`.
class Voz {
  /// Cria o serviço de voz com consulta dinâmica de habilitação e [motor] opcional.
  Voz({required this.estaHabilitada, MotorTts? motor})
    : _motor = motor ?? _MotorFlutterTts();

  /// Idioma padrão usado para as falas do chefe.
  static const String idiomaPadrao = 'pt-BR';

  /// Tom mais grave para caracterizar a voz do chefe.
  static const double tomPadrao = 0.82;

  /// Velocidade ligeiramente reduzida para melhorar a clareza.
  static const double velocidadePadrao = 0.45;

  /// Consulta se a leitura em voz está habilitada nas configurações.
  final bool Function() estaHabilitada;
  final MotorTts _motor;

  bool _inicializado = false;
  bool _disponivel = true;

  Future<bool> _garantirInicializado() async {
    if (!_disponivel) return false;
    if (_inicializado) return true;

    try {
      final disponivel = await _motor.idiomaDisponivel(idiomaPadrao);
      if (!disponivel) {
        _disponivel = false;
        return false;
      }
      await _motor.definirIdioma(idiomaPadrao);
      await _motor.definirTom(tomPadrao);
      await _motor.definirVelocidade(velocidadePadrao);
      _inicializado = true;
      return true;
    } on Object {
      _disponivel = false;
      return false;
    }
  }

  /// Lê [texto] em voz alta se a voz estiver habilitada e `pt-BR` disponível.
  Future<void> falar(String texto) async {
    if (!estaHabilitada()) return;
    final textoLimpo = texto.trim();
    if (textoLimpo.isEmpty) return;

    final pronto = await _garantirInicializado();
    if (!pronto || !estaHabilitada()) return;

    try {
      await _motor.parar();
      await _motor.falar(textoLimpo);
    } on Object {
      _disponivel = false;
    }
  }

  /// Interrompe a fala atual sem propagar falhas de plataforma.
  Future<void> parar() async {
    if (!_disponivel) return;
    try {
      await _motor.parar();
    } on Object {
      _disponivel = false;
    }
  }
}

/// Provider global do serviço de voz do chefe ligado a [configProvider].
final vozProvider = Provider<Voz>(
  (ref) => Voz(estaHabilitada: () => ref.read(configProvider).voz),
);
