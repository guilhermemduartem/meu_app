// Teste de fundação: garante que o app inicializa e, sem token salvo,
// exibe a tela de login. Usa um TokenStorage fake para não depender do
// canal de plataforma do flutter_secure_storage nem de rede.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_app/app.dart';
import 'package:meu_app/core/token_storage.dart';
import 'package:meu_app/features/auth/login_screen.dart';
import 'package:meu_app/providers/api_providers.dart';

/// Fake que nunca toca em `flutter_secure_storage` de verdade: sempre
/// reporta que não há sessão salva.
class _FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}
}

void main() {
  testWidgets('sem token salvo, exibe a tela de login', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
        ],
        child: const MeuApp(),
      ),
    );

    // Deixa a checagem assíncrona de sessão (AuthNotifier._restoreSession)
    // e o redirect do go_router se resolverem, sem depender de rede.
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
