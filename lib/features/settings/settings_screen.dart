import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../recommendation/social_widgets.dart';

/// Tela de Configurações — idioma do catálogo e excluir conta.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _idiomas = [
    ('pt-BR', 'Português (Brasil)'),
    ('en-US', 'English (US)'),
    ('es-ES', 'Español'),
  ];

  bool _salvandoIdioma = false;
  bool _excluindo = false;

  Future<void> _mudarIdioma(String idioma) async {
    final usuario = ref.read(authProvider).usuario;
    if (usuario == null || usuario.idioma == idioma) return;
    setState(() => _salvandoIdioma = true);
    try {
      final atualizado = await ref.read(usersRepositoryProvider).updateMe(idioma: idioma);
      ref.read(authProvider.notifier).updateUsuario(atualizado);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Idioma atualizado!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _salvandoIdioma = false);
    }
  }

  Future<void> _excluirConta() async {
    final confirmado = await showConfirmDialog(
      context,
      title: 'Excluir conta',
      message:
          'Tem certeza que deseja excluir sua conta? Essa ação não pode ser desfeita — '
          'a exclusão é para sempre e todos os seus dados (recomendações, grupos criados, '
          'assistidos, mensagens) serão apagados.',
      confirmLabel: 'Excluir conta',
      destructive: true,
    );
    if (!confirmado) return;

    setState(() => _excluindo = true);
    try {
      await ref.read(usersRepositoryProvider).deleteMe();
      await ref.read(authProvider.notifier).logout();
    } catch (e) {
      if (!mounted) return;
      setState(() => _excluindo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider).usuario;
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: usuario == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Idioma do catálogo', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Título, sinopse e demais informações do TMDB passam a vir nesse idioma.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final (codigo, label) in _idiomas)
                  RadioListTile<String>(
                    value: codigo,
                    groupValue: usuario.idioma,
                    onChanged: _salvandoIdioma ? null : (v) => _mudarIdioma(v!),
                    title: Text(label),
                    activeColor: AppColors.accent,
                  ),
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 16),
                Text('Zona de risco', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _excluindo ? null : _excluirConta,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  icon: _excluindo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                        )
                      : const Icon(Icons.delete_forever_outlined),
                  label: const Text('Excluir minha conta'),
                ),
              ],
            ),
    );
  }
}
