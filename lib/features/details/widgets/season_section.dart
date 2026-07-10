import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../models/detalhes_serie.dart';
import '../../../models/episodio.dart';
import '../../../providers/repository_providers.dart';
import '../../../theme/app_theme.dart';
import 'episode_tile.dart';

/// Seção de temporadas de uma série: cada [Temporada] é um [ExpansionTile]
/// que carrega os episódios sob demanda (`/tv/:id/season/:n`).
class SeasonSection extends StatelessWidget {
  const SeasonSection({
    super.key,
    required this.tmdbId,
    required this.temporadas,
  });

  final int tmdbId;
  final List<Temporada> temporadas;

  @override
  Widget build(BuildContext context) {
    if (temporadas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Temporadas', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final temporada in temporadas)
          _SeasonTile(tmdbId: tmdbId, temporada: temporada),
      ],
    );
  }
}

class _SeasonTile extends ConsumerStatefulWidget {
  const _SeasonTile({required this.tmdbId, required this.temporada});

  final int tmdbId;
  final Temporada temporada;

  @override
  ConsumerState<_SeasonTile> createState() => _SeasonTileState();
}

class _SeasonTileState extends ConsumerState<_SeasonTile> {
  bool _loaded = false;
  bool _loading = false;
  List<Episodio>? _episodios;
  String? _errorMessage;

  Future<void> _loadEpisodes() async {
    if (_loaded || _loading) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(catalogRepositoryProvider);
      final episodios = await repo.season(
        tmdbId: widget.tmdbId,
        numeroTemporada: widget.temporada.numero,
      );
      if (!mounted) return;
      setState(() {
        _episodios = episodios;
        _loaded = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = toApiException(e).message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          title: Text(widget.temporada.nome),
          subtitle: Text('${widget.temporada.episodiosTotal} episódios'),
          onExpansionChanged: (expanded) {
            if (expanded) _loadEpisodes();
          },
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }
    if (_errorMessage != null) {
      return Column(
        children: [
          Text(
            _errorMessage!,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              setState(() => _errorMessage = null);
              _loadEpisodes();
            },
            child: const Text('Tentar novamente'),
          ),
        ],
      );
    }
    final episodios = _episodios ?? const [];
    if (episodios.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Nenhum episódio encontrado.'),
      );
    }
    return Column(
      children: [
        for (final episodio in episodios) EpisodeTile(episodio: episodio),
      ],
    );
  }
}
