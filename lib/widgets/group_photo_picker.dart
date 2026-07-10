import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../providers/repository_providers.dart';
import '../theme/app_theme.dart';

/// Escolher/trocar uma foto (grupo, avatar etc.): mostra a prévia da URL
/// atual do [controller], um botão que abre a galeria e sobe a imagem pro
/// backend preenchendo a URL — o campo de texto continua embaixo como
/// alternativa pra colar uma URL manualmente.
class GroupPhotoPicker extends ConsumerStatefulWidget {
  const GroupPhotoPicker({super.key, required this.controller});

  final TextEditingController controller;

  @override
  ConsumerState<GroupPhotoPicker> createState() => _GroupPhotoPickerState();
}

class _GroupPhotoPickerState extends ConsumerState<GroupPhotoPicker> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    XFile? picked;
    try {
      picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível abrir a galeria: $e')),
      );
      return;
    }
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      final url = await ref.read(uploadsRepositoryProvider).uploadImage(picked.path);
      widget.controller.text = url;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(toApiException(e).message)),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _fallback() => Container(
        color: AppColors.surface,
        child: const Icon(Icons.groups_rounded, color: AppColors.textSecondary),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final url = value.text.trim();
        return Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: SizedBox(
                width: 72,
                height: 72,
                child: url.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => _fallback(),
                      )
                    : _fallback(),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                icon: _uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library_outlined),
                label: Text(_uploading ? 'Enviando...' : 'Escolher foto'),
              ),
            ),
          ],
        );
      },
    );
  }
}
