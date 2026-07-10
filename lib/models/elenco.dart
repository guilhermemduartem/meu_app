/// Item de elenco ou equipe técnica, compartilhado por `/movie/:id` e
/// `/tv/:id`. Para equipe técnica, `personagem` traz o cargo (ex.
/// "Director").
class Elenco {
  const Elenco({this.id, required this.nome, this.personagem, this.fotoUrl});

  /// tmdb person id — nulo apenas se o TMDB não informar.
  final int? id;
  final String nome;
  final String? personagem;
  final String? fotoUrl;

  factory Elenco.fromJson(Map<String, dynamic> json) {
    return Elenco(
      id: json['id'] as int?,
      nome: json['nome'] as String,
      personagem: json['personagem'] as String?,
      fotoUrl: json['foto_url'] as String?,
    );
  }
}
