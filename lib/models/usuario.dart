/// Representa a tabela `usuarios`.
class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.avatarUrl,
    this.bio,
    this.idioma = 'pt-BR',
    this.criadoEm,
  });

  final int id;
  final String nome;
  final String email;
  final String? avatarUrl;
  final String? bio;

  /// Idioma de exibição do catálogo (pt-BR/en-US/es-ES) — tela de Configurações.
  final String idioma;
  final DateTime? criadoEm;

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] as int,
      nome: json['nome'] as String,
      // Em respostas enriquecidas (remetente do feed, membros de grupo,
      // autor de comentário) o backend envia apenas {id, nome, avatar_url}.
      email: json['email'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      idioma: json['idioma'] as String? ?? 'pt-BR',
      criadoEm: json['criado_em'] != null
          ? DateTime.tryParse(json['criado_em'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'email': email,
        'avatar_url': avatarUrl,
        'bio': bio,
        'idioma': idioma,
        'criado_em': criadoEm?.toIso8601String(),
      };

  Usuario copyWith({
    int? id,
    String? nome,
    String? email,
    String? avatarUrl,
    String? bio,
    String? idioma,
    DateTime? criadoEm,
  }) {
    return Usuario(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      idioma: idioma ?? this.idioma,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
