import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../models/item_busca.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass.dart';
import 'widgets/explore_state_views.dart';
import 'widgets/poster_grid_item.dart';

enum _ExploreStatus { initial, loading, data, empty, error }

/// Tela 3 da spec: busca no catálogo TMDB (via backend) com debounce.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  static const _minChars = 2;
  static const _debounceDuration = Duration(milliseconds: 400);
  static const _supportedTipos = {'filme', 'serie'};

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounceTimer;
  int _requestSeq = 0;
  bool _focused = false;

  _ExploreStatus _status = _ExploreStatus.initial;
  List<ItemBusca> _results = const [];
  String _lastQuery = '';
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounceTimer?.cancel();
    final query = value.trim();

    if (query.length < _minChars) {
      setState(() {
        _status = _ExploreStatus.initial;
        _results = const [];
      });
      return;
    }

    _debounceTimer = Timer(_debounceDuration, () => _search(query));
  }

  Future<void> _search(String query) async {
    final seq = ++_requestSeq;
    setState(() {
      _status = _ExploreStatus.loading;
      _lastQuery = query;
    });

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final results = await repo.searchMulti(query);
      if (!mounted || seq != _requestSeq) return;
      final filtered =
          results.where((r) => _supportedTipos.contains(r.tipo)).toList();
      setState(() {
        _results = filtered;
        _status = filtered.isEmpty ? _ExploreStatus.empty : _ExploreStatus.data;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = toApiException(e);
        _status = _ExploreStatus.error;
      });
    }
  }

  void _retry() {
    if (_lastQuery.length >= _minChars) {
      _search(_lastQuery);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: _focused
                      ? [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.25),
                            blurRadius: 16,
                            spreadRadius: 1,
                          ),
                        ]
                      : const [],
                ),
                child: GlassContainer(
                  borderRadius: BorderRadius.circular(28),
                  borderColor: _focused ? AppColors.accent.withValues(alpha: 0.6) : AppColors.glassBorder,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    onChanged: _onChanged,
                    textInputAction: TextInputAction.search,
                    style: Theme.of(context).textTheme.bodyLarge,
                    cursorColor: AppColors.accent,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      hintText: 'Pesquisar filmes e séries...',
                      hintStyle: const TextStyle(color: AppColors.textSecondary),
                      prefixIcon: Icon(
                        Icons.search,
                        color: _focused ? AppColors.accent : AppColors.textSecondary,
                      ),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 20),
                              onPressed: () {
                                _controller.clear();
                                _onChanged('');
                              },
                            ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_status) {
      case _ExploreStatus.initial:
        return const ExploreInitialState();
      case _ExploreStatus.loading:
        return const ExploreSkeletonGrid();
      case _ExploreStatus.error:
        final isTmdbUnavailable = _error?.statusCode == 502;
        return ExploreErrorState(
          message: _error?.message ?? 'Erro inesperado.',
          isTmdbUnavailable: isTmdbUnavailable,
          onRetry: _retry,
        );
      case _ExploreStatus.empty:
        return ExploreEmptyState(query: _lastQuery);
      case _ExploreStatus.data:
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
            mainAxisSpacing: 16,
            crossAxisSpacing: 12,
            childAspectRatio: 0.58,
          ),
          itemCount: _results.length,
          itemBuilder: (context, index) {
            final item = _results[index];
            return PosterGridItem(
              item: item,
              onTap: () => context.push('/details/${item.tipo}/${item.tmdbId}'),
            );
          },
        );
    }
  }
}
