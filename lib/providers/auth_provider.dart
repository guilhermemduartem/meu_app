import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/usuario.dart';
import '../repositories/auth_repository.dart';
import '../repositories/users_repository.dart';
import 'api_providers.dart';
import 'repository_providers.dart';

/// Fase da sessão do usuário.
enum AuthStatus {
  /// Ainda checando se há um token salvo (splash/boot).
  checking,
  authenticated,
  unauthenticated,
}

/// Estado de autenticação: usuário logado + token, ou erro de
/// login/cadastro em andamento.
class AuthState {
  const AuthState({
    this.status = AuthStatus.checking,
    this.usuario,
    this.token,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final Usuario? usuario;
  final String? token;

  /// `true` enquanto uma chamada de login/cadastro está em andamento.
  final bool isSubmitting;
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && token != null;

  AuthState copyWith({
    AuthStatus? status,
    Usuario? usuario,
    String? token,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      usuario: usuario ?? this.usuario,
      token: token ?? this.token,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Controla o ciclo de vida da sessão: carrega token salvo no boot,
/// login, cadastro e logout.
class AuthNotifier extends Notifier<AuthState> {
  late AuthRepository _authRepository;
  late UsersRepository _usersRepository;
  late TokenStorage _tokenStorage;
  late ApiClient _apiClient;

  @override
  AuthState build() {
    _authRepository = ref.watch(authRepositoryProvider);
    _usersRepository = ref.watch(usersRepositoryProvider);
    _tokenStorage = ref.watch(tokenStorageProvider);
    _apiClient = ref.watch(apiClientProvider);
    _restoreSession();
    return const AuthState(status: AuthStatus.checking);
  }

  /// Repassado em toda requisição (header `X-Idioma`) pro backend buscar o
  /// catálogo TMDB no idioma escolhido na tela de Configurações.
  void _sincronizarIdioma(Usuario usuario) {
    _apiClient.idioma = usuario.idioma;
  }

  Future<void> _restoreSession() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    try {
      final usuario = await _usersRepository.me();
      _sincronizarIdioma(usuario);
      state = AuthState(
        status: AuthStatus.authenticated,
        usuario: usuario,
        token: token,
      );
    } catch (_) {
      await _tokenStorage.deleteToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login({required String email, required String senha}) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await _authRepository.login(email: email, senha: senha);
      await _tokenStorage.saveToken(result.token);
      _sincronizarIdioma(result.usuario);
      state = AuthState(
        status: AuthStatus.authenticated,
        usuario: result.usuario,
        token: result.token,
      );
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: toApiException(e).message,
      );
      rethrow;
    }
  }

  Future<void> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await _authRepository.register(
        nome: nome,
        email: email,
        senha: senha,
      );
      await _tokenStorage.saveToken(result.token);
      _sincronizarIdioma(result.usuario);
      state = AuthState(
        status: AuthStatus.authenticated,
        usuario: result.usuario,
        token: result.token,
      );
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: toApiException(e).message,
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Atualiza o usuário em memória (ex.: após editar perfil ou trocar
  /// idioma nas Configurações).
  void updateUsuario(Usuario usuario) {
    _sincronizarIdioma(usuario);
    state = state.copyWith(usuario: usuario);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
