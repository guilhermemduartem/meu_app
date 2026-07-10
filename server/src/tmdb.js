// Cliente TMDB — a chave nunca é exposta ao app; tudo passa por aqui e é normalizado.

const TMDB_BASE = 'https://api.themoviedb.org/3';
const IMG_BASE = 'https://image.tmdb.org/t/p';

class TmdbIndisponivelError extends Error {
  constructor() {
    super('TMDB indisponível — configure TMDB_API_KEY em server/.env');
    this.status = 502;
  }
}

function apiKeyConfigurada() {
  const key = process.env.TMDB_API_KEY;
  return !!key && key !== 'COLOQUE_SUA_CHAVE_AQUI';
}

function posterUrl(path, size = 'w342') {
  return path ? `${IMG_BASE}/${size}${path}` : null;
}

function backdropUrl(path, size = 'w780') {
  return path ? `${IMG_BASE}/${size}${path}` : null;
}

const IDIOMAS_SUPORTADOS = ['pt-BR', 'en-US', 'es-ES'];

function normalizarIdioma(idioma) {
  return IDIOMAS_SUPORTADOS.includes(idioma) ? idioma : 'pt-BR';
}

async function tmdbGet(pathname, params = {}, idioma = 'pt-BR') {
  if (!apiKeyConfigurada()) {
    throw new TmdbIndisponivelError();
  }

  const url = new URL(`${TMDB_BASE}${pathname}`);
  url.searchParams.set('api_key', process.env.TMDB_API_KEY);
  url.searchParams.set('language', normalizarIdioma(idioma));
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== null) url.searchParams.set(k, v);
  }

  let resp;
  try {
    resp = await fetch(url.toString());
  } catch (err) {
    throw new TmdbIndisponivelError();
  }

  if (!resp.ok) {
    throw new TmdbIndisponivelError();
  }

  return resp.json();
}

function normalizarBusca(json) {
  const results = (json.results || [])
    .filter((r) => r.media_type === 'movie' || r.media_type === 'tv')
    .map((r) => {
      const tipo = r.media_type === 'movie' ? 'filme' : 'serie';
      const titulo = r.title || r.name || '';
      const dataLancamento = r.release_date || r.first_air_date || '';
      return {
        tmdb_id: r.id,
        tipo,
        titulo,
        ano: dataLancamento ? Number(dataLancamento.slice(0, 4)) : null,
        poster_url: posterUrl(r.poster_path),
        nota_media: r.vote_average || 0,
      };
    });
  return { results };
}

function extrairTrailer(videos) {
  const lista = (videos && videos.results) || [];
  const oficial = lista.find((v) => v.site === 'YouTube' && v.type === 'Trailer' && v.official);
  const qualquer = lista.find((v) => v.site === 'YouTube' && v.type === 'Trailer');
  const escolhido = oficial || qualquer;
  return escolhido ? escolhido.key : null;
}

function extrairElenco(credits) {
  const cast = (credits && credits.cast) || [];
  return cast.slice(0, 12).map((c) => ({
    id: c.id,
    nome: c.name,
    personagem: c.character,
    foto_url: posterUrl(c.profile_path, 'w185'),
  }));
}

const CARGOS_EQUIPE = ['Director', 'Writer', 'Screenplay', 'Producer', 'Executive Producer'];

// Direção, roteiro e produção — mesmo formato do elenco (`personagem` vira
// o cargo), pra reaproveitar o widget de lista de pessoas.
function extrairEquipe(credits) {
  const crew = (credits && credits.crew) || [];
  const relevante = crew.filter((c) => CARGOS_EQUIPE.includes(c.job));
  const vistos = new Set();
  const resultado = [];
  for (const c of relevante) {
    const chave = `${c.id}-${c.job}`;
    if (vistos.has(chave)) continue;
    vistos.add(chave);
    resultado.push({
      id: c.id,
      nome: c.name,
      personagem: c.job,
      foto_url: posterUrl(c.profile_path, 'w185'),
    });
  }
  return resultado.slice(0, 12);
}

async function searchMulti(query, idioma) {
  const json = await tmdbGet('/search/multi', { query, include_adult: 'false' }, idioma);
  return normalizarBusca(json);
}

function normalizarListaFilmes(json, tipo = 'filme') {
  return (json.results || []).map((r) => ({
    tmdb_id: r.id,
    tipo,
    titulo: r.title || r.name || '',
    ano: (r.release_date || r.first_air_date)
      ? Number((r.release_date || r.first_air_date).slice(0, 4))
      : null,
    poster_url: posterUrl(r.poster_path),
    nota_media: r.vote_average || 0,
  }));
}

// Cada página do TMDB traz 20 itens; busca várias em paralelo e concatena,
// respeitando o total_pages real (ex. now_playing costuma ter bem menos que
// PAGINAS_POR_LISTA páginas disponíveis).
const PAGINAS_POR_LISTA = 10;

async function tmdbGetPaginas(pathname, maxPaginas, idioma) {
  const primeira = await tmdbGet(pathname, { page: 1 }, idioma);
  const totalPaginas = Math.min(primeira.total_pages || 1, maxPaginas);
  const restantes = [];
  for (let p = 2; p <= totalPaginas; p++) {
    restantes.push(tmdbGet(pathname, { page: p }, idioma));
  }
  const outras = await Promise.all(restantes);
  return [primeira, ...outras].flatMap((json) => json.results || []);
}

// Home da tela Explorar (antes de pesquisar): populares e lançamentos.
async function exploreHome(idioma) {
  const [populares, seriesPop, emCartaz] = await Promise.all([
    tmdbGetPaginas('/movie/popular', PAGINAS_POR_LISTA, idioma),
    tmdbGetPaginas('/tv/popular', PAGINAS_POR_LISTA, idioma),
    tmdbGetPaginas('/movie/now_playing', PAGINAS_POR_LISTA, idioma),
  ]);
  return {
    filmes_populares: normalizarListaFilmes({ results: populares }, 'filme'),
    series_populares: normalizarListaFilmes({ results: seriesPop }, 'serie'),
    filmes_lancamentos: normalizarListaFilmes({ results: emCartaz }, 'filme'),
  };
}

async function movieDetails(id, idioma) {
  const json = await tmdbGet(`/movie/${id}`, { append_to_response: 'credits,videos' }, idioma);
  return {
    tmdb_id: json.id,
    titulo: json.title,
    sinopse: json.overview,
    ano: json.release_date ? Number(json.release_date.slice(0, 4)) : null,
    duracao: json.runtime || null,
    generos: (json.genres || []).map((g) => g.name),
    nota_media: json.vote_average || 0,
    poster_url: posterUrl(json.poster_path),
    backdrop_url: backdropUrl(json.backdrop_path),
    elenco: extrairElenco(json.credits),
    equipe: extrairEquipe(json.credits),
    trailer_youtube_key: extrairTrailer(json.videos),
  };
}

async function tvDetails(id, idioma) {
  const json = await tmdbGet(`/tv/${id}`, { append_to_response: 'credits,videos' }, idioma);
  return {
    tmdb_id: json.id,
    titulo: json.name,
    sinopse: json.overview,
    ano: json.first_air_date ? Number(json.first_air_date.slice(0, 4)) : null,
    duracao: (json.episode_run_time && json.episode_run_time[0]) || null,
    generos: (json.genres || []).map((g) => g.name),
    nota_media: json.vote_average || 0,
    poster_url: posterUrl(json.poster_path),
    backdrop_url: backdropUrl(json.backdrop_path),
    elenco: extrairElenco(json.credits),
    equipe: extrairEquipe(json.credits),
    trailer_youtube_key: extrairTrailer(json.videos),
    temporadas: (json.seasons || []).map((s) => ({
      numero: s.season_number,
      nome: s.name,
      episodios_total: s.episode_count,
    })),
  };
}

function normalizarCredito(c) {
  if (c.media_type !== 'movie' && c.media_type !== 'tv') return null;
  const tipo = c.media_type === 'movie' ? 'filme' : 'serie';
  const titulo = c.title || c.name || '';
  const dataLancamento = c.release_date || c.first_air_date || '';
  return {
    tipo,
    tmdb_id: c.id,
    titulo,
    ano: dataLancamento ? Number(dataLancamento.slice(0, 4)) : null,
    poster_url: posterUrl(c.poster_path),
    funcao: c.character || c.job || null,
  };
}

async function personDetails(id, idioma) {
  const json = await tmdbGet(`/person/${id}`, { append_to_response: 'combined_credits' }, idioma);

  const cast = (json.combined_credits && json.combined_credits.cast) || [];
  const crew = (json.combined_credits && json.combined_credits.crew) || [];
  const vistos = new Set();
  const filmografia = [];
  for (const c of [...cast, ...crew]) {
    const credito = normalizarCredito(c);
    if (!credito) continue;
    const chave = `${credito.tipo}-${credito.tmdb_id}`;
    if (vistos.has(chave)) continue;
    vistos.add(chave);
    filmografia.push(credito);
  }
  filmografia.sort((a, b) => (b.ano || 0) - (a.ano || 0));

  return {
    id: json.id,
    nome: json.name,
    biografia: json.biography || null,
    foto_url: posterUrl(json.profile_path, 'w342'),
    nascimento: json.birthday || null,
    filmografia,
  };
}

// Galeria de capas (backdrops + pôsteres) de um filme/série, no idioma
// configurado — usada pro visualizador em tela cheia paginar outras capas
// além da principal.
async function mediaImages(tipoTmdb, id, idioma) {
  const lang = normalizarIdioma(idioma);
  const json = await tmdbGet(
    `/${tipoTmdb}/${id}/images`,
    { include_image_language: `${lang},null` },
    idioma
  );
  return {
    backdrops: (json.backdrops || []).map((img) => backdropUrl(img.file_path, 'w1280')),
    posters: (json.posters || []).map((img) => posterUrl(img.file_path, 'w500')),
  };
}

async function tvSeason(id, numero, idioma) {
  const json = await tmdbGet(`/tv/${id}/season/${numero}`, {}, idioma);
  return {
    numero: json.season_number,
    nome: json.name,
    episodios: (json.episodes || []).map((e) => ({
      numero: e.episode_number,
      titulo: e.name,
      sinopse: e.overview,
      poster_url: posterUrl(e.still_path),
      data_lancamento: e.air_date,
      nota_media: e.vote_average || 0,
    })),
  };
}

module.exports = {
  TmdbIndisponivelError,
  apiKeyConfigurada,
  posterUrl,
  backdropUrl,
  searchMulti,
  exploreHome,
  movieDetails,
  tvDetails,
  tvSeason,
  personDetails,
  mediaImages,
};
