import 'usuario.dart';

/// Tipos de conteúdo recomendável (RN-005).
enum TipoConteudo { filme, serie, episodio, video }

TipoConteudo tipoConteudoFromJson(String value) {
  return TipoConteudo.values.firstWhere(
    (t) => t.name == value,
    orElse: () => TipoConteudo.filme,
  );
}

String tipoConteudoToJson(TipoConteudo tipo) => tipo.name;

/// Destinatário de uma recomendação: um amigo OU um grupo (nunca ambos).
class RecomendacaoDestino {
  const RecomendacaoDestino({this.id, required this.nome, this.tipo = 'usuario'});

  /// `usuario` ou `grupo`.
  final String tipo;

  /// O feed do backend envia apenas `{tipo, nome}`, sem id.
  final int? id;
  final String nome;

  factory RecomendacaoDestino.fromJson(Map<String, dynamic> json) {
    return RecomendacaoDestino(
      tipo: json['tipo'] as String? ?? 'usuario',
      id: json['id'] as int?,
      nome: json['nome'] as String? ?? '',
    );
  }
}

/// Um destinatário que já visualizou a recomendação (`GET
/// /recommendations/:id`).
class VisualizacaoInfo {
  const VisualizacaoInfo({required this.usuario, required this.visualizadoEm});

  final Usuario usuario;
  final DateTime visualizadoEm;

  factory VisualizacaoInfo.fromJson(Map<String, dynamic> json) {
    return VisualizacaoInfo(
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      visualizadoEm: DateTime.parse(json['visualizado_em'] as String),
    );
  }
}

/// Avaliação de um destinatário que já assistiu ao item recomendado —
/// nota + texto da avaliação, distinto dos comentários (`GET
/// /recommendations/:id` e contexto de grupo de `GET /movie|tv/:id`).
class AvaliacaoInfo {
  const AvaliacaoInfo({
    required this.usuario,
    this.nota,
    this.texto,
    required this.assistidoEm,
  });

  final Usuario usuario;
  final int? nota;
  final String? texto;
  final DateTime assistidoEm;

  factory AvaliacaoInfo.fromJson(Map<String, dynamic> json) {
    return AvaliacaoInfo(
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      nota: json['nota'] as int?,
      texto: json['texto'] as String?,
      assistidoEm: DateTime.parse(json['assistido_em'] as String),
    );
  }
}

/// Representa a tabela `recomendacoes`, já enriquecida pelo feed
/// (`remetente`, `destino`, contadores e `curtiu_eu`). `vistoPor` e
/// `avaliacoes` só vêm preenchidos por `GET /recommendations/:id`.
class Recomendacao {
  const Recomendacao({
    required this.id,
    required this.remetenteId,
    this.destinatarioUsuarioId,
    this.destinatarioGrupoId,
    required this.tipo,
    required this.tmdbId,
    required this.titulo,
    this.posterUrl,
    this.notaMedia,
    this.mensagem,
    required this.enviadoEm,
    this.remetente,
    this.destino,
    this.curtidasCount = 0,
    this.comentariosCount = 0,
    this.curtiuEu = false,
    this.vistoPor = const [],
    this.avaliacoes = const [],
    this.assistidoPeloDestino = false,
  });

  final int id;
  final int remetenteId;
  final int? destinatarioUsuarioId;
  final int? destinatarioGrupoId;
  final TipoConteudo tipo;
  final int tmdbId;
  final String titulo;
  final String? posterUrl;

  /// Nota do TMDB no momento do envio (denormalizada, igual `titulo`/
  /// `posterUrl` — o feed não depende de uma chamada nova ao TMDB).
  final double? notaMedia;
  final String? mensagem;
  final DateTime enviadoEm;
  final Usuario? remetente;
  final RecomendacaoDestino? destino;
  final int curtidasCount;
  final int comentariosCount;
  final bool curtiuEu;
  final List<VisualizacaoInfo> vistoPor;
  final List<AvaliacaoInfo> avaliacoes;

  /// `true` se o destinatário (o único amigo, ou algum membro do grupo) já
  /// assistiu ao item — usado pra destacar a aba "Enviadas" no perfil.
  final bool assistidoPeloDestino;

  factory Recomendacao.fromJson(Map<String, dynamic> json) {
    final remetenteJson = json['remetente'] as Map<String, dynamic>?;
    return Recomendacao(
      id: json['id'] as int,
      // No feed o backend omite remetente_id e envia só o objeto remetente.
      remetenteId: (json['remetente_id'] ?? remetenteJson?['id'] ?? 0) as int,
      destinatarioUsuarioId: json['destinatario_usuario_id'] as int?,
      destinatarioGrupoId: json['destinatario_grupo_id'] as int?,
      tipo: tipoConteudoFromJson(json['tipo'] as String),
      tmdbId: json['tmdb_id'] as int,
      titulo: json['titulo'] as String,
      posterUrl: json['poster_url'] as String?,
      notaMedia: (json['nota_media'] as num?)?.toDouble(),
      mensagem: json['mensagem'] as String?,
      enviadoEm: DateTime.parse(json['enviado_em'] as String),
      remetente: json['remetente'] != null
          ? Usuario.fromJson(json['remetente'] as Map<String, dynamic>)
          : null,
      destino: json['destino'] != null
          ? RecomendacaoDestino.fromJson(json['destino'] as Map<String, dynamic>)
          : null,
      curtidasCount: json['curtidas_count'] as int? ?? 0,
      comentariosCount: json['comentarios_count'] as int? ?? 0,
      curtiuEu: json['curtiu_eu'] as bool? ?? false,
      vistoPor: (json['visto_por'] as List?)
              ?.map((v) => VisualizacaoInfo.fromJson(v as Map<String, dynamic>))
              .toList() ??
          const [],
      avaliacoes: (json['avaliacoes'] as List?)
              ?.map((a) => AvaliacaoInfo.fromJson(a as Map<String, dynamic>))
              .toList() ??
          const [],
      assistidoPeloDestino: json['assistido_pelo_destino'] as bool? ?? false,
    );
  }

  Recomendacao copyWith({
    int? curtidasCount,
    int? comentariosCount,
    bool? curtiuEu,
  }) {
    return Recomendacao(
      id: id,
      remetenteId: remetenteId,
      destinatarioUsuarioId: destinatarioUsuarioId,
      destinatarioGrupoId: destinatarioGrupoId,
      tipo: tipo,
      tmdbId: tmdbId,
      titulo: titulo,
      posterUrl: posterUrl,
      notaMedia: notaMedia,
      mensagem: mensagem,
      enviadoEm: enviadoEm,
      remetente: remetente,
      destino: destino,
      curtidasCount: curtidasCount ?? this.curtidasCount,
      comentariosCount: comentariosCount ?? this.comentariosCount,
      curtiuEu: curtiuEu ?? this.curtiuEu,
      vistoPor: vistoPor,
      avaliacoes: avaliacoes,
      assistidoPeloDestino: assistidoPeloDestino,
    );
  }
}
