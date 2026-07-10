const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { validarNomeGrupo, sanitize, validarComentario, ValidationError } = require('../util');
const { notificar } = require('../notify');

const router = express.Router();
router.use(auth);

function ehMembro(grupoId, usuarioId) {
  return !!db
    .prepare('SELECT 1 FROM membros_grupo WHERE grupo_id = ? AND usuario_id = ?')
    .get(grupoId, usuarioId);
}

function ehAmigoAceito(u1, u2) {
  return !!db
    .prepare(
      `SELECT 1 FROM amizades WHERE status = 'aceito' AND
       ((usuario1_id = ? AND usuario2_id = ?) OR (usuario1_id = ? AND usuario2_id = ?))`
    )
    .get(u1, u2, u2, u1);
}

function membroDe(grupoId, usuarioId) {
  return db
    .prepare('SELECT * FROM membros_grupo WHERE grupo_id = ? AND usuario_id = ?')
    .get(grupoId, usuarioId);
}

function ehAdmin(grupoId, usuarioId) {
  const membro = membroDe(grupoId, usuarioId);
  return !!membro && !!membro.admin;
}

// RN-004: qualquer usuário cria grupos; criador é admin.
router.post('/', (req, res) => {
  try {
    const nome = validarNomeGrupo(req.body.nome);
    const descricao = sanitize(String(req.body.descricao || ''));
    const imagemUrl = req.body.imagem_url ? sanitize(String(req.body.imagem_url)) : null;

    const info = db
      .prepare('INSERT INTO grupos (nome, descricao, imagem_url, criador_id, privado) VALUES (?, ?, ?, ?, 1)')
      .run(nome, descricao, imagemUrl, req.userId);

    db.prepare('INSERT INTO membros_grupo (grupo_id, usuario_id, admin) VALUES (?, ?, 1)').run(
      info.lastInsertRowid,
      req.userId
    );

    const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(info.lastInsertRowid);
    return res.status(201).json(grupo);
  } catch (err) {
    if (err.status === 400) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

router.get('/', (req, res) => {
  const linhas = db
    .prepare(
      `SELECT g.* FROM grupos g
       JOIN membros_grupo m ON m.grupo_id = g.id
       WHERE m.usuario_id = ?
       ORDER BY g.criado_em DESC`
    )
    .all(req.userId);
  return res.json({ results: linhas });
});

// RN-004: só membros veem o conteúdo do grupo.
router.get('/:id', (req, res) => {
  const grupoId = Number(req.params.id);
  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });

  if (!ehMembro(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas membros podem ver este grupo' });
  }

  const membros = db
    .prepare(
      `SELECT u.id, u.nome, u.avatar_url, m.admin
       FROM membros_grupo m JOIN usuarios u ON u.id = m.usuario_id
       WHERE m.grupo_id = ?`
    )
    .all(grupoId);

  return res.json({ ...grupo, membros });
});

// Admin edita nome/descrição/foto do grupo.
router.put('/:id', (req, res) => {
  try {
    const grupoId = Number(req.params.id);
    const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
    if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
    if (!ehAdmin(grupoId, req.userId)) {
      return res.status(403).json({ error: 'Apenas administradores podem editar o grupo' });
    }

    const nome = req.body.nome !== undefined ? validarNomeGrupo(req.body.nome) : grupo.nome;
    const descricao =
      req.body.descricao !== undefined ? sanitize(String(req.body.descricao || '')) : grupo.descricao;
    const imagemUrl =
      req.body.imagem_url !== undefined
        ? req.body.imagem_url
          ? sanitize(String(req.body.imagem_url))
          : null
        : grupo.imagem_url;

    db.prepare('UPDATE grupos SET nome = ?, descricao = ?, imagem_url = ? WHERE id = ?').run(
      nome,
      descricao,
      imagemUrl,
      grupoId
    );

    const atualizado = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
    return res.json(atualizado);
  } catch (err) {
    if (err.status === 400) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

// Admin exclui o grupo.
router.delete('/:id', (req, res) => {
  const grupoId = Number(req.params.id);
  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
  if (!ehAdmin(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas administradores podem excluir o grupo' });
  }

  db.prepare('DELETE FROM membros_grupo WHERE grupo_id = ?').run(grupoId);
  db.prepare('DELETE FROM grupos WHERE id = ?').run(grupoId);

  return res.status(204).send();
});

// Admin promove/rebaixa outro membro. Não deixa o grupo sem nenhum admin.
router.put('/:id/members/:usuarioId', (req, res) => {
  const grupoId = Number(req.params.id);
  const usuarioId = Number(req.params.usuarioId);
  const admin = !!req.body.admin;

  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
  if (!ehAdmin(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas administradores podem alterar membros' });
  }

  const membro = membroDe(grupoId, usuarioId);
  if (!membro) return res.status(404).json({ error: 'Usuário não é membro do grupo' });

  if (!admin) {
    const { total: totalAdmins } = db
      .prepare('SELECT COUNT(*) AS total FROM membros_grupo WHERE grupo_id = ? AND admin = 1')
      .get(grupoId);
    if (totalAdmins <= 1 && membro.admin) {
      return res.status(400).json({ error: 'O grupo precisa de pelo menos um administrador' });
    }
  }

  db.prepare('UPDATE membros_grupo SET admin = ? WHERE grupo_id = ? AND usuario_id = ?').run(
    admin ? 1 : 0,
    grupoId,
    usuarioId
  );

  return res.json({ ok: true, admin });
});

// Admin remove um membro do grupo — perde acesso na hora (todo endpoint do
// grupo checa membresia) e é notificado.
router.delete('/:id/members/:usuarioId', (req, res) => {
  const grupoId = Number(req.params.id);
  const usuarioId = Number(req.params.usuarioId);

  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
  if (!ehAdmin(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas administradores podem remover membros' });
  }
  if (usuarioId === req.userId) {
    return res.status(400).json({ error: 'Você não pode remover a si mesmo do grupo' });
  }

  const membro = membroDe(grupoId, usuarioId);
  if (!membro) return res.status(404).json({ error: 'Usuário não é membro do grupo' });

  db.prepare('DELETE FROM membros_grupo WHERE grupo_id = ? AND usuario_id = ?').run(
    grupoId,
    usuarioId
  );

  notificar({
    usuario_id: usuarioId,
    tipo: 'grupo',
    referencia_id: grupoId,
    texto: `Você foi removido do grupo "${grupo.nome}"`,
  });

  return res.status(204).send();
});

// Recomendações do grupo, agregadas por item (mesmo filme/série recomendado
// por mais de uma pessoa vira um único card com todos os recomendadores).
router.get('/:id/recommendations', (req, res) => {
  const grupoId = Number(req.params.id);
  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
  if (!ehMembro(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas membros podem ver as recomendações do grupo' });
  }

  const linhas = db
    .prepare(
      `SELECT r.*, u.id AS remetente_usuario_id, u.nome AS remetente_nome, u.avatar_url AS remetente_avatar_url
       FROM recomendacoes r JOIN usuarios u ON u.id = r.remetente_id
       WHERE r.destinatario_grupo_id = ?
       ORDER BY r.enviado_em DESC`
    )
    .all(grupoId);

  const agrupados = new Map();
  for (const linha of linhas) {
    const chave = `${linha.tipo}-${linha.tmdb_id}`;
    if (!agrupados.has(chave)) {
      agrupados.set(chave, {
        tipo: linha.tipo,
        tmdb_id: linha.tmdb_id,
        titulo: linha.titulo,
        poster_url: linha.poster_url,
        mensagem: linha.mensagem,
        enviado_em: linha.enviado_em,
        recomendadores: [],
        _vistos: new Set(),
      });
    }
    const item = agrupados.get(chave);
    if (!item._vistos.has(linha.remetente_usuario_id)) {
      item._vistos.add(linha.remetente_usuario_id);
      item.recomendadores.push({
        id: linha.remetente_usuario_id,
        nome: linha.remetente_nome,
        avatar_url: linha.remetente_avatar_url,
        // Mensagem desse recomendador específico (não a mais recente do
        // item agregado) — pode ser null se ele não escreveu nada.
        mensagem: linha.mensagem,
      });
    }
  }

  const results = [...agrupados.values()].map(({ _vistos, ...item }) => item);
  return res.json({ results });
});

// Admin adiciona um amigo ao grupo.
router.post('/:id/members', (req, res) => {
  const grupoId = Number(req.params.id);
  const usuarioId = Number(req.body.usuario_id);

  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });

  const membroAtual = db
    .prepare('SELECT * FROM membros_grupo WHERE grupo_id = ? AND usuario_id = ?')
    .get(grupoId, req.userId);
  if (!membroAtual || !membroAtual.admin) {
    return res.status(403).json({ error: 'Apenas administradores podem adicionar membros' });
  }

  if (!usuarioId) return res.status(400).json({ error: 'usuario_id é obrigatório' });

  const novoUsuario = db.prepare('SELECT id FROM usuarios WHERE id = ?').get(usuarioId);
  if (!novoUsuario) return res.status(404).json({ error: 'Usuário não encontrado' });

  if (!ehAmigoAceito(req.userId, usuarioId)) {
    return res.status(400).json({ error: 'Usuário precisa ser seu amigo para ser adicionado' });
  }

  if (ehMembro(grupoId, usuarioId)) {
    return res.status(409).json({ error: 'Usuário já é membro do grupo' });
  }

  db.prepare('INSERT INTO membros_grupo (grupo_id, usuario_id, admin) VALUES (?, ?, 0)').run(
    grupoId,
    usuarioId
  );

  return res.status(201).json({ ok: true });
});

// Chat do grupo — aba separada das recomendações, pra conversar sobre
// qualquer coisa (as recomendações continuam com seus próprios
// comentários, que são sobre um item específico).
router.get('/:id/chat', (req, res) => {
  const grupoId = Number(req.params.id);
  const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
  if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
  if (!ehMembro(grupoId, req.userId)) {
    return res.status(403).json({ error: 'Apenas membros podem ver o chat do grupo' });
  }

  const linhas = db
    .prepare(
      `SELECT m.id, m.texto, m.enviado_em, u.id AS usuario_id, u.nome, u.avatar_url
       FROM mensagens_grupo m JOIN usuarios u ON u.id = m.usuario_id
       WHERE m.grupo_id = ?
       ORDER BY m.enviado_em ASC`
    )
    .all(grupoId);

  const results = linhas.map((l) => ({
    id: l.id,
    texto: l.texto,
    enviado_em: l.enviado_em,
    usuario: { id: l.usuario_id, nome: l.nome, avatar_url: l.avatar_url },
  }));

  return res.json({ results });
});

router.post('/:id/chat', (req, res) => {
  try {
    const grupoId = Number(req.params.id);
    const grupo = db.prepare('SELECT * FROM grupos WHERE id = ?').get(grupoId);
    if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
    if (!ehMembro(grupoId, req.userId)) {
      return res.status(403).json({ error: 'Apenas membros podem enviar mensagens no grupo' });
    }

    const texto = validarComentario(req.body.texto);

    const info = db
      .prepare('INSERT INTO mensagens_grupo (grupo_id, usuario_id, texto) VALUES (?, ?, ?)')
      .run(grupoId, req.userId, texto);

    const usuario = db
      .prepare('SELECT id, nome, avatar_url FROM usuarios WHERE id = ?')
      .get(req.userId);
    const linha = db
      .prepare('SELECT texto, enviado_em FROM mensagens_grupo WHERE id = ?')
      .get(info.lastInsertRowid);

    return res.status(201).json({
      id: info.lastInsertRowid,
      texto: linha.texto,
      enviado_em: linha.enviado_em,
      usuario,
    });
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

module.exports = router;
