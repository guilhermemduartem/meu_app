const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { notificar } = require('../notify');

const router = express.Router();
router.use(auth);

function buscarAmizade(u1, u2) {
  return db
    .prepare(
      `SELECT * FROM amizades WHERE (usuario1_id = ? AND usuario2_id = ?) OR (usuario1_id = ? AND usuario2_id = ?)`
    )
    .get(u1, u2, u2, u1);
}

// RN-003: convite de amizade; não pode adicionar a si mesmo; pendente até aceitar.
router.post('/request', (req, res) => {
  const toUserId = Number(req.body.to_user_id);
  if (!toUserId) return res.status(400).json({ error: 'to_user_id é obrigatório' });
  if (toUserId === req.userId) {
    return res.status(400).json({ error: 'Não é possível adicionar a si mesmo' });
  }

  const destino = db.prepare('SELECT * FROM usuarios WHERE id = ?').get(toUserId);
  if (!destino) return res.status(404).json({ error: 'Usuário não encontrado' });

  const existente = buscarAmizade(req.userId, toUserId);
  if (existente) {
    return res.status(409).json({ error: 'Já existe convite ou amizade entre os usuários' });
  }

  const info = db
    .prepare('INSERT INTO amizades (usuario1_id, usuario2_id, status) VALUES (?, ?, ?)')
    .run(req.userId, toUserId, 'pendente');

  const remetente = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(req.userId);
  notificar({
    usuario_id: toUserId,
    tipo: 'amizade',
    referencia_id: info.lastInsertRowid,
    texto: `${remetente.nome} enviou um convite de amizade`,
  });

  return res.status(201).json({ id: info.lastInsertRowid, status: 'pendente' });
});

router.post('/accept', (req, res) => {
  const fromUserId = Number(req.body.from_user_id);
  if (!fromUserId) return res.status(400).json({ error: 'from_user_id é obrigatório' });

  const amizade = db
    .prepare(`SELECT * FROM amizades WHERE usuario1_id = ? AND usuario2_id = ? AND status = 'pendente'`)
    .get(fromUserId, req.userId);

  if (!amizade) return res.status(404).json({ error: 'Convite não encontrado' });

  db.prepare(`UPDATE amizades SET status = 'aceito' WHERE id = ?`).run(amizade.id);

  const aceitante = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(req.userId);
  notificar({
    usuario_id: fromUserId,
    tipo: 'amizade',
    referencia_id: amizade.id,
    texto: `${aceitante.nome} aceitou seu convite de amizade`,
  });

  return res.json({ id: amizade.id, status: 'aceito' });
});

router.get('/', (req, res) => {
  const linhas = db
    .prepare(
      `SELECT u.id, u.nome, u.email, u.avatar_url, u.bio
       FROM amizades a
       JOIN usuarios u ON u.id = CASE WHEN a.usuario1_id = ? THEN a.usuario2_id ELSE a.usuario1_id END
       WHERE (a.usuario1_id = ? OR a.usuario2_id = ?) AND a.status = 'aceito'`
    )
    .all(req.userId, req.userId, req.userId);
  return res.json({ results: linhas });
});

router.get('/pending', (req, res) => {
  const linhas = db
    .prepare(
      `SELECT a.id, u.id AS usuario_id, u.nome, u.email, u.avatar_url, a.criado_em
       FROM amizades a
       JOIN usuarios u ON u.id = a.usuario1_id
       WHERE a.usuario2_id = ? AND a.status = 'pendente'`
    )
    .all(req.userId);
  return res.json({ results: linhas });
});

// Exclui a amizade (funciona nos dois sentidos).
router.delete('/:usuarioId', (req, res) => {
  const outroId = Number(req.params.usuarioId);
  if (!outroId) return res.status(400).json({ error: 'usuarioId inválido' });

  const amizade = buscarAmizade(req.userId, outroId);
  if (!amizade) return res.status(404).json({ error: 'Amizade não encontrada' });

  db.prepare('DELETE FROM amizades WHERE id = ?').run(amizade.id);
  return res.status(204).send();
});

// Bloqueia o usuário: marca a amizade (ou cria um registro) como
// 'bloqueado', registrando quem bloqueou. Enquanto bloqueada, o outro lado
// não pode reenviar convite (RN-003 já impede duplicidade via buscarAmizade).
router.post('/:usuarioId/block', (req, res) => {
  const outroId = Number(req.params.usuarioId);
  if (!outroId) return res.status(400).json({ error: 'usuarioId inválido' });
  if (outroId === req.userId) {
    return res.status(400).json({ error: 'Não é possível bloquear a si mesmo' });
  }

  const destino = db.prepare('SELECT id FROM usuarios WHERE id = ?').get(outroId);
  if (!destino) return res.status(404).json({ error: 'Usuário não encontrado' });

  const existente = buscarAmizade(req.userId, outroId);
  if (existente) {
    db.prepare(`UPDATE amizades SET status = 'bloqueado', bloqueado_por = ? WHERE id = ?`).run(
      req.userId,
      existente.id
    );
  } else {
    db.prepare(
      `INSERT INTO amizades (usuario1_id, usuario2_id, status, bloqueado_por) VALUES (?, ?, 'bloqueado', ?)`
    ).run(req.userId, outroId, req.userId);
  }

  return res.json({ ok: true, status: 'bloqueado' });
});

module.exports = router;
