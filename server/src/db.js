const path = require('path');
const Database = require('better-sqlite3');

const DB_PATH = path.join(__dirname, '..', 'data.db');

const db = new Database(DB_PATH);

db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

// Migração idempotente: cria todas as tabelas do modelo de dados se ainda não existirem.
db.exec(`
CREATE TABLE IF NOT EXISTS usuarios (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nome TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  senha_hash TEXT NOT NULL,
  avatar_url TEXT,
  bio TEXT,
  idioma TEXT NOT NULL DEFAULT 'pt-BR',
  criado_em TEXT NOT NULL DEFAULT (datetime('now')),
  atualizado_em TEXT NOT NULL DEFAULT (datetime('now')),
  ativo INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS amizades (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario1_id INTEGER NOT NULL REFERENCES usuarios(id),
  usuario2_id INTEGER NOT NULL REFERENCES usuarios(id),
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente','aceito','bloqueado')),
  bloqueado_por INTEGER REFERENCES usuarios(id),
  criado_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS grupos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nome TEXT NOT NULL,
  descricao TEXT,
  imagem_url TEXT,
  criador_id INTEGER NOT NULL REFERENCES usuarios(id),
  privado INTEGER NOT NULL DEFAULT 1,
  criado_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS membros_grupo (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  grupo_id INTEGER NOT NULL REFERENCES grupos(id),
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  admin INTEGER NOT NULL DEFAULT 0,
  inserido_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS recomendacoes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  remetente_id INTEGER NOT NULL REFERENCES usuarios(id),
  destinatario_usuario_id INTEGER REFERENCES usuarios(id),
  destinatario_grupo_id INTEGER REFERENCES grupos(id),
  tipo TEXT NOT NULL CHECK (tipo IN ('filme','serie','episodio','video')),
  tmdb_id INTEGER NOT NULL,
  titulo TEXT NOT NULL,
  poster_url TEXT,
  mensagem TEXT,
  enviado_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS curtidas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  recomendacao_id INTEGER NOT NULL REFERENCES recomendacoes(id),
  curtido_em TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(usuario_id, recomendacao_id)
);

CREATE TABLE IF NOT EXISTS comentarios (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  recomendacao_id INTEGER NOT NULL REFERENCES recomendacoes(id),
  texto TEXT NOT NULL,
  publicado_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS assistidos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  tipo TEXT NOT NULL CHECK (tipo IN ('filme','serie','episodio','video')),
  tmdb_id INTEGER NOT NULL,
  titulo TEXT NOT NULL,
  poster_url TEXT,
  nota INTEGER,
  assistido_em TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(usuario_id, tipo, tmdb_id)
);

CREATE TABLE IF NOT EXISTS visualizacoes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  recomendacao_id INTEGER NOT NULL REFERENCES recomendacoes(id),
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  visualizado_em TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(recomendacao_id, usuario_id)
);

CREATE TABLE IF NOT EXISTS notificacoes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  tipo TEXT NOT NULL CHECK (tipo IN ('recomendacao','comentario','curtida','amizade','grupo')),
  referencia_id INTEGER,
  texto TEXT NOT NULL,
  lida INTEGER NOT NULL DEFAULT 0,
  gerada_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS mensagens_grupo (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  grupo_id INTEGER NOT NULL REFERENCES grupos(id),
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  texto TEXT NOT NULL,
  enviado_em TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS lista_assistir_depois (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  tipo TEXT NOT NULL CHECK (tipo IN ('filme','serie','episodio','video')),
  tmdb_id INTEGER NOT NULL,
  titulo TEXT NOT NULL,
  poster_url TEXT,
  criado_em TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(usuario_id, tipo, tmdb_id)
);

CREATE TABLE IF NOT EXISTS nao_assistir (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
  tipo TEXT NOT NULL CHECK (tipo IN ('filme','serie','episodio','video')),
  tmdb_id INTEGER NOT NULL,
  titulo TEXT NOT NULL,
  poster_url TEXT,
  motivo TEXT NOT NULL,
  criado_em TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(usuario_id, tipo, tmdb_id)
);

CREATE INDEX IF NOT EXISTS idx_amizades_par ON amizades(usuario1_id, usuario2_id);
CREATE INDEX IF NOT EXISTS idx_recomendacoes_dest_usuario ON recomendacoes(destinatario_usuario_id);
CREATE INDEX IF NOT EXISTS idx_recomendacoes_dest_grupo ON recomendacoes(destinatario_grupo_id);
CREATE INDEX IF NOT EXISTS idx_recomendacoes_remetente ON recomendacoes(remetente_id);
CREATE INDEX IF NOT EXISTS idx_membros_grupo_grupo ON membros_grupo(grupo_id);
CREATE INDEX IF NOT EXISTS idx_membros_grupo_usuario ON membros_grupo(usuario_id);
CREATE INDEX IF NOT EXISTS idx_notificacoes_usuario ON notificacoes(usuario_id);
CREATE INDEX IF NOT EXISTS idx_comentarios_recomendacao ON comentarios(recomendacao_id);
CREATE INDEX IF NOT EXISTS idx_curtidas_recomendacao ON curtidas(recomendacao_id);
CREATE INDEX IF NOT EXISTS idx_visualizacoes_recomendacao ON visualizacoes(recomendacao_id);
CREATE INDEX IF NOT EXISTS idx_mensagens_grupo_grupo ON mensagens_grupo(grupo_id);
CREATE INDEX IF NOT EXISTS idx_lista_assistir_depois_usuario ON lista_assistir_depois(usuario_id);
`);

// Migração: `usuarios` ganhou a coluna `idioma` depois da tabela já existir
// em bancos criados antes disso.
try {
  db.exec("ALTER TABLE usuarios ADD COLUMN idioma TEXT NOT NULL DEFAULT 'pt-BR'");
} catch (err) {
  // Coluna já existe — ALTER TABLE não suporta IF NOT EXISTS no SQLite.
}

// Migração: `assistidos` ganhou um texto de avaliação (distinto de
// comentário) depois da tabela já existir em bancos criados antes disso.
try {
  db.exec('ALTER TABLE assistidos ADD COLUMN avaliacao_texto TEXT');
} catch (err) {
  // Coluna já existe — ALTER TABLE não suporta IF NOT EXISTS no SQLite.
}

// Migração: `notificacoes.tipo` ganhou o valor 'grupo' (removido do grupo)
// depois da tabela já existir com o CHECK antigo. SQLite não permite alterar
// CHECK via ALTER TABLE, então recria a tabela preservando os dados.
const notificacoesSchema = db
  .prepare("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'notificacoes'")
  .get();
if (notificacoesSchema && !notificacoesSchema.sql.includes("'grupo'")) {
  db.exec(`
    ALTER TABLE notificacoes RENAME TO notificacoes_old;
    CREATE TABLE notificacoes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
      tipo TEXT NOT NULL CHECK (tipo IN ('recomendacao','comentario','curtida','amizade','grupo')),
      referencia_id INTEGER,
      texto TEXT NOT NULL,
      lida INTEGER NOT NULL DEFAULT 0,
      gerada_em TEXT NOT NULL DEFAULT (datetime('now'))
    );
    INSERT INTO notificacoes SELECT * FROM notificacoes_old;
    DROP TABLE notificacoes_old;
    CREATE INDEX IF NOT EXISTS idx_notificacoes_usuario ON notificacoes(usuario_id);
  `);
}

// Migração: `amizades.status` ganhou o valor 'bloqueado' + coluna
// `bloqueado_por`, depois da tabela já existir com o CHECK antigo. SQLite
// não permite alterar CHECK via ALTER TABLE, então recria a tabela
// preservando os dados.
const amizadesSchema = db
  .prepare("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'amizades'")
  .get();
if (amizadesSchema && !amizadesSchema.sql.includes("'bloqueado'")) {
  db.exec(`
    ALTER TABLE amizades RENAME TO amizades_old;
    CREATE TABLE amizades (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      usuario1_id INTEGER NOT NULL REFERENCES usuarios(id),
      usuario2_id INTEGER NOT NULL REFERENCES usuarios(id),
      status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente','aceito','bloqueado')),
      bloqueado_por INTEGER REFERENCES usuarios(id),
      criado_em TEXT NOT NULL DEFAULT (datetime('now'))
    );
    INSERT INTO amizades (id, usuario1_id, usuario2_id, status, criado_em)
      SELECT id, usuario1_id, usuario2_id, status, criado_em FROM amizades_old;
    DROP TABLE amizades_old;
    CREATE INDEX IF NOT EXISTS idx_amizades_par ON amizades(usuario1_id, usuario2_id);
  `);
}

// Migração: `recomendacoes` ganhou `nota_media` (nota do TMDB no momento do
// envio, denormalizada como `titulo`/`poster_url` — o feed do Início não
// pode depender de uma chamada nova ao TMDB só pra mostrar a nota).
try {
  db.exec('ALTER TABLE recomendacoes ADD COLUMN nota_media REAL');
} catch (err) {
  // Coluna já existe — ALTER TABLE não suporta IF NOT EXISTS no SQLite.
}

module.exports = db;
