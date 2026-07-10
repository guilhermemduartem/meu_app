import 'item_busca.dart';

/// Resposta de `GET /discover/home`: as 3 listas fixas da tela Explorar
/// exibidas antes de o usuário pesquisar.
class ExploreHome {
  const ExploreHome({
    required this.filmesPopulares,
    required this.seriesPopulares,
    required this.filmesLancamentos,
  });

  final List<ItemBusca> filmesPopulares;
  final List<ItemBusca> seriesPopulares;
  final List<ItemBusca> filmesLancamentos;

  factory ExploreHome.fromJson(Map<String, dynamic> json) {
    List<ItemBusca> parse(String chave) {
      final lista = json[chave] as List? ?? [];
      return lista
          .map((e) => ItemBusca.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return ExploreHome(
      filmesPopulares: parse('filmes_populares'),
      seriesPopulares: parse('series_populares'),
      filmesLancamentos: parse('filmes_lancamentos'),
    );
  }
}
