require('dotenv').config();
const express = require('express');
const path = require('path');
const cors = require('cors');

require('./db'); // garante schema criado/migrado antes de subir o servidor

const { router: authRouter } = require('./routes/auth');
const usersRouter = require('./routes/users');
const friendsRouter = require('./routes/friends');
const groupsRouter = require('./routes/groups');
const catalogRouter = require('./routes/catalog');
const recommendationsRouter = require('./routes/recommendations');
const watchedRouter = require('./routes/watched');
const notificationsRouter = require('./routes/notifications');
const uploadsRouter = require('./routes/uploads');
const watchlistRouter = require('./routes/watchlist');
const exploreRouter = require('./routes/explore');
const naoAssistirRouter = require('./routes/nao_assistir');

const app = express();

app.use(cors());
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

app.get('/api/health', (req, res) => res.json({ ok: true }));

app.use('/api/auth', authRouter);
app.use('/api/users', usersRouter);
app.use('/api/friends', friendsRouter);
app.use('/api/groups', groupsRouter);
app.use('/api', catalogRouter); // /api/search/multi, /api/movie/:id, /api/tv/:id, /api/tv/:id/season/:n
app.use('/api/recommendations', recommendationsRouter);
app.use('/api/watched', watchedRouter);
app.use('/api/notifications', notificationsRouter);
app.use('/api/uploads', uploadsRouter);
app.use('/api/watchlist', watchlistRouter);
app.use('/api/explore', exploreRouter);
app.use('/api/nao-assistir', naoAssistirRouter);

app.use((req, res) => {
  res.status(404).json({ error: 'Rota não encontrada' });
});

// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error(err);
  res.status(err.status || 500).json({ error: err.message || 'Erro interno' });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Servidor rodando em http://localhost:${PORT}`);
});
