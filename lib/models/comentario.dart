import 'usuario.dart';

/// Item de `GET /recommendations/:id/comments`:
/// `{ usuario: { id, nome, avatar_url }, texto, publicado_em }`.
class Comentario {
  const Comentario({
    this.id,
    required this.usuario,
    required this.texto,
    required this.publicadoEm,
  });

  final int? id;
  final Usuario usuario;
  final String texto;
  final DateTime publicadoEm;

  factory Comentario.fromJson(Map<String, dynamic> json) {
    return Comentario(
      id: json['id'] as int?,
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
      texto: json['texto'] as String,
      publicadoEm: DateTime.parse(json['publicado_em'] as String),
    );
  }
}
