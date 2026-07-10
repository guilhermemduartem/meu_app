const express = require('express');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');
const { auth } = require('../middleware/auth');

const router = express.Router();
router.use(auth);

const UPLOADS_DIR = path.join(__dirname, '..', '..', 'uploads');

const EXTENSOES_PERMITIDAS = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp' };

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, UPLOADS_DIR),
  filename: (req, file, cb) => {
    const ext = EXTENSOES_PERMITIDAS[file.mimetype] || path.extname(file.originalname) || '';
    cb(null, `${Date.now()}-${crypto.randomBytes(8).toString('hex')}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB
  fileFilter: (req, file, cb) => {
    if (!EXTENSOES_PERMITIDAS[file.mimetype]) {
      return cb(new Error('Formato inválido — use JPEG, PNG ou WEBP'));
    }
    cb(null, true);
  },
});

// Upload genérico de imagem (foto de grupo, avatar etc.) — devolve a URL
// completa já pronta pra salvar em `imagem_url`/`avatar_url`.
router.post('/', (req, res) => {
  upload.single('image')(req, res, (err) => {
    if (err) return res.status(400).json({ error: err.message });
    if (!req.file) return res.status(400).json({ error: 'Nenhuma imagem enviada' });

    const url = `${req.protocol}://${req.get('host')}/uploads/${req.file.filename}`;
    return res.status(201).json({ url });
  });
});

module.exports = router;
