const express = require('express');
const db = require('../db');
const { auth } = require('../middleware/auth');
const { validarMensagem, validarComentario, sanitize, ValidationError } = require('../util');
const { notificar } = require('../notify');

const router = express.Router();
router.use(auth);

const TIPOS_VALIDOS = ['filme', 'serie', 'episodio', 'video'];
const LIMITE_DIARIO = 20;

function ehMembroGrupo(grupoId, usuarioId) {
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

// RN-009: só o remetente e destinatários (ou membros do grupo) podem ver/curtir/comentar.
function podeAcessar(userId, rec) {
  if (rec.remetente_id === userId) return true;
  if (rec.destinatario_usuario_id && rec.destinatario_usuario_id === userId) return true;
  if (rec.destinatario_grupo_id && ehMembroGrupo(rec.destinatario_grupo_id, userId)) return true;
  return false;
}

function buscarRecomendacao(id) {
  return db.prepare('SELECT * FROM recomendacoes WHERE id = ?').get(id);
}

// RN-005/006/007
router.post('/', (req, res) => {
  try {
    const { tipo, tmdb_id, titulo, poster_url, to_user_id, to_group_id } = req.body;

    if (!TIPOS_VALIDOS.includes(tipo)) {
      return res.status(400).json({ error: 'Tipo inválido' });
    }
    const tmdbId = Number(tmdb_id);
    if (!tmdbId) {
      return res.status(400).json({ error: 'tmdb_id é obrigatório' });
    }
    const tituloLimpo = sanitize(String(titulo || ''));
    if (!tituloLimpo) {
      return res.status(400).json({ error: 'titulo é obrigatório' });
    }
    const mensagem = validarMensagem(req.body.mensagem);
    const posterUrl = poster_url ? sanitize(String(poster_url)) : null;
    const notaMedia =
      req.body.nota_media !== undefined && req.body.nota_media !== null && req.body.nota_media !== ''
        ? Number(req.body.nota_media)
        : null;

    // RN-005: um destinatário — amigo OU grupo, nunca ambos.
    const temUsuario = to_user_id !== undefined && to_user_id !== null && to_user_id !== '';
    const temGrupo = to_group_id !== undefined && to_group_id !== null && to_group_id !== '';
    if (temUsuario === temGrupo) {
      return res.status(400).json({ error: 'Informe exatamente um destinatário: amigo ou grupo' });
    }

    let destUserId = null;
    let destGroupId = null;

    if (temUsuario) {
      destUserId = Number(to_user_id);
      if (destUserId === req.userId) {
        return res.status(400).json({ error: 'Não é possível recomendar para si mesmo' });
      }
      const destino = db.prepare('SELECT id FROM usuarios WHERE id = ?').get(destUserId);
      if (!destino) return res.status(404).json({ error: 'Destinatário não encontrado' });
      if (!ehAmigoAceito(req.userId, destUserId)) {
        return res.status(400).json({ error: 'Destinatário precisa ser seu amigo' });
      }
    } else {
      destGroupId = Number(to_group_id);
      const grupo = db.prepare('SELECT id FROM grupos WHERE id = ?').get(destGroupId);
      if (!grupo) return res.status(404).json({ error: 'Grupo não encontrado' });
      if (!ehMembroGrupo(destGroupId, req.userId)) {
        return res.status(400).json({ error: 'Você precisa ser membro do grupo' });
      }
    }

    // RN-007: máx. 20 recomendações/dia por usuário.
    const { total: enviadasHoje } = db
      .prepare(
        `SELECT COUNT(*) AS total FROM recomendacoes
         WHERE remetente_id = ? AND enviado_em >= datetime('now', '-1 day')`
      )
      .get(req.userId);
    if (enviadasHoje >= LIMITE_DIARIO) {
      return res.status(429).json({ error: 'Limite diário de 20 recomendações atingido' });
    }

    // RN-006: mesmo item não pode ser recomendado ao mesmo destinatário em < 24h.
    const duplicada = db
      .prepare(
        `SELECT id FROM recomendacoes
         WHERE remetente_id = ? AND tipo = ? AND tmdb_id = ?
           AND (destinatario_usuario_id IS ? ) AND (destinatario_grupo_id IS ?)
           AND enviado_em >= datetime('now', '-1 day')`
      )
      .get(req.userId, tipo, tmdbId, destUserId, destGroupId);
    if (duplicada) {
      return res.status(409).json({ error: 'Este item já foi recomendado a este destinatário nas últimas 24 horas' });
    }

    const info = db
      .prepare(
        `INSERT INTO recomendacoes
         (remetente_id, destinatario_usuario_id, destinatario_grupo_id, tipo, tmdb_id, titulo, poster_url, mensagem, nota_media)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .run(req.userId, destUserId, destGroupId, tipo, tmdbId, tituloLimpo, posterUrl, mensagem, notaMedia);

    const remetente = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(req.userId);

    // RN-011: notifica destinatário(s) sobre nova recomendação.
    if (destUserId) {
      notificar({
        usuario_id: destUserId,
        tipo: 'recomendacao',
        referencia_id: info.lastInsertRowid,
        texto: `${remetente.nome} recomendou "${tituloLimpo}" para você`,
      });
    } else {
      const membros = db
        .prepare('SELECT usuario_id FROM membros_grupo WHERE grupo_id = ? AND usuario_id != ?')
        .all(destGroupId, req.userId);
      for (const m of membros) {
        notificar({
          usuario_id: m.usuario_id,
          tipo: 'recomendacao',
          referencia_id: info.lastInsertRowid,
          texto: `${remetente.nome} recomendou "${tituloLimpo}" no grupo`,
        });
      }
    }

    const criada = buscarRecomendacao(info.lastInsertRowid);
    return res.status(201).json(criada);
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

function montarItem(row, userId) {
  const curtidas_count = db
    .prepare('SELECT COUNT(*) AS total FROM curtidas WHERE recomendacao_id = ?')
    .get(row.id).total;
  const comentarios_count = db
    .prepare('SELECT COUNT(*) AS total FROM comentarios WHERE recomendacao_id = ?')
    .get(row.id).total;
  const curtiu_eu = !!db
    .prepare('SELECT 1 FROM curtidas WHERE recomendacao_id = ? AND usuario_id = ?')
    .get(row.id, userId);

  const remetente = db
    .prepare('SELECT id, nome, avatar_url FROM usuarios WHERE id = ?')
    .get(row.remetente_id);

  let destino;
  if (row.destinatario_usuario_id) {
    const u = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(row.destinatario_usuario_id);
    destino = { tipo: 'usuario', nome: u ? u.nome : null };
  } else {
    const g = db.prepare('SELECT nome FROM grupos WHERE id = ?').get(row.destinatario_grupo_id);
    destino = { tipo: 'grupo', nome: g ? g.nome : null };
  }

  // Já assistido por algum destinatário (o único amigo, ou algum membro do
  // grupo além do remetente)? Usado pra destacar "Enviadas" no perfil.
  const destinatarios = destinatariosDaRecomendacao(row);
  const assistidoPeloDestino = destinatarios.length
    ? !!db
        .prepare(
          `SELECT 1 FROM assistidos
           WHERE tipo = ? AND tmdb_id = ? AND usuario_id IN (${destinatarios.map(() => '?').join(',')})`
        )
        .get(row.tipo, row.tmdb_id, ...destinatarios)
    : false;

  return {
    id: row.id,
    tipo: row.tipo,
    tmdb_id: row.tmdb_id,
    titulo: row.titulo,
    poster_url: row.poster_url,
    nota_media: row.nota_media,
    mensagem: row.mensagem,
    enviado_em: row.enviado_em,
    remetente,
    destino,
    curtidas_count,
    comentarios_count,
    curtiu_eu,
    assistido_pelo_destino: assistidoPeloDestino,
  };
}

router.get('/', (req, res) => {
  const grupos = db
    .prepare('SELECT grupo_id FROM membros_grupo WHERE usuario_id = ?')
    .all(req.userId)
    .map((g) => g.grupo_id);

  const gruposPlaceholder = grupos.length ? grupos.map(() => '?').join(',') : null;

  // Início mostra só o que OUTRAS pessoas recomendaram — nunca o que o
  // próprio usuário enviou, nem pra amigo nem pra grupo (mesmo sendo
  // membro do grupo destino). O que ele enviou fica só em "enviadas".
  const recebidasQuery = gruposPlaceholder
    ? `SELECT * FROM recomendacoes
       WHERE (destinatario_usuario_id = ? OR destinatario_grupo_id IN (${gruposPlaceholder}))
         AND remetente_id != ?
       ORDER BY enviado_em DESC`
    : `SELECT * FROM recomendacoes
       WHERE destinatario_usuario_id = ? AND remetente_id != ?
       ORDER BY enviado_em DESC`;
  const recebidasParams = gruposPlaceholder
    ? [req.userId, ...grupos, req.userId]
    : [req.userId, req.userId];

  const recebidas = db.prepare(recebidasQuery).all(...recebidasParams).map((r) => montarItem(r, req.userId));
  const enviadas = db
    .prepare('SELECT * FROM recomendacoes WHERE remetente_id = ? ORDER BY enviado_em DESC')
    .all(req.userId)
    .map((r) => montarItem(r, req.userId));

  return res.json({ recebidas, enviadas });
});

// Destinatários "individuais" de uma recomendação: o único usuário, ou os
// membros do grupo (exceto o remetente) quando o destino é um grupo.
function destinatariosDaRecomendacao(rec) {
  if (rec.destinatario_usuario_id) {
    return [rec.destinatario_usuario_id];
  }
  return db
    .prepare('SELECT usuario_id FROM membros_grupo WHERE grupo_id = ? AND usuario_id != ?')
    .all(rec.destinatario_grupo_id, rec.remetente_id)
    .map((m) => m.usuario_id);
}

router.get('/:id', (req, res) => {
  const id = Number(req.params.id);
  const rec = buscarRecomendacao(id);
  if (!rec) return res.status(404).json({ error: 'Recomendação não encontrada' });
  if (!podeAcessar(req.userId, rec)) {
    return res.status(403).json({ error: 'Sem permissão para ver esta recomendação' });
  }

  // RN-011-ish: registra que o usuário atual visualizou (não conta o
  // remetente vendo a própria recomendação).
  if (req.userId !== rec.remetente_id) {
    db.prepare(
      'INSERT OR IGNORE INTO visualizacoes (recomendacao_id, usuario_id) VALUES (?, ?)'
    ).run(id, req.userId);
  }

  const destinatarios = destinatariosDaRecomendacao(rec);
  const destPlaceholder = destinatarios.length ? destinatarios.map(() => '?').join(',') : null;

  const vistoPor = destPlaceholder
    ? db
        .prepare(
          `SELECT v.visualizado_em, u.id, u.nome, u.avatar_url
           FROM visualizacoes v JOIN usuarios u ON u.id = v.usuario_id
           WHERE v.recomendacao_id = ? AND v.usuario_id IN (${destPlaceholder})
           ORDER BY v.visualizado_em ASC`
        )
        .all(id, ...destinatarios)
        .map((l) => ({
          usuario: { id: l.id, nome: l.nome, avatar_url: l.avatar_url },
          visualizado_em: l.visualizado_em,
        }))
    : [];

  const avaliacoes = destPlaceholder
    ? db
        .prepare(
          `SELECT a.nota, a.avaliacao_texto, a.assistido_em, u.id, u.nome, u.avatar_url
           FROM assistidos a JOIN usuarios u ON u.id = a.usuario_id
           WHERE a.tipo = ? AND a.tmdb_id = ? AND a.usuario_id IN (${destPlaceholder})
           ORDER BY a.assistido_em ASC`
        )
        .all(rec.tipo, rec.tmdb_id, ...destinatarios)
        .map((l) => ({
          usuario: { id: l.id, nome: l.nome, avatar_url: l.avatar_url },
          nota: l.nota,
          texto: l.avaliacao_texto,
          assistido_em: l.assistido_em,
        }))
    : [];

  return res.json({ ...montarItem(rec, req.userId), visto_por: vistoPor, avaliacoes });
});

router.post('/:id/like', (req, res) => {
  const id = Number(req.params.id);
  const rec = buscarRecomendacao(id);
  if (!rec) return res.status(404).json({ error: 'Recomendação não encontrada' });
  if (!podeAcessar(req.userId, rec)) {
    return res.status(403).json({ error: 'Sem permissão para interagir com esta recomendação' });
  }

  const existente = db
    .prepare('SELECT * FROM curtidas WHERE recomendacao_id = ? AND usuario_id = ?')
    .get(id, req.userId);

  let curtiu;
  if (existente) {
    db.prepare('DELETE FROM curtidas WHERE id = ?').run(existente.id);
    curtiu = false;
  } else {
    db.prepare('INSERT INTO curtidas (usuario_id, recomendacao_id) VALUES (?, ?)').run(req.userId, id);
    curtiu = true;

    // RN-011: notifica o remetente da recomendação (exceto se ele mesmo curtiu).
    if (rec.remetente_id !== req.userId) {
      const quem = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(req.userId);
      notificar({
        usuario_id: rec.remetente_id,
        tipo: 'curtida',
        referencia_id: id,
        texto: `${quem.nome} curtiu sua recomendação de "${rec.titulo}"`,
      });
    }
  }

  const curtidas_count = db
    .prepare('SELECT COUNT(*) AS total FROM curtidas WHERE recomendacao_id = ?')
    .get(id).total;

  return res.json({ curtiu, curtidas_count });
});

router.get('/:id/comments', (req, res) => {
  const id = Number(req.params.id);
  const rec = buscarRecomendacao(id);
  if (!rec) return res.status(404).json({ error: 'Recomendação não encontrada' });
  if (!podeAcessar(req.userId, rec)) {
    return res.status(403).json({ error: 'Sem permissão para ver esta recomendação' });
  }

  const linhas = db
    .prepare(
      `SELECT c.texto, c.publicado_em, u.id AS usuario_id, u.nome, u.avatar_url
       FROM comentarios c JOIN usuarios u ON u.id = c.usuario_id
       WHERE c.recomendacao_id = ?
       ORDER BY c.publicado_em ASC`
    )
    .all(id);

  const results = linhas.map((l) => ({
    usuario: { id: l.usuario_id, nome: l.nome, avatar_url: l.avatar_url },
    texto: l.texto,
    publicado_em: l.publicado_em,
  }));

  return res.json({ results });
});

router.post('/:id/comments', (req, res) => {
  try {
    const id = Number(req.params.id);
    const rec = buscarRecomendacao(id);
    if (!rec) return res.status(404).json({ error: 'Recomendação não encontrada' });
    if (!podeAcessar(req.userId, rec)) {
      return res.status(403).json({ error: 'Sem permissão para comentar nesta recomendação' });
    }

    const texto = validarComentario(req.body.texto);

    const info = db
      .prepare('INSERT INTO comentarios (usuario_id, recomendacao_id, texto) VALUES (?, ?, ?)')
      .run(req.userId, id, texto);

    // RN-011: notifica o remetente da recomendação (exceto se ele mesmo comentou).
    if (rec.remetente_id !== req.userId) {
      const quem = db.prepare('SELECT nome FROM usuarios WHERE id = ?').get(req.userId);
      notificar({
        usuario_id: rec.remetente_id,
        tipo: 'comentario',
        referencia_id: id,
        texto: `${quem.nome} comentou em sua recomendação de "${rec.titulo}"`,
      });
    }

    const usuario = db.prepare('SELECT id, nome, avatar_url FROM usuarios WHERE id = ?').get(req.userId);
    const comentario = db.prepare('SELECT texto, publicado_em FROM comentarios WHERE id = ?').get(info.lastInsertRowid);

    return res.status(201).json({ usuario, texto: comentario.texto, publicado_em: comentario.publicado_em });
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

module.exports = router;
