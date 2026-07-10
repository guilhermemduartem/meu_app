const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { sanitize } = require('../util');

const router = express.Router();
router.use(auth);

const TIPOS_VALIDOS = ['filme', 'serie', 'episodio', 'video'];

// RN-010: "assistido" registra experiência; não bloqueia repetição (upsert por usuário+item).
router.post('/', (req, res) => {
  const { tipo, tmdb_id, titulo, poster_url } = req.body;

  if (!TIPOS_VALIDOS.includes(tipo)) {
    return res.status(400).json({ error: 'Tipo inválido' });
  }
  const tmdbId = Number(tmdb_id);
  if (!tmdbId) return res.status(400).json({ error: 'tmdb_id é obrigatório' });

  const tituloLimpo = sanitize(String(titulo || ''));
  if (!tituloLimpo) return res.status(400).json({ error: 'titulo é obrigatório' });

  let nota = null;
  if (req.body.nota !== undefined && req.body.nota !== null && req.body.nota !== '') {
    nota = Number(req.body.nota);
    if (!Number.isInteger(nota) || nota < 1 || nota > 5) {
      return res.status(400).json({ error: 'Nota deve ser entre 1 e 5' });
    }
  }
  const posterUrl = poster_url ? sanitize(String(poster_url)) : null;
  const avaliacaoTexto = req.body.avaliacao_texto ? sanitize(String(req.body.avaliacao_texto)) : null;

  const existente = db
    .prepare('SELECT * FROM assistidos WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .get(req.userId, tipo, tmdbId);

  if (existente) {
    db.prepare(
      `UPDATE assistidos SET titulo = ?, poster_url = ?, nota = ?, avaliacao_texto = ?, assistido_em = datetime('now') WHERE id = ?`
    ).run(tituloLimpo, posterUrl, nota, avaliacaoTexto, existente.id);
  } else {
    db.prepare(
      `INSERT INTO assistidos (usuario_id, tipo, tmdb_id, titulo, poster_url, nota, avaliacao_texto) VALUES (?, ?, ?, ?, ?, ?, ?)`
    ).run(req.userId, tipo, tmdbId, tituloLimpo, posterUrl, nota, avaliacaoTexto);
  }

  const registro = db
    .prepare('SELECT * FROM assistidos WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .get(req.userId, tipo, tmdbId);

  return res.status(existente ? 200 : 201).json(registro);
});

router.delete('/', (req, res) => {
  const { tipo, tmdb_id } = req.body;
  const tmdbId = Number(tmdb_id);
  if (!TIPOS_VALIDOS.includes(tipo) || !tmdbId) {
    return res.status(400).json({ error: 'tipo e tmdb_id são obrigatórios' });
  }

  const info = db
    .prepare('DELETE FROM assistidos WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .run(req.userId, tipo, tmdbId);

  if (info.changes === 0) {
    return res.status(404).json({ error: 'Registro não encontrado' });
  }
  return res.json({ ok: true });
});

router.get('/', (req, res) => {
  const linhas = db
    .prepare('SELECT * FROM assistidos WHERE usuario_id = ? ORDER BY assistido_em DESC')
    .all(req.userId);
  return res.json({ results: linhas });
});

module.exports = router;
