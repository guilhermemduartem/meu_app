# meu_app — Recomendações de filmes e séries entre amigos

App de filmes e séries: uma rede social privada para recomendar, avaliar e descobrir o que
assistir com amigos e grupos. App Flutter + backend Node.js, catálogo via TMDB. Especificação
completa em [`docs/ESPECIFICACAO.md`](docs/ESPECIFICACAO.md).

## Funcionalidades

- **Catálogo TMDB**: busca e detalhes de filmes, séries e episódios (elenco, temporadas, trailers).
- **Recomendações**: envie um filme/série/episódio/vídeo para um amigo ou grupo, com mensagem.
- **Interação social**: destinatários marcam como assistido, avaliam, curtem e comentam.
- **Amigos e grupos privados**: convites de amizade e grupos com conteúdo visível só para membros.
- **Notificações**: avisos de nova recomendação, comentário, curtida e convite de amizade.
- **Perfil e watchlist**: quero assistir, não quero assistir, histórico do que já foi visto.
- **Autenticação**: cadastro/login com JWT e senha criptografada (bcrypt).
- **UI**: tema escuro por padrão, estilo Liquid Glass, feito para iOS e Android.

## Como rodar

### 1. Backend (`server/`)

```bash
cd server
npm install
# edite server/.env e coloque sua chave do TMDB (gratuita em themoviedb.org → Settings → API):
# TMDB_API_KEY=sua_chave
npm run seed   # popula o banco com dados de teste
npm start      # http://localhost:3000
```

Usuários de teste (senha `Senha@123`): `alice@example.com`, `bruno@example.com`,
`carla@example.com`, `diego@example.com`. Detalhes em [`server/README.md`](server/README.md).

### 2. App Flutter

```bash
flutter pub get
flutter run                                                    # iOS/macOS/desktop
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api  # emulador Android
```

Sem a chave do TMDB, login/feed/social funcionam com os dados do seed; busca e detalhes
de catálogo mostram erro amigável até a chave ser configurada.

## Estrutura

- `lib/` — app Flutter: `theme/` (tema escuro + Liquid Glass), `models/`, `repositories/`
  (um método por endpoint), `providers/` (Riverpod), `router/` (go_router) e `features/`
  (auth, home, explore, details, recommend, recommendation, groups, friends, profile, notifications).
- `server/` — API Express + SQLite (JWT, regras de negócio RN-001..013, proxy TMDB, seeds).
- `docs/ESPECIFICACAO.md` — PRD/SRS consolidado (fonte da verdade).

## Verificação

```bash
flutter analyze && flutter test
```
