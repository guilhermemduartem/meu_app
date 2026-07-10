/// Episódio de `GET /tv/:id/season/:n`.
///
/// O backend (`server/src/tmdb.js#tvSeason`) retorna
/// `{numero, titulo, sinopse, poster_url, data_lancamento}` por episódio
/// (sem `duracao`) — os nomes de campo abaixo foram ajustados para bater
/// com essa resposta real (o stub original usava `still_url`/`data_exibicao`).
class Episodio {
  const Episodio({
    required this.numero,
    required this.titulo,
    this.sinopse,
    this.duracao,
    this.stillUrl,
    this.dataExibicao,
    this.notaMedia,
  });

  final int numero;
  final String titulo;
  final String? sinopse;
  final int? duracao;
  final String? stillUrl;
  final DateTime? dataExibicao;
  final double? notaMedia;

  factory Episodio.fromJson(Map<String, dynamic> json) {
    return Episodio(
      numero: json['numero'] as int,
      titulo: json['titulo'] as String,
      sinopse: json['sinopse'] as String?,
      duracao: json['duracao'] as int?,
      stillUrl: (json['poster_url'] ?? json['still_url']) as String?,
      dataExibicao: (json['data_lancamento'] ?? json['data_exibicao']) != null
          ? DateTime.tryParse(
              (json['data_lancamento'] ?? json['data_exibicao']) as String,
            )
          : null,
      notaMedia: (json['nota_media'] as num?)?.toDouble(),
    );
  }
}
