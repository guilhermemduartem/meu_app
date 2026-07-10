# Especificação — App de Recomendações de Filmes/Séries entre Amigos

Fonte da verdade para o MVP. App Flutter (`lib/`) + backend Node.js/Express + SQLite (`server/`).

## Visão

Rede social de recomendações de filmes, séries, episódios e vídeos entre amigos e grupos privados.
Fluxo típico: usuário faz login → forma rede de amigos/grupos → pesquisa conteúdo (TMDB via backend) →
envia recomendação a amigo ou grupo → destinatários marcam "assistido", dão nota, curtem e comentam →
notificações informam a atividade.

Público: 15–35 anos, iOS e Android. Concorrentes: Letterboxd, Trakt, IMDb. Diferencial: recomendações
privadas entre conhecidos + UI moderna (tema escuro, Liquid Glass, microanimações).

## Decisões de stack (fixas)

- **Mobile**: Flutter (Material 3, tema ESCURO por padrão), `flutter_riverpod` (estado), `go_router`
  (navegação), `dio` (HTTP), `cached_network_image` (pôsteres), `flutter_secure_storage` (token JWT),
  `shimmer` (skeletons). Versões resolvidas via `flutter pub add`.
- **Backend**: Node.js + Express + `better-sqlite3`, JWT (`jsonwebtoken`), `bcryptjs`. Sem ORM pesado.
- **TMDB**: a chave fica SÓ no backend (`server/.env`, var `TMDB_API_KEY`). O app Flutter nunca fala
  com o TMDB diretamente — usa os endpoints `/api/search/*`, `/api/movie/*`, `/api/tv/*` do backend,
  que fazem proxy e normalizam a resposta. Imagens: URLs completas montadas pelo backend
  (`https://image.tmdb.org/t/p/w342{poster_path}` para listas, `w780` para banners).
- **Base URL do app**: `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:3000/api')`.
  (Android emulador usa `--dart-define=API_BASE_URL=http://10.0.2.2:3000/api`.)
- **Idioma da UI**: português (pt-BR). Conteúdo TMDB pedido com `language=pt-BR`.

## Regras de negócio

- RN-001: só usuários logados acessam funcionalidades (exceto cadastro/login).
- RN-002: e-mail único e válido; senha mín. 8 chars com maiúscula, minúscula, número e símbolo.
- RN-003: convite de amizade por busca de nome/e-mail; pendente até aceitar/rejeitar; não pode adicionar a si mesmo.
- RN-004: qualquer usuário cria grupos; só membros veem o conteúdo; criador é admin.
- RN-005: recomendação tem UM destinatário: amigo OU grupo (nunca ambos); tipos: filme, serie, episodio, video.
- RN-006: mesmo item não pode ser recomendado ao mesmo destinatário em < 24h (HTTP 409).
- RN-007: máx. 20 recomendações/dia por usuário (HTTP 429).
- RN-009: só o remetente e destinatários (ou membros do grupo) veem/curtem/comentam uma recomendação.
- RN-010: "assistido" registra experiência; não bloqueia repetição.
- RN-011: notificações geradas para nova recomendação, comentário, curtida e convite de amizade.
- RN-013: senhas com bcrypt; JWT com expiração de 7 dias; endpoints autenticados exigem `Authorization: Bearer`.

## Validações de campos

| Campo | Regras | Erro |
|---|---|---|
| Nome | obrigatório, 3–60 chars | "Nome muito curto" |
| E-mail | obrigatório, formato válido, <100 chars | "E-mail inválido" |
| Senha | 8–128, 1 maiúsc, 1 minúsc, 1 dígito, 1 símbolo | "Senha fraca" |
| Mensagem (recomendação) | opcional, ≤200 chars | "Excedeu 200 caracteres" |
| Comentário | obrigatório, 1–500 chars | "Comentário muito longo" |
| Nome do grupo | obrigatório, 3–35 chars | "Nome curto demais" / "Nome muito longo (máx. 35 caracteres)" |

Backend sempre sanitiza entradas (sem HTML) e retorna 400 com `{ "error": "mensagem" }`.

## Modelo de dados (SQLite — nomes exatos)

- **usuarios**: id, nome, email (unique), senha_hash, avatar_url, bio, criado_em, atualizado_em, ativo
- **amizades**: id, usuario1_id (quem convidou), usuario2_id, status ('pendente'|'aceito'), criado_em
- **grupos**: id, nome, descricao, imagem_url, criador_id, privado (1), criado_em
- **membros_grupo**: id, grupo_id, usuario_id, admin (0/1), inserido_em
- **recomendacoes**: id, remetente_id, destinatario_usuario_id (nullable), destinatario_grupo_id (nullable),
  tipo ('filme'|'serie'|'episodio'|'video'), tmdb_id, titulo, poster_url, mensagem, enviado_em
  (desnormaliza titulo/poster para o feed não depender do TMDB)
- **curtidas**: id, usuario_id, recomendacao_id (unique par), curtido_em
- **comentarios**: id, usuario_id, recomendacao_id, texto, publicado_em
- **assistidos**: id, usuario_id, tipo, tmdb_id, titulo, poster_url, nota (1–5, nullable), assistido_em
- **notificacoes**: id, usuario_id, tipo ('recomendacao'|'comentario'|'curtida'|'amizade'), referencia_id, texto, lida (0/1), gerada_em

Seeds: ≥4 usuários (senha de todos: `Senha@123`), amizades aceitas, 2 grupos, ~8 recomendações com
comentários/curtidas, alguns assistidos e notificações. Filmes reais populares (tmdb_id verdadeiros,
ex. 550 Fight Club, 27205 Inception, 66732 Stranger Things).

## Endpoints REST (`/api`, JSON; erros `{ "error": "..." }`)

| Método | Rota | Auth | Descrição |
|---|---|---|---|
| POST | /auth/register | — | `{nome,email,senha}` → 201 `{token, usuario}` |
| POST | /auth/login | — | `{email,senha}` → `{token, usuario}` |
| GET | /users/me | ✓ | perfil próprio |
| PUT | /users/me | ✓ | editar `{nome,bio,avatar_url}` |
| GET | /users/search?q= | ✓ | busca usuários por nome/e-mail |
| POST | /friends/request | ✓ | `{to_user_id}` |
| POST | /friends/accept | ✓ | `{from_user_id}` |
| GET | /friends | ✓ | amigos aceitos |
| GET | /friends/pending | ✓ | convites recebidos pendentes |
| POST | /groups | ✓ | `{nome,descricao}` |
| GET | /groups | ✓ | grupos do usuário |
| GET | /groups/:id | ✓ | detalhes + membros |
| POST | /groups/:id/members | ✓ | admin adiciona `{usuario_id}` (precisa ser amigo) |
| GET | /search/multi?q= | ✓ | proxy TMDB `search/multi` normalizado: `{results:[{tmdb_id,tipo,titulo,ano,poster_url,nota_media}]}` |
| GET | /discover/home | ✓ | home da tela Explorar: `{filmes_populares[], series_populares[], filmes_lancamentos[]}`, cada item no formato de `/search/multi` (filmes_lancamentos = TMDB `now_playing`) |
| GET | /movie/:id | ✓ | detalhes: titulo, sinopse, ano, duracao, generos[], nota_media, poster_url, backdrop_url, elenco[{nome,personagem,foto_url}] (atores primeiro, depois equipe técnica com `personagem` = função, ex. "Diretor"), trailer_youtube_key |
| GET | /tv/:id | ✓ | idem + temporadas[{numero,nome,episodios_total}] |
| GET | /tv/:id/season/:n | ✓ | episódios da temporada |
| POST | /recommendations | ✓ | `{tipo,tmdb_id,titulo,poster_url,to_user_id?,to_group_id?,mensagem?}` (RN-005/006/007) |
| GET | /recommendations | ✓ | feed: recebidas (direto + grupos) e enviadas, com `remetente`, `destino`, `curtidas_count`, `comentarios_count`, `curtiu_eu` |
| POST | /recommendations/:id/like | ✓ | curtir/descurtir (toggle) |
| GET | /recommendations/:id/comments | ✓ | lista com `{usuario:{id,nome,avatar_url},texto,publicado_em}` |
| POST | /recommendations/:id/comments | ✓ | `{texto}` |
| POST | /watched | ✓ | `{tipo,tmdb_id,titulo,poster_url,nota?}` (upsert) |
| DELETE | /watched | ✓ | `{tipo,tmdb_id}` desmarcar |
| GET | /watched | ✓ | histórico do usuário |
| GET | /notifications | ✓ | recentes, mais novas primeiro |
| POST | /notifications/read | ✓ | marca todas como lidas |

## Telas (Flutter)

Rotas (go_router): `/login`, `/register`, shell com bottom tab (`/home`, `/explore`, `/groups`, `/profile`),
`/details/:tipo/:id`, `/recommendation/:id` (detalhe com comentários), `/friends`, `/notifications`.

1. **Login/Cadastro**: campos validados (tabela acima), loading no botão, erro da API em SnackBar.
2. **Home (feed)**: saudação + sino de notificações (badge de não lidas); lista de recomendações
   recebidas em cards (pôster w342, título, remetente "Recomendado por João", mensagem, contadores de
   curtidas/comentários, botão curtir com animação); pull-to-refresh; estados loading (shimmer),
   vazio ("Nenhuma recomendação ainda — explore e recomende algo!"), erro com retry.
3. **Explorar**: search bar em vidro no topo; antes de pesquisar mostra 3 listas fixas empilhadas,
   cada uma navegável lateralmente (carrossel): Filmes populares, Séries populares, Lançamentos
   (filmes em cartaz); debounce 400ms, mínimo 2 chars; ao digitar troca para grid de resultados
   (pôster + título + ano); tap → detalhes.
4. **Detalhes (filme/série)**: banner backdrop com gradiente, hero animation do pôster, título, ano,
   nota, gêneros em chips, sinopse, elenco horizontal (atores, seguidos pela equipe técnica —
   diretor, roteiristas etc. — ao final da mesma lista), botão "Assistido ✓" (toggle com estado),
   botão "Recomendar" abre bottom sheet de vidro; séries mostram temporadas → episódios.
5. **Recomendar (bottom sheet)**: escolher amigo OU grupo (dois segmentos), mensagem opcional
   (≤200), enviar com loading; sucesso fecha e mostra SnackBar "Recomendação enviada!".
6. **Detalhe da recomendação**: item + mensagem + curtir + lista de comentários + campo de novo comentário.
7. **Grupos**: lista dos meus grupos; criar grupo (nome/descrição); detalhe com membros e
   recomendações do grupo; admin adiciona amigos.
8. **Amigos**: lista de amigos, convites pendentes (aceitar), busca de usuários para convidar.
9. **Perfil**: avatar, nome, bio, editar; abas Assistidos (grid com nota) e Enviadas.
10. **Notificações**: lista, marca como lidas ao abrir.

## Design — tema escuro + Liquid Glass

- Tema escuro por padrão (`ThemeData(brightness: Brightness.dark, useMaterial3: true)`), fundo
  `#0D0F14`, superfícies `#161A22`, accent violeta/índigo (ex. `#7C6CFF`).
- **Liquid Glass SOMENTE em navegação e sobreposições**: bottom tab bar, search bar, bottom sheets,
  FAB/botões de ação em detalhes. Implementar widget reutilizável `GlassContainer` com
  `ClipRRect + BackdropFilter(ImageFilter.blur(sigma 20)) + cor branca ~8% + borda branca ~12%`.
- **NUNCA vidro em cards de pôster, feed ou lista de episódios** (legibilidade).
- Pôsteres grandes são o destaque visual; animações curtas (100–300ms, easeInOut/easeOutCubic):
  hero do pôster para detalhes, fade+slide na entrada de cards do feed, escala no tap de curtir,
  bottom sheet com slide up + fundo com blur.
