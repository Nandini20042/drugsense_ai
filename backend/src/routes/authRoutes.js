const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { db } = require('../db/database');
const { authenticateToken, getJwtSecret } = require('../middleware/auth');
const {
  normalizeEmail,
  isValidEmail,
  requireNonEmptyString,
} = require('../utils/validators');

const router = express.Router();

const SAFE_USER_COLUMNS =
  'id, name, email, role, last_login, last_seen, created_at';

function signAuthToken(user) {
  return jwt.sign(
    { userId: user.id, email: user.email, role: user.role },
    getJwtSecret(),
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );
}

router.post('/register', async (req, res, next) => {
  try {
    const name = requireNonEmptyString(req.body?.name, 120);
    const email = normalizeEmail(req.body?.email);
    const password = typeof req.body?.password === 'string' ? req.body.password : '';

    if (!name) {
      return res.status(400).json({ error: 'Valid name is required' });
    }
    if (!isValidEmail(email)) {
      return res.status(400).json({ error: 'Valid email address is required' });
    }
    if (password.length < 6 || password.length > 128) {
      return res
        .status(400)
        .json({ error: 'Password must be between 6 and 128 characters' });
    }

    const existing = db
      .prepare('SELECT id FROM USERS WHERE email = ?')
      .get(email);
    if (existing) {
      return res.status(409).json({ error: 'An account with this email already exists' });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    // Role is strictly forced to 'user' on public registration
    const result = db
      .prepare(
        "INSERT INTO USERS (name, email, password_hash, role, last_login, last_seen) VALUES (?, ?, ?, 'user', datetime('now'), datetime('now'))"
      )
      .run(name, email, passwordHash);

    const user = db
      .prepare(`SELECT ${SAFE_USER_COLUMNS} FROM USERS WHERE id = ?`)
      .get(result.lastInsertRowid);

    const token = signAuthToken(user);
    return res.status(201).json({
      message: 'User registered successfully',
      token,
      user,
    });
  } catch (err) {
    return next(err);
  }
});

router.post('/login', async (req, res, next) => {
  try {
    const email = normalizeEmail(req.body?.email);
    const password = typeof req.body?.password === 'string' ? req.body.password : '';

    if (!isValidEmail(email) || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    const userRow = db
      .prepare(
        'SELECT id, name, email, password_hash, role, last_login, last_seen, created_at FROM USERS WHERE email = ?'
      )
      .get(email);

    if (!userRow) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const isPasswordValid = await bcrypt.compare(password, userRow.password_hash);
    if (!isPasswordValid) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    db.prepare(
      "UPDATE USERS SET last_login = datetime('now'), last_seen = datetime('now') WHERE id = ?"
    ).run(userRow.id);

    const user = db
      .prepare(`SELECT ${SAFE_USER_COLUMNS} FROM USERS WHERE id = ?`)
      .get(userRow.id);

    const token = signAuthToken(user);
    return res.status(200).json({
      message: 'Login successful',
      token,
      user,
    });
  } catch (err) {
    return next(err);
  }
});

router.get('/profile', authenticateToken, (req, res) => {
  return res.status(200).json({ user: req.user });
});

module.exports = router;
