const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const { gerarToken } = require('../middleware/auth');
const { validarNome, validarEmail, validarSenha, ValidationError } = require('../util');

const router = express.Router();

function usuarioPublico(usuario) {
  return {
    id: usuario.id,
    nome: usuario.nome,
    email: usuario.email,
    avatar_url: usuario.avatar_url,
    bio: usuario.bio,
    idioma: usuario.idioma || 'pt-BR',
    criado_em: usuario.criado_em,
  };
}

router.post('/register', (req, res) => {
  try {
    const nome = validarNome(req.body.nome);
    const email = validarEmail(req.body.email);
    const senha = validarSenha(req.body.senha);

    const existente = db.prepare('SELECT id FROM usuarios WHERE email = ?').get(email);
    if (existente) {
      return res.status(400).json({ error: 'E-mail já cadastrado' });
    }

    const senha_hash = bcrypt.hashSync(senha, 10);
    const info = db
      .prepare('INSERT INTO usuarios (nome, email, senha_hash) VALUES (?, ?, ?)')
      .run(nome, email, senha_hash);

    const usuario = db.prepare('SELECT * FROM usuarios WHERE id = ?').get(info.lastInsertRowid);
    const token = gerarToken(usuario);

    return res.status(201).json({ token, usuario: usuarioPublico(usuario) });
  } catch (err) {
    if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

router.post('/login', (req, res) => {
  try {
    const email = (req.body.email || '').toLowerCase().trim();
    const senha = req.body.senha || '';

    if (!email || !senha) {
      return res.status(400).json({ error: 'E-mail e senha são obrigatórios' });
    }

    const usuario = db.prepare('SELECT * FROM usuarios WHERE email = ?').get(email);
    if (!usuario || !bcrypt.compareSync(senha, usuario.senha_hash)) {
      return res.status(401).json({ error: 'E-mail ou senha inválidos' });
    }

    const token = gerarToken(usuario);
    return res.json({ token, usuario: usuarioPublico(usuario) });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'Erro interno' });
  }
});

module.exports = { router, usuarioPublico };
