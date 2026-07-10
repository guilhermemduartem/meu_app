/// Item de `filmografia[]` em `GET /person/:id`: título + função
/// desempenhada (ator, diretor, roteirista etc.).
class CreditoFilmografia {
  const CreditoFilmografia({
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.ano,
    this.posterUrl,
    this.funcao,
  });

  /// `filme` ou `serie`.
  final String tipo;
  final int tmdbId;
  final String titulo;
  final int? ano;
  final String? posterUrl;
  final String? funcao;

  factory CreditoFilmografia.fromJson(Map<String, dynamic> json) {
    return CreditoFilmografia(
      tipo: json['tipo'] as String,
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      ano: json['ano'] as int?,
      posterUrl: json['poster_url'] as String?,
      funcao: json['funcao'] as String?,
    );
  }
}

/// Resposta de `GET /person/:id`.
class PessoaDetalhes {
  const PessoaDetalhes({
    required this.id,
    required this.nome,
    this.biografia,
    this.fotoUrl,
    this.nascimento,
    this.filmografia = const [],
  });

  final int id;
  final String nome;
  final String? biografia;
  final String? fotoUrl;
  final String? nascimento;
  final List<CreditoFilmografia> filmografia;

  factory PessoaDetalhes.fromJson(Map<String, dynamic> json) {
    return PessoaDetalhes(
      id: json['id'] as int,
      nome: json['nome'] as String,
      biografia: json['biografia'] as String?,
      fotoUrl: json['foto_url'] as String?,
      nascimento: json['nascimento'] as String?,
      filmografia: (json['filmografia'] as List?)
              ?.map((c) => CreditoFilmografia.fromJson(c as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
