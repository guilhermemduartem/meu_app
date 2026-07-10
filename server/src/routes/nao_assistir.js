const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { sanitize, ValidationError } = require('../util');

const router = express.Router();
router.use(auth);

const TIPOS_VALIDOS = ['filme', 'serie', 'episodio', 'video'];

// "Não vou assistir" — oposto de assistido: nunca tem nota, só o motivo.
router.post('/', (req, res) => {
  try {
    const { tipo, tmdb_id, titulo, poster_url, motivo } = req.body;

    if (!TIPOS_VALIDOS.includes(tipo)) {
      return res.status(400).json({ error: 'Tipo inválido' });
    }
    const tmdbId = Number(tmdb_id);
    if (!tmdbId) return res.status(400).json({ error: 'tmdb_id é obrigatório' });

    const tituloLimpo = sanitize(String(titulo || ''));
    if (!tituloLimpo) return res.status(400).json({ error: 'titulo é obrigatório' });

    const motivoLimpo = sanitize(String(motivo || ''));
    if (!motivoLimpo) {
      throw new ValidationError('Conte o motivo de não querer assistir');
    }

    const posterUrl = poster_url ? sanitize(String(poster_url)) : null;

    const existente = db
      .prepare('SELECT * FROM nao_assistir WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
      .get(req.userId, tipo, tmdbId);

    if (existente) {
      db.prepare(
        `UPDATE nao_assistir SET titulo = ?, poster_url = ?, motivo = ?, criado_em = datetime('now') WHERE id = ?`
      ).run(tituloLimpo, posterUrl, motivoLimpo, existente.id);
    } else {
      db.prepare(
        `INSERT INTO nao_assistir (usuario_id, tipo, tmdb_id, titulo, poster_url, motivo) VALUES (?, ?, ?, ?, ?, ?)`
      ).run(req.userId, tipo, tmdbId, tituloLimpo, posterUrl, motivoLimpo);
    }

    const registro = db
      .prepare('SELECT * FROM nao_assistir WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
      .get(req.userId, tipo, tmdbId);

    return res.status(existente ? 200 : 201).json(registro);
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

router.delete('/', (req, res) => {
  const { tipo, tmdb_id } = req.body;
  const tmdbId = Number(tmdb_id);
  if (!TIPOS_VALIDOS.includes(tipo) || !tmdbId) {
    return res.status(400).json({ error: 'tipo e tmdb_id são obrigatórios' });
  }

  const info = db
    .prepare('DELETE FROM nao_assistir WHERE usuario_id = ? AND tipo = ? AND tmdb_id = ?')
    .run(req.userId, tipo, tmdbId);

  if (info.changes === 0) {
    return res.status(404).json({ error: 'Registro não encontrado' });
  }
  return res.json({ ok: true });
});

router.get('/', (req, res) => {
  const linhas = db
    .prepare('SELECT * FROM nao_assistir WHERE usuario_id = ? ORDER BY criado_em DESC')
    .all(req.userId);
  return res.json({ results: linhas });
});

module.exports = router;
