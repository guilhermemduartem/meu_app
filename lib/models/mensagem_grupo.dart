import 'usuario.dart';

/// Mensagem do chat de um grupo (`GET/POST /groups/:id/chat`) — separado
/// das recomendações e seus comentários.
class MensagemGrupo {
  const MensagemGrupo({
    required this.id,
    required this.usuario,
    required this.texto,
    required this.enviadoEm,
  });

  final int id;
  final Usuario usuario;
  final String texto;
  final DateTime enviadoEm;

  factory MensagemGrupo.fromJson(Map<String, dynamic> json) {
    return MensagemGrupo(
      id: json['id'] as int,
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      texto: json['texto'] as String,
      enviadoEm: DateTime.parse(json['enviado_em'] as String),
    );
  }
}
