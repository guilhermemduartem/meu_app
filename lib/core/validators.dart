/// Validadores de formulário compartilhados, seguindo a tabela de
/// validações da especificação (mesmas mensagens de erro usadas pelo
/// backend, para consistência entre client/server).
class Validators {
  Validators._();

  static final RegExp _emailRegex =
      RegExp(r'^[\w.+-]+@[\w-]+\.[\w-]+(\.[\w-]+)*$');

  /// Nome: obrigatório, 3–60 chars.
  static String? nome(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 3 || v.length > 60) return 'Nome muito curto';
    return null;
  }

  /// E-mail: obrigatório, formato válido, <100 chars.
  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty || v.length >= 100 || !_emailRegex.hasMatch(v)) {
      return 'E-mail inválido';
    }
    return null;
  }

  /// Senha: 8–128, 1 maiúsc, 1 minúsc, 1 dígito, 1 símbolo.
  static String? senhaForte(String? value) {
    final v = value ?? '';
    if (v.length < 8 || v.length > 128) return 'Senha fraca';
    final hasUpper = RegExp(r'[A-Z]').hasMatch(v);
    final hasLower = RegExp(r'[a-z]').hasMatch(v);
    final hasDigit = RegExp(r'\d').hasMatch(v);
    final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(v);
    if (!hasUpper || !hasLower || !hasDigit || !hasSymbol) {
      return 'Senha fraca';
    }
    return null;
  }

  /// Senha no login: apenas exige que tenha sido preenchida (a força é
  /// responsabilidade do cadastro).
  static String? senhaLogin(String? value) {
    if ((value ?? '').isEmpty) return 'Informe sua senha';
    return null;
  }

  /// Mensagem de recomendação: opcional, ≤200 chars.
  static String? mensagem(String? value) {
    final v = value ?? '';
    if (v.length > 200) return 'Excedeu 200 caracteres';
    return null;
  }

  /// Comentário: obrigatório, 1–500 chars.
  static String? comentario(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty || v.length > 500) return 'Comentário muito longo';
    return null;
  }

  /// Nome do grupo: obrigatório, 3–35 chars.
  static String? nomeGrupo(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 3) return 'Nome curto demais';
    if (v.length > 35) return 'Nome muito longo (máx. 35 caracteres)';
    return null;
  }
}
