/// Tipos de notificação (RN-011).
enum TipoNotificacao { recomendacao, comentario, curtida, amizade, grupo }

TipoNotificacao tipoNotificacaoFromJson(String value) {
  return TipoNotificacao.values.firstWhere(
    (t) => t.name == value,
    orElse: () => TipoNotificacao.recomendacao,
  );
}

/// Representa a tabela `notificacoes`.
class Notificacao {
  const Notificacao({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    this.referenciaId,
    required this.texto,
    this.lida = false,
    required this.geradaEm,
  });

  final int id;
  final int usuarioId;
  final TipoNotificacao tipo;
  final int? referenciaId;
  final String texto;
  final bool lida;
  final DateTime geradaEm;

  factory Notificacao.fromJson(Map<String, dynamic> json) {
    return Notificacao(
      id: json['id'] as int,
      usuarioId: json['usuario_id'] as int,
      tipo: tipoNotificacaoFromJson(json['tipo'] as String),
      referenciaId: json['referencia_id'] as int?,
      texto: json['texto'] as String,
      lida: json['lida'] == 1 || json['lida'] == true,
      geradaEm: DateTime.parse(json['gerada_em'] as String),
    );
  }

  Notificacao copyWith({bool? lida}) {
    return Notificacao(
      id: id,
      usuarioId: usuarioId,
      tipo: tipo,
      referenciaId: referenciaId,
      texto: texto,
      lida: lida ?? this.lida,
      geradaEm: geradaEm,
    );
  }
}
