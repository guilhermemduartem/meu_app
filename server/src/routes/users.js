const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { validarNome, sanitize, ValidationError } = require('../util');
const { usuarioPublico } = require('./auth');

const router = express.Router();
router.use(auth);

router.get('/me', (req, res) => {
  const usuario = db.prepare('SELECT * FROM usuarios WHERE id = ?').get(req.userId);
  if (!usuario) return res.status(404).json({ error: 'Usuário não encontrado' });
  return res.json(usuarioPublico(usuario));
});

const IDIOMAS_SUPORTADOS = ['pt-BR', 'en-US', 'es-ES'];

router.put('/me', (req, res) => {
  try {
    const atual = db.prepare('SELECT * FROM usuarios WHERE id = ?').get(req.userId);
    if (!atual) return res.status(404).json({ error: 'Usuário não encontrado' });

    const nome = req.body.nome !== undefined ? validarNome(req.body.nome) : atual.nome;
    const bio = req.body.bio !== undefined ? sanitize(String(req.body.bio || '')).slice(0, 300) : atual.bio;
    const avatar_url = req.body.avatar_url !== undefined ? sanitize(String(req.body.avatar_url || '')) : atual.avatar_url;
    let idioma = atual.idioma || 'pt-BR';
    if (req.body.idioma !== undefined) {
      if (!IDIOMAS_SUPORTADOS.includes(req.body.idioma)) {
        return res.status(400).json({ error: 'Idioma não suportado' });
      }
      idioma = req.body.idioma;
    }

    db.prepare(
      `UPDATE usuarios SET nome = ?, bio = ?, avatar_url = ?, idioma = ?, atualizado_em = datetime('now') WHERE id = ?`
    ).run(nome, bio, avatar_url, idioma, req.userId);

    const atualizado = db.prepare('SELECT * FROM usuarios WHERE id = ?').get(req.userId);
    return res.json(usuarioPublico(atualizado));
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

// Exclui a conta e todos os dados relacionados — para sempre, sem volta.
router.delete('/me', (req, res) => {
  const usuario = db.prepare('SELECT id FROM usuarios WHERE id = ?').get(req.userId);
  if (!usuario) return res.status(404).json({ error: 'Usuário não encontrado' });

  const excluirConta = db.transaction((userId) => {
    const gruposCriados = db.prepare('SELECT id FROM grupos WHERE criador_id = ?').all(userId).map((g) => g.id);
    for (const grupoId of gruposCriados) {
      const recsDoGrupo = db
        .prepare('SELECT id FROM recomendacoes WHERE destinatario_grupo_id = ?')
        .all(grupoId)
        .map((r) => r.id);
      for (const recId of recsDoGrupo) {
        db.prepare('DELETE FROM curtidas WHERE recomendacao_id = ?').run(recId);
        db.prepare('DELETE FROM comentarios WHERE recomendacao_id = ?').run(recId);
        db.prepare('DELETE FROM visualizacoes WHERE recomendacao_id = ?').run(recId);
      }
      db.prepare('DELETE FROM recomendacoes WHERE destinatario_grupo_id = ?').run(grupoId);
      db.prepare('DELETE FROM mensagens_grupo WHERE grupo_id = ?').run(grupoId);
      db.prepare('DELETE FROM membros_grupo WHERE grupo_id = ?').run(grupoId);
      db.prepare('DELETE FROM grupos WHERE id = ?').run(grupoId);
    }

    const recsDoUsuario = db
      .prepare('SELECT id FROM recomendacoes WHERE remetente_id = ? OR destinatario_usuario_id = ?')
      .all(userId, userId)
      .map((r) => r.id);
    for (const recId of recsDoUsuario) {
      db.prepare('DELETE FROM curtidas WHERE recomendacao_id = ?').run(recId);
      db.prepare('DELETE FROM comentarios WHERE recomendacao_id = ?').run(recId);
      db.prepare('DELETE FROM visualizacoes WHERE recomendacao_id = ?').run(recId);
    }
    db.prepare('DELETE FROM recomendacoes WHERE remetente_id = ? OR destinatario_usuario_id = ?').run(userId, userId);

    db.prepare('DELETE FROM curtidas WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM comentarios WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM visualizacoes WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM assistidos WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM lista_assistir_depois WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM mensagens_grupo WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM notificacoes WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM membros_grupo WHERE usuario_id = ?').run(userId);
    db.prepare('DELETE FROM amizades WHERE usuario1_id = ? OR usuario2_id = ?').run(userId, userId);
    db.prepare('DELETE FROM usuarios WHERE id = ?').run(userId);
  });

  try {
    excluirConta(req.userId);
    return res.status(204).send();
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

router.get('/search', (req, res) => {
  const q = sanitize(String(req.query.q || ''));
  if (!q || q.length < 2) {
    return res.json({ results: [] });
  }
  const termo = `%${q.toLowerCase()}%`;
  const linhas = db
    .prepare(
      `SELECT id, nome, email, avatar_url, bio FROM usuarios
       WHERE ativo = 1 AND id != ? AND (LOWER(nome) LIKE ? OR LOWER(email) LIKE ?)
       LIMIT 20`
    )
    .all(req.userId, termo, termo);
  return res.json({ results: linhas });
});

// Perfil público de outro usuário (ex.: membro de um grupo em comum).
router.get('/:id', (req, res) => {
  const id = Number(req.params.id);
  const usuario = db
    .prepare('SELECT id, nome, avatar_url, bio, criado_em FROM usuarios WHERE id = ? AND ativo = 1')
    .get(id);
  if (!usuario) return res.status(404).json({ error: 'Usuário não encontrado' });
  return res.json(usuario);
});

// Filmes/séries que um amigo já assistiu — só visível entre amigos aceitos.
router.get('/:id/watched', (req, res) => {
  const id = Number(req.params.id);
  const usuario = db.prepare('SELECT id FROM usuarios WHERE id = ? AND ativo = 1').get(id);
  if (!usuario) return res.status(404).json({ error: 'Usuário não encontrado' });

  const saoAmigos = !!db
    .prepare(
      `SELECT 1 FROM amizades WHERE status = 'aceito' AND
       ((usuario1_id = ? AND usuario2_id = ?) OR (usuario1_id = ? AND usuario2_id = ?))`
    )
    .get(req.userId, id, id, req.userId);
  if (req.userId !== id && !saoAmigos) {
    return res.status(403).json({ error: 'Só é possível ver os assistidos de um amigo' });
  }

  const linhas = db
    .prepare('SELECT * FROM assistidos WHERE usuario_id = ? ORDER BY assistido_em DESC')
    .all(id);
  return res.json({ results: linhas });
});

module.exports = router;
