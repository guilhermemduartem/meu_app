const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');

const router = express.Router();
router.use(auth);

router.get('/', (req, res) => {
  const linhas = db
    .prepare('SELECT * FROM notificacoes WHERE usuario_id = ? ORDER BY gerada_em DESC')
    .all(req.userId);
  return res.json({ results: linhas });
});

router.post('/read', (req, res) => {
  db.prepare('UPDATE notificacoes SET lida = 1 WHERE usuario_id = ? AND lida = 0').run(req.userId);
  return res.json({ ok: true });
});

// Só o dono pode excluir a própria notificação.
router.delete('/:id', (req, res) => {
  const id = Number(req.params.id);
  const notificacao = db.prepare('SELECT * FROM notificacoes WHERE id = ?').get(id);
  if (!notificacao || notificacao.usuario_id !== req.userId) {
    return res.status(404).json({ error: 'Notificação não encontrada' });
  }
  db.prepare('DELETE FROM notificacoes WHERE id = ?').run(id);
  return res.status(204).send();
});

module.exports = router;
