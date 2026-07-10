import 'usuario.dart';

/// Representa a tabela `grupos`.
class Grupo {
  const Grupo({
    required this.id,
    required this.nome,
    this.descricao,
    this.imagemUrl,
    required this.criadorId,
    this.privado = true,
    this.criadoEm,
    this.membros,
  });

  final int id;
  final String nome;
  final String? descricao;
  final String? imagemUrl;
  final int criadorId;
  final bool privado;
  final DateTime? criadoEm;

  /// Presente apenas em `GET /groups/:id` (detalhes + membros).
  final List<MembroGrupo>? membros;

  factory Grupo.fromJson(Map<String, dynamic> json) {
    return Grupo(
      id: json['id'] as int,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String?,
      imagemUrl: json['imagem_url'] as String?,
      criadorId: json['criador_id'] as int,
      privado: json['privado'] == null
          ? true
          : (json['privado'] == 1 || json['privado'] == true),
      criadoEm: json['criado_em'] != null
          ? DateTime.tryParse(json['criado_em'] as String)
          : null,
      membros: json['membros'] != null
          ? (json['membros'] as List)
              .map((m) => MembroGrupo.fromJson(m as Map<String, dynamic>))
              .toList()
          : null,
    );
  }
}

/// Representa a tabela `membros_grupo`, com o usuário populado.
class MembroGrupo {
  const MembroGrupo({
    required this.usuario,
    this.admin = false,
    this.inseridoEm,
  });

  final Usuario usuario;
  final bool admin;
  final DateTime? inseridoEm;

  factory MembroGrupo.fromJson(Map<String, dynamic> json) {
    final usuarioJson = json['usuario'] as Map<String, dynamic>? ?? json;
    return MembroGrupo(
      usuario: Usuario.fromJson(usuarioJson),
      admin: json['admin'] == 1 || json['admin'] == true,
      inseridoEm: json['inserido_em'] != null
          ? DateTime.tryParse(json['inserido_em'] as String)
          : null,
    );
  }
}
