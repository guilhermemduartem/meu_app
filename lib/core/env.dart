/// Configuração de ambiente do app.
///
/// A URL base da API pode ser sobrescrita em tempo de build com:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api`
/// (útil para o emulador Android, que não enxerga `localhost` da máquina host).
class Env {
  Env._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api',
  );
}
