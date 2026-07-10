const db = require('./db');

const inserir = db.prepare(`
  INSERT INTO notificacoes (usuario_id, tipo, referencia_id, texto)
  VALUES (@usuario_id, @tipo, @referencia_id, @texto)
`);

// RN-011: gera notificação para nova recomendação, comentário, curtida e convite de amizade.
function notificar({ usuario_id, tipo, referencia_id, texto }) {
  inserir.run({ usuario_id, tipo, referencia_id: referencia_id ?? null, texto });
}

module.exports = { notificar };
