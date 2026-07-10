import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pessoa.dart';
import '../../providers/repository_providers.dart';

/// Busca detalhes de uma pessoa (ator, diretor, roteirista etc.) a partir
/// do tmdb person id, pra rota `/person/:id`.
final personProvider =
    FutureProvider.autoDispose.family<PessoaDetalhes, int>((ref, id) async {
  final repo = ref.watch(catalogRepositoryProvider);
  return repo.person(id);
});
