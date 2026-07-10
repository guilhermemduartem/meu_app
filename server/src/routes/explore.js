const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');

const router = express.Router();
router.use(auth);

// Amigos aceitos do usuário logado — mesma lógica de GET /friends.
function idsDosAmigos(usuarioId) {
  return db
    .prepare(
      `SELECT CASE WHEN a.usuario1_id = ? THEN a.usuario2_id ELSE a.usuario1_id END AS amigo_id
       FROM amizades a
       WHERE (a.usuario1_id = ? OR a.usuario2_id = ?) AND a.status = 'aceito'`
    )
    .all(usuarioId, usuarioId, usuarioId)
    .map((r) => r.amigo_id);
}

// Agrega linhas de uma tabela (assistidos / lista_assistir_depois) por
// (tipo, tmdb_id), juntando quais amigos aparecem em cada item — mesmo
// padrão de agregação usado em GET /groups/:id/recommendations.
function agregarPorAmigo(linhas) {
  const agrupados = new Map();
  for (const linha of linhas) {
    const chave = `${linha.tipo}-${linha.tmdb_id}`;
    if (!agrupados.has(chave)) {
      agrupados.set(chave, {
        tipo: linha.tipo,
        tmdb_id: linha.tmdb_id,
        titulo: linha.titulo,
        poster_url: linha.poster_url,
        pessoas: [],
        _vistos: new Set(),
      });
    }
    const item = agrupados.get(chave);
    if (!item._vistos.has(linha.usuario_id)) {
      item._vistos.add(linha.usuario_id);
      item.pessoas.push({ id: linha.usuario_id, nome: linha.nome, avatar_url: linha.avatar_url });
    }
  }
  return [...agrupados.values()].map(({ _vistos, ...item }) => item);
}

router.get('/watched-by-friends', (req, res) => {
  const amigos = idsDosAmigos(req.userId);
  if (amigos.length === 0) return res.json({ results: [] });
  const placeholders = amigos.map(() => '?').join(',');

  const linhas = db
    .prepare(
      `SELECT a.tipo, a.tmdb_id, a.titulo, a.poster_url, a.assistido_em, u.id AS usuario_id, u.nome, u.avatar_url
       FROM assistidos a JOIN usuarios u ON u.id = a.usuario_id
       WHERE a.usuario_id IN (${placeholders})
       ORDER BY a.assistido_em DESC`
    )
    .all(...amigos);

  return res.json({ results: agregarPorAmigo(linhas) });
});

router.get('/wishlist-by-friends', (req, res) => {
  const amigos = idsDosAmigos(req.userId);
  if (amigos.length === 0) return res.json({ results: [] });
  const placeholders = amigos.map(() => '?').join(',');

  const linhas = db
    .prepare(
      `SELECT l.tipo, l.tmdb_id, l.titulo, l.poster_url, l.criado_em, u.id AS usuario_id, u.nome, u.avatar_url
       FROM lista_assistir_depois l JOIN usuarios u ON u.id = l.usuario_id
       WHERE l.usuario_id IN (${placeholders})
       ORDER BY l.criado_em DESC`
    )
    .all(...amigos);

  return res.json({ results: agregarPorAmigo(linhas) });
});

module.exports = router;
