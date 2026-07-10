const express = require('express');
const tmdb = require('../tmdb');
const db = require('../db');

const router = express.Router();

function tratarErroTmdb(err, res) {
  if (err instanceof tmdb.TmdbIndisponivelError || err.status === 502) {
    return res.status(502).json({ error: 'TMDB indisponível — configure TMDB_API_KEY em server/.env' });
  }
  console.error(err);
  return res.status(500).json({ error: 'Erro interno' });
}

// Idioma do usuário logado (tela de Configurações): o app manda o header
// `X-Idioma` com base na preferência salva em `usuarios.idioma`; sem o
// header (ou catálogo público), cai em pt-BR.
function idiomaDaRequisicao(req) {
  return req.headers['x-idioma'] || req.query.idioma || 'pt-BR';
}

// Contexto do grupo pra tela de detalhes aberta a partir de um card de
// recomendação de grupo (`?grupo_id=`): quem recomendou este item no grupo
// e quem já assistiu, com nota + texto da avaliação de cada um.
function contextoGrupo(grupoId, tipo, tmdbId) {
  const membros = db.prepare('SELECT usuario_id FROM membros_grupo WHERE grupo_id = ?').all(grupoId);
  if (membros.length === 0) return { recomendado_por: [], avaliacoes: [] };
  const ids = membros.map((m) => m.usuario_id);
  const placeholders = ids.map(() => '?').join(',');

  // Uma linha por recomendação (não DISTINCT): cada pessoa pode ter
  // recomendado esse item mais de uma vez (ex. depois de 24h) com mensagens
  // diferentes — mantém só a mais recente de cada uma (ORDER BY + Set).
  const linhasRecomendacao = db
    .prepare(
      `SELECT u.id, u.nome, u.avatar_url, r.mensagem
       FROM recomendacoes r JOIN usuarios u ON u.id = r.remetente_id
       WHERE r.destinatario_grupo_id = ? AND r.tipo = ? AND r.tmdb_id = ?
       ORDER BY r.enviado_em DESC`
    )
    .all(grupoId, tipo, tmdbId);

  const vistosRecomendadores = new Set();
  const recomendadoPor = [];
  for (const l of linhasRecomendacao) {
    if (vistosRecomendadores.has(l.id)) continue;
    vistosRecomendadores.add(l.id);
    recomendadoPor.push({ id: l.id, nome: l.nome, avatar_url: l.avatar_url, mensagem: l.mensagem });
  }

  const avaliacoes = db
    .prepare(
      `SELECT a.nota, a.avaliacao_texto, a.assistido_em, u.id, u.nome, u.avatar_url
       FROM assistidos a JOIN usuarios u ON u.id = a.usuario_id
       WHERE a.tipo = ? AND a.tmdb_id = ? AND a.usuario_id IN (${placeholders})
       ORDER BY a.assistido_em ASC`
    )
    .all(tipo, tmdbId, ...ids)
    .map((l) => ({
      usuario: { id: l.id, nome: l.nome, avatar_url: l.avatar_url },
      nota: l.nota,
      texto: l.avaliacao_texto,
      assistido_em: l.assistido_em,
    }));

  return { recomendado_por: recomendadoPor, avaliacoes };
}

router.get('/search/multi', async (req, res) => {
  const q = String(req.query.q || '').trim();
  if (q.length < 1) return res.json({ results: [] });
  try {
    const dados = await tmdb.searchMulti(q, idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/discover/home', async (req, res) => {
  try {
    const dados = await tmdb.exploreHome(idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/movie/:id', async (req, res) => {
  try {
    const dados = await tmdb.movieDetails(req.params.id, idiomaDaRequisicao(req));
    if (req.query.grupo_id) {
      dados.grupo = contextoGrupo(Number(req.query.grupo_id), 'filme', dados.tmdb_id);
    }
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/tv/:id', async (req, res) => {
  try {
    const dados = await tmdb.tvDetails(req.params.id, idiomaDaRequisicao(req));
    if (req.query.grupo_id) {
      dados.grupo = contextoGrupo(Number(req.query.grupo_id), 'serie', dados.tmdb_id);
    }
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/tv/:id/season/:n', async (req, res) => {
  try {
    const dados = await tmdb.tvSeason(req.params.id, req.params.n, idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/person/:id', async (req, res) => {
  try {
    const dados = await tmdb.personDetails(req.params.id, idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

// Galeria de capas (backdrops/pôsteres) — pro visualizador em tela cheia
// paginar outras capas além da principal, no idioma configurado.
router.get('/movie/:id/images', async (req, res) => {
  try {
    const dados = await tmdb.mediaImages('movie', req.params.id, idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

router.get('/tv/:id/images', async (req, res) => {
  try {
    const dados = await tmdb.mediaImages('tv', req.params.id, idiomaDaRequisicao(req));
    return res.json(dados);
  } catch (err) {
    return tratarErroTmdb(err, res);
  }
});

module.exports = router;
