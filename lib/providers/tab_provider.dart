import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Índice da aba ativa do shell (Início=0, Explorar=1, Grupos=2, Perfil=3),
/// atualizado pelo [AppShell]. Cada tela do shell pode escutar esse valor
/// pra recarregar seus dados sempre que a aba volta a ficar ativa — o
/// `IndexedStack` do go_router mantém o estado das abas vivo ao trocar,
/// então sem isso os dados ficam parados na última vez que a aba carregou.
class ActiveTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) {
    if (state != index) state = index;
  }
}

final activeTabIndexProvider = NotifierProvider<ActiveTabIndexNotifier, int>(
  ActiveTabIndexNotifier.new,
);
