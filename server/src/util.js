// Utilitários de validação e sanitização compartilhados pelas rotas.

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
// mín. 8, ao menos 1 maiúscula, 1 minúscula, 1 dígito, 1 símbolo
const SENHA_REGEX = /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,128}$/;

/** Remove marcação HTML de uma string (sanitização simples de entrada). */
function sanitize(str) {
  if (typeof str !== 'string') return str;
  return str.replace(/<[^>]*>/g, '').trim();
}

class ValidationError extends Error {
  constructor(message) {
    super(message);
    this.status = 400;
  }
}

function validarNome(nome) {
  const limpo = sanitize(nome || '');
  if (!limpo || limpo.length < 3 || limpo.length > 60) {
    throw new ValidationError('Nome muito curto');
  }
  return limpo;
}

function validarEmail(email) {
  const limpo = sanitize(email || '').toLowerCase();
  if (!limpo || limpo.length >= 100 || !EMAIL_REGEX.test(limpo)) {
    throw new ValidationError('E-mail inválido');
  }
  return limpo;
}

function validarSenha(senha) {
  if (typeof senha !== 'string' || senha.length < 8 || senha.length > 128 || !SENHA_REGEX.test(senha)) {
    throw new ValidationError('Senha fraca');
  }
  return senha;
}

function validarMensagem(mensagem) {
  if (mensagem === undefined || mensagem === null || mensagem === '') return null;
  const limpo = sanitize(String(mensagem));
  if (limpo.length > 200) {
    throw new ValidationError('Excedeu 200 caracteres');
  }
  return limpo;
}

function validarComentario(texto) {
  const limpo = sanitize(texto || '');
  if (!limpo || limpo.length < 1 || limpo.length > 500) {
    throw new ValidationError('Comentário muito longo');
  }
  return limpo;
}

function validarNomeGrupo(nome) {
  const limpo = sanitize(nome || '');
  if (!limpo || limpo.length < 3) {
    throw new ValidationError('Nome curto demais');
  }
  if (limpo.length > 35) {
    throw new ValidationError('Nome muito longo (máx. 35 caracteres)');
  }
  return limpo;
}

module.exports = {
  sanitize,
  ValidationError,
  validarNome,
  validarEmail,
  validarSenha,
  validarMensagem,
  validarComentario,
  validarNomeGrupo,
};
