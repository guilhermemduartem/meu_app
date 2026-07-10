const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { sanitize } = require('../util');

const router = express.Router();
router.use(auth);

const TIPOS_VALIDOS = ['filme', 'serie', 'episodio', 'video'];

// "Assistir mais tarde" — lista de desejos do usuário, upsert por usuário+item.
router.post('/', (req, res) => {
  const { tipo, tmdb_id, titulo, poster_url } = req.body;

  if (!TIPOS_VALIDOS.includes(tipo)) {
    return res.status(400).json({ error: 'Tipo inválido' });
  }
  const tmdbId = Number(tmdb_id);
  if (!tmdbId) return res.status(400).json({ error: 'tmdb_id é obrigatório' });

  const tituloLimpo = sanitize(String(titulo || ''));
  if (!tituloLimpo) return res.status(400).json({ error: 'titulo é obrigatório' });

  const posterUrl = poster_url ? sanitize(String(poster_url)) : null;

  const existente = db
    .prepare('SELECT * FROM lista_assistir_depois WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .get(req.userId, tipo, tmdbId);

  if (existente) {
    return res.status(200).json(existente);
  }

  const info = db
    .prepare(
      `INSERT INTO lista_assistir_depois (usuario_id, tipo, tmdb_id, titulo, poster_url) VALUES (?, ?, ?, ?, ?)`
    )
    .run(req.userId, tipo, tmdbId, tituloLimpo, posterUrl);

  const registro = db.prepare('SELECT * FROM lista_assistir_depois WHERE id = ?').get(info.lastInsertRowid);
  return res.status(201).json(registro);
});

router.delete('/', (req, res) => {
  const { tipo, tmdb_id } = req.body;
  const tmdbId = Number(tmdb_id);
  if (!TIPOS_VALIDOS.includes(tipo) || !tmdbId) {
    return res.status(400).json({ error: 'tipo e tmdb_id são obrigatórios' });
  }

  const info = db
    .prepare('DELETE FROM lista_assistir_depois WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .run(req.userId, tipo, tmdbId);

  if (info.changes === 0) {
    return res.status(404).json({ error: 'Registro não encontrado' });
  }
  return res.json({ ok: true });
});

router.get('/', (req, res) => {
  const linhas = db
    .prepare('SELECT * FROM lista_assistir_depois WHERE usuario_id = ? ORDER BY criado_em DESC')
    .all(req.userId);
  return res.json({ results: linhas });
});

module.exports = router;
