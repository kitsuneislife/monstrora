/// Full-body sprites drawn in Gemini for the fixed bestiary (see
/// `assets/criaturas/README.md`). Monsters outside this set (AI-generated
/// ones) keep the layered Kenney parts.
library;

const _slugs = {
  'brasinha', 'geada', 'pedregulho', //
  'goblin_da_planilha', 'golem_de_pudim', 'morcego_de_oculos',
  'brasinha_teimosa', 'boneco_de_neve_ranzinza', 'enguia_de_tomada',
  'vagalume_vaidoso', 'sapo_de_pantufa', 'sombra_fofoqueira',
  'caranguejo_blindado', 'fantasma_do_wi_fi', 'gelatina_de_menta',
  'diabrete_de_pimenta', 'coruja_da_madrugada', 'cavaleiro_de_papelao',
  'nuvem_de_chuva_acida', 'esqueleto_dancarino', 'lanterna_ambulante',
  'tatu_de_pedregulho', 'pinguim_de_cachecol', //
  'arquimago_do_caos', 'forja_viva_de_brasa', 'geleira_real_de_cristal',
};

const _acentos = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c',
};

/// Asset slug of a monster name: lowercase, accents stripped, every run of
/// other characters turned into one `_`.
String slugCriatura(String nome) {
  final semAcento = nome
      .toLowerCase()
      .split('')
      .map((c) => _acentos[c] ?? c)
      .join();
  return semAcento
      .replaceAll(RegExp('[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

/// Sprite asset for [nome], front view or [costas] (back) view; `null` when
/// the monster has no sprite.
String? spriteCriatura(String nome, {bool costas = false}) {
  final slug = slugCriatura(nome);
  if (!_slugs.contains(slug)) return null;
  return 'assets/criaturas/${slug}_${costas ? 'costas' : 'frente'}.webp';
}
