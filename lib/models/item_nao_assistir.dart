import 'recomendacao.dart';

/// Representa a tabela `nao_assistir` — oposto de "assistido": nunca tem
/// nota, só o motivo de não querer assistir.
class ItemNaoAssistir {
  const ItemNaoAssistir({
    this.id,
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    required this.motivo,
    required this.criadoEm,
  });

  final int? id;
  final TipoConteudo tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;
  final String motivo;
  final DateTime criadoEm;

  factory ItemNaoAssistir.fromJson(Map<String, dynamic> json) {
    return ItemNaoAssistir(
      id: json['id'] as int?,
      tipo: tipoConteudoFromJson(json['tipo'] as String),
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      motivo: json['motivo'] as String,
      criadoEm: DateTime.parse(json['criado_em'] as String),
    );
  }
}
