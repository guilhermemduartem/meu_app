import 'usuario.dart';

/// Representa a tabela `amizades`. Em `GET /friends/pending`, o backend
/// enriquece o registro com o usuário que enviou o convite (`usuario`).
class Amizade {
  const Amizade({
    required this.id,
    required this.usuario1Id,
    required this.usuario2Id,
    required this.status,
    this.criadoEm,
    this.usuario,
  });

  final int id;

  /// Quem convidou.
  final int usuario1Id;
  final int usuario2Id;

  /// `pendente` ou `aceito`.
  final String status;
  final DateTime? criadoEm;

  /// Dados do usuário relacionado ao convite (o remetente, em pendentes).
  final Usuario? usuario;

  factory Amizade.fromJson(Map<String, dynamic> json) {
    // `GET /friends/pending` envia o convite "achatado":
    // {id, usuario_id, nome, email, avatar_url, criado_em}, onde
    // usuario_id é quem convidou (usar em POST /friends/accept).
    final usuarioJson = json['usuario'] as Map<String, dynamic>? ??
        (json['nome'] != null
            ? {
                'id': json['usuario_id'],
                'nome': json['nome'],
                'email': json['email'],
                'avatar_url': json['avatar_url'],
              }
            : null);
    return Amizade(
      id: json['id'] as int,
      usuario1Id: (json['usuario1_id'] ?? json['usuario_id'] ?? 0) as int,
      usuario2Id: (json['usuario2_id'] ?? 0) as int,
      status: json['status'] as String? ?? 'pendente',
      criadoEm: json['criado_em'] != null
          ? DateTime.tryParse(json['criado_em'] as String)
          : null,
      usuario: usuarioJson != null ? Usuario.fromJson(usuarioJson) : null,
    );
  }
}
