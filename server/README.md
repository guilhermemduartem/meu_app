# Backend — App de Recomendações de Filmes/Séries entre Amigos

Node.js + Express + `better-sqlite3` (sem ORM). Implementa a especificação em
`../docs/ESPECIFICACAO.md`.

## Configuração

1. Copie `.env.example` para `.env` (já existe um `.env` funcional neste repo,
   com `JWT_SECRET` gerado e `TMDB_API_KEY` como placeholder):

   ```
   TMDB_API_KEY=coloque_sua_chave_aqui
   JWT_SECRET=uma_string_aleatoria_longa
   PORT=3000
   ```

2. Obtenha uma chave gratuita em https://www.themoviedb.org/settings/api e
   coloque em `TMDB_API_KEY`. Sem isso, os endpoints `/api/search/multi`,
   `/api/movie/:id`, `/api/tv/:id` e `/api/tv/:id/season/:n` respondem
   `502 { "error": "TMDB indisponível — configure TMDB_API_KEY em server/.env" }`.

## Rodando

```bash
npm install
npm run seed   # popula o banco (server/data.db) com dados de exemplo — idempotente
npm start      # sobe o servidor em http://localhost:3000
```

O banco SQLite (`server/data.db`) é criado/migrado automaticamente ao iniciar
(`src/db.js`, `CREATE TABLE IF NOT EXISTS`). `npm run seed` limpa e repovoa
todas as tabelas.

## Usuários de teste

Todos com senha `Senha@123`:

- alice@example.com
- bruno@example.com
- carla@example.com
- diego@example.com

Todos são amigos entre si (amizades aceitas) e participam dos grupos
**Cinéfilos** (Alice, Bruno, Carla) e **Séries & Cia** (Diego, Bruno). O seed
cria ~8 recomendações (com pôsteres reais do TMDB, curtidas, comentários),
alguns itens assistidos e notificações.

## Endpoints

Ver tabela completa em `../docs/ESPECIFICACAO.md`. Health check sem auth:
`GET /api/health` → `{ "ok": true }`.

## Decisões de implementação

- Janelas de "24 horas" (RN-006) e "por dia" (RN-007) são tratadas como
  janelas móveis de 24h (`datetime('now', '-1 day')`), não como dia de
  calendário — comportamento mais previsível e consistente com o texto da
  RN-006.
- Recomendar para um amigo exige amizade aceita entre remetente e
  destinatário; recomendar para um grupo exige que o remetente seja membro.
- `POST /groups/:id/members` exige que quem adiciona seja admin do grupo e
  que o novo membro seja amigo aceito de quem adiciona.
