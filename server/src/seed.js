// Seed idempotente: limpa e repovoa o banco com dados de exemplo em português.
require('dotenv').config();
const bcrypt = require('bcryptjs');
const db = require('./db');

const SENHA_PADRAO = 'Senha@123';

function posterUrl(path, size = 'w342') {
  return `https://image.tmdb.org/t/p/${size}${path}`;
}

function limparBanco() {
  const tabelas = [
    'notificacoes',
    'assistidos',
    'comentarios',
    'curtidas',
    'recomendacoes',
    'membros_grupo',
    'grupos',
    'amizades',
    'usuarios',
  ];
  for (const t of tabelas) {
    db.prepare(`DELETE FROM ${t}`).run();
  }
  db.prepare(`DELETE FROM sqlite_sequence WHERE name IN (${tabelas.map(() => '?').join(',')})`).run(
    ...tabelas
  );
}

function criarUsuario({ nome, email, avatar_url, bio }) {
  const senha_hash = bcrypt.hashSync(SENHA_PADRAO, 10);
  const info = db
    .prepare(
      `INSERT INTO usuarios (nome, email, senha_hash, avatar_url, bio) VALUES (?, ?, ?, ?, ?)`
    )
    .run(nome, email, senha_hash, avatar_url, bio);
  return info.lastInsertRowid;
}

function criarAmizadeAceita(u1, u2) {
  db.prepare(
    `INSERT INTO amizades (usuario1_id, usuario2_id, status) VALUES (?, ?, 'aceito')`
  ).run(u1, u2);
}

function criarGrupo({ nome, descricao, criador_id, membros }) {
  const info = db
    .prepare(`INSERT INTO grupos (nome, descricao, criador_id, privado) VALUES (?, ?, ?, 1)`)
    .run(nome, descricao, criador_id);
  const grupoId = info.lastInsertRowid;
  for (const usuarioId of membros) {
    db.prepare(`INSERT INTO membros_grupo (grupo_id, usuario_id, admin) VALUES (?, ?, ?)`).run(
      grupoId,
      usuarioId,
      usuarioId === criador_id ? 1 : 0
    );
  }
  return grupoId;
}

function criarRecomendacao({ remetente_id, destinatario_usuario_id, destinatario_grupo_id, tipo, tmdb_id, titulo, poster_url, mensagem, diasAtras = 0 }) {
  const info = db
    .prepare(
      `INSERT INTO recomendacoes
       (remetente_id, destinatario_usuario_id, destinatario_grupo_id, tipo, tmdb_id, titulo, poster_url, mensagem, enviado_em)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, datetime('now', ?))`
    )
    .run(
      remetente_id,
      destinatario_usuario_id || null,
      destinatario_grupo_id || null,
      tipo,
      tmdb_id,
      titulo,
      poster_url,
      mensagem || null,
      `-${diasAtras} days`
    );
  return info.lastInsertRowid;
}

function notificar({ usuario_id, tipo, referencia_id, texto, diasAtras = 0, lida = 0 }) {
  db.prepare(
    `INSERT INTO notificacoes (usuario_id, tipo, referencia_id, texto, lida, gerada_em)
     VALUES (?, ?, ?, ?, ?, datetime('now', ?))`
  ).run(usuario_id, tipo, referencia_id || null, texto, lida, `-${diasAtras} days`);
}

function seed() {
  limparBanco();

  // --- Usuários (todos com senha Senha@123) ---
  const aliceId = criarUsuario({
    nome: 'Alice Souza',
    email: 'alice@example.com',
    avatar_url: 'https://i.pravatar.cc/150?u=alice@example.com',
    bio: 'Apaixonada por ficção científica e cinema de autor.',
  });
  const brunoId = criarUsuario({
    nome: 'Bruno Lima',
    email: 'bruno@example.com',
    avatar_url: 'https://i.pravatar.cc/150?u=bruno@example.com',
    bio: 'Maratonista de séries e fã de terror.',
  });
  const carlaId = criarUsuario({
    nome: 'Carla Mendes',
    email: 'carla@example.com',
    avatar_url: 'https://i.pravatar.cc/150?u=carla@example.com',
    bio: 'Crítica de cinema nas horas vagas.',
  });
  const diegoId = criarUsuario({
    nome: 'Diego Ramos',
    email: 'diego@example.com',
    avatar_url: 'https://i.pravatar.cc/150?u=diego@example.com',
    bio: 'Curte comédia, ação e um bom documentário.',
  });

  // --- Amizades aceitas (todos amigos entre si) ---
  criarAmizadeAceita(aliceId, brunoId);
  criarAmizadeAceita(aliceId, carlaId);
  criarAmizadeAceita(aliceId, diegoId);
  criarAmizadeAceita(brunoId, carlaId);
  criarAmizadeAceita(carlaId, diegoId);
  criarAmizadeAceita(brunoId, diegoId);

  // --- Grupos ---
  const grupoCinefilos = criarGrupo({
    nome: 'Cinéfilos',
    descricao: 'Recomendações de filmes e séries entre os cinéfilos do grupo.',
    criador_id: aliceId,
    membros: [aliceId, brunoId, carlaId],
  });
  const grupoSeries = criarGrupo({
    nome: 'Séries & Cia',
    descricao: 'Só o que vale a pena maratonar.',
    criador_id: diegoId,
    membros: [diegoId, brunoId],
  });

  // --- Catálogo (tmdb_id reais + poster_path reais do TMDB) ---
  const FIGHT_CLUB = { tipo: 'filme', tmdb_id: 550, titulo: 'Clube da Luta', poster_url: posterUrl('/mCICnh7QBH0gzYaTQChBDDVIKdm.jpg') };
  const INCEPTION = { tipo: 'filme', tmdb_id: 27205, titulo: 'A Origem', poster_url: posterUrl('/9e3Dz7aCANy5aRUQF745IlNloJ1.jpg') };
  const STRANGER_THINGS = { tipo: 'serie', tmdb_id: 66732, titulo: 'Stranger Things', poster_url: posterUrl('/twfKp60THrcOIep9sjHODOOfO8d.jpg') };
  const BREAKING_BAD = { tipo: 'serie', tmdb_id: 1396, titulo: 'Breaking Bad', poster_url: posterUrl('/hGwm9Cj3CdbJIqQWNExQqiYmCd4.jpg') };
  const PARASITE = { tipo: 'filme', tmdb_id: 496243, titulo: 'Parasita', poster_url: posterUrl('/igw938inb6Fy0YVcwIyxQ7Lu5FO.jpg') };
  const DARK_KNIGHT = { tipo: 'filme', tmdb_id: 155, titulo: 'Batman: O Cavaleiro das Trevas', poster_url: posterUrl('/4lj1ikfsSmMZNyfdi8R8Tv5tsgb.jpg') };
  const THE_OFFICE = { tipo: 'serie', tmdb_id: 2316, titulo: 'The Office', poster_url: posterUrl('/e7BoS8uUnew9ioS6reqtK9matqy.jpg') };
  const INTERSTELLAR = { tipo: 'filme', tmdb_id: 157336, titulo: 'Interestelar', poster_url: posterUrl('/6ricSDD83BClJsFdGB6x7cM0MFQ.jpg') };

  // --- Recomendações (~8) ---
  const rec1 = criarRecomendacao({
    ...FIGHT_CLUB,
    remetente_id: aliceId,
    destinatario_usuario_id: brunoId,
    mensagem: 'Você precisa ver esse clássico!',
    diasAtras: 3,
  });
  const rec2 = criarRecomendacao({
    ...INCEPTION,
    remetente_id: brunoId,
    destinatario_usuario_id: aliceId,
    mensagem: 'Mind blowing, assiste com calma.',
    diasAtras: 2,
  });
  const rec3 = criarRecomendacao({
    ...STRANGER_THINGS,
    remetente_id: carlaId,
    destinatario_grupo_id: grupoCinefilos,
    mensagem: 'Maratona perfeita pro fim de semana.',
    diasAtras: 4,
  });
  const rec4 = criarRecomendacao({
    ...BREAKING_BAD,
    remetente_id: diegoId,
    destinatario_usuario_id: aliceId,
    mensagem: 'Melhor série de todos os tempos, sem exagero.',
    diasAtras: 1,
  });
  const rec5 = criarRecomendacao({
    ...PARASITE,
    remetente_id: aliceId,
    destinatario_grupo_id: grupoCinefilos,
    mensagem: 'Ganhou o Oscar e é incrível.',
    diasAtras: 5,
  });
  const rec6 = criarRecomendacao({
    ...DARK_KNIGHT,
    remetente_id: brunoId,
    destinatario_usuario_id: carlaId,
    mensagem: 'O melhor Batman, sem discussão.',
    diasAtras: 2,
  });
  const rec7 = criarRecomendacao({
    ...THE_OFFICE,
    remetente_id: carlaId,
    destinatario_usuario_id: diegoId,
    mensagem: 'Pra dar risada depois de um dia difícil.',
    diasAtras: 1,
  });
  const rec8 = criarRecomendacao({
    ...INTERSTELLAR,
    remetente_id: diegoId,
    destinatario_grupo_id: grupoSeries,
    mensagem: 'Leva lenço, essa emociona.',
    diasAtras: 6,
  });

  // --- Curtidas ---
  const curtir = db.prepare('INSERT INTO curtidas (usuario_id, recomendacao_id) VALUES (?, ?)');
  curtir.run(brunoId, rec1);
  curtir.run(carlaId, rec1);
  curtir.run(aliceId, rec2);
  curtir.run(brunoId, rec3);
  curtir.run(carlaId, rec4);
  curtir.run(brunoId, rec5);
  curtir.run(carlaId, rec6);
  curtir.run(diegoId, rec7);

  // --- Comentários ---
  const comentar = db.prepare(
    'INSERT INTO comentarios (usuario_id, recomendacao_id, texto) VALUES (?, ?, ?)'
  );
  comentar.run(brunoId, rec1, 'Já assisti três vezes, obra-prima!');
  comentar.run(carlaId, rec1, 'Vou colocar na fila hoje mesmo.');
  comentar.run(aliceId, rec2, 'Nolan nunca decepciona.');
  comentar.run(brunoId, rec3, 'Temporada nova tá incrível.');
  comentar.run(aliceId, rec4, 'Walter White é inesquecível.');
  comentar.run(carlaId, rec5, 'Roteiro impecável, merece o Oscar.');
  comentar.run(diegoId, rec6, 'Heath Ledger merecia mesmo o prêmio.');

  // --- Assistidos ---
  const assistir = db.prepare(
    `INSERT INTO assistidos (usuario_id, tipo, tmdb_id, titulo, poster_url, nota) VALUES (?, ?, ?, ?, ?, ?)`
  );
  assistir.run(brunoId, FIGHT_CLUB.tipo, FIGHT_CLUB.tmdb_id, FIGHT_CLUB.titulo, FIGHT_CLUB.poster_url, 5);
  assistir.run(aliceId, INCEPTION.tipo, INCEPTION.tmdb_id, INCEPTION.titulo, INCEPTION.poster_url, 5);
  assistir.run(carlaId, STRANGER_THINGS.tipo, STRANGER_THINGS.tmdb_id, STRANGER_THINGS.titulo, STRANGER_THINGS.poster_url, 4);
  assistir.run(diegoId, DARK_KNIGHT.tipo, DARK_KNIGHT.tmdb_id, DARK_KNIGHT.titulo, DARK_KNIGHT.poster_url, 5);
  assistir.run(aliceId, PARASITE.tipo, PARASITE.tmdb_id, PARASITE.titulo, PARASITE.poster_url, 5);

  // --- Notificações ---
  notificar({ usuario_id: brunoId, tipo: 'recomendacao', referencia_id: rec1, texto: 'Alice Souza recomendou "Clube da Luta" para você', diasAtras: 3 });
  notificar({ usuario_id: brunoId, tipo: 'comentario', referencia_id: rec1, texto: 'Carla Mendes comentou em sua recomendação de "Clube da Luta"', diasAtras: 2, lida: 1 });
  notificar({ usuario_id: aliceId, tipo: 'recomendacao', referencia_id: rec2, texto: 'Bruno Lima recomendou "A Origem" para você', diasAtras: 2 });
  notificar({ usuario_id: aliceId, tipo: 'curtida', referencia_id: rec2, texto: 'Alice Souza curtiu sua recomendação de "A Origem"', diasAtras: 1, lida: 1 });
  notificar({ usuario_id: brunoId, tipo: 'recomendacao', referencia_id: rec3, texto: 'Carla Mendes recomendou "Stranger Things" no grupo', diasAtras: 4 });
  notificar({ usuario_id: carlaId, tipo: 'recomendacao', referencia_id: rec3, texto: 'Carla Mendes recomendou "Stranger Things" no grupo', diasAtras: 4, lida: 1 });
  notificar({ usuario_id: aliceId, tipo: 'recomendacao', referencia_id: rec4, texto: 'Diego Ramos recomendou "Breaking Bad" para você', diasAtras: 1 });
  notificar({ usuario_id: carlaId, tipo: 'recomendacao', referencia_id: rec6, texto: 'Bruno Lima recomendou "Batman: O Cavaleiro das Trevas" para você', diasAtras: 2 });
  notificar({ usuario_id: diegoId, tipo: 'recomendacao', referencia_id: rec7, texto: 'Carla Mendes recomendou "The Office" para você', diasAtras: 1 });
  notificar({ usuario_id: aliceId, tipo: 'amizade', referencia_id: null, texto: 'Diego Ramos aceitou seu convite de amizade', diasAtras: 10, lida: 1 });

  console.log('Seed concluído com sucesso:');
  console.log(`  Usuários: alice@example.com, bruno@example.com, carla@example.com, diego@example.com (senha: ${SENHA_PADRAO})`);
  console.log(`  Grupos: Cinéfilos (#${grupoCinefilos}), Séries & Cia (#${grupoSeries})`);
  console.log('  Recomendações criadas: 8');
}

seed();
