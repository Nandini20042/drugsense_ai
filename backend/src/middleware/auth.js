const jwt = require('jsonwebtoken');
const { db } = require('../db/database');

function getJwtSecret() {
  const secret = process.env.JWT_SECRET;
  if (!secret || secret.trim().length < 16) {
    throw new Error('JWT_SECRET must be configured in environment variables');
  }
  return secret;
}

const touchLastSeenStmt = db.prepare(
  "UPDATE USERS SET last_seen = datetime('now') WHERE id = ?"
);

const selectSafeUserStmt = db.prepare(
  'SELECT id, name, email, role, last_login, last_seen, created_at FROM USERS WHERE id = ?'
);

function authenticateToken(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Authorization Bearer token is required' });
  }

  const token = authHeader.slice(7).trim();
  if (!token) {
    return res.status(401).json({ error: 'Authorization token is empty' });
  }

  try {
    const payload = jwt.verify(token, getJwtSecret());
    const existing = selectSafeUserStmt.get(payload.userId);

    if (!existing) {
      return res.status(401).json({ error: 'User account no longer exists' });
    }

    // Track user activity on every authenticated request
    touchLastSeenStmt.run(existing.id);
    req.user = selectSafeUserStmt.get(existing.id);
    return next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid or expired authentication token' });
  }
}

function requireAdmin(req, res, next) {
  if (!req.user || req.user.role !== 'admin') {
    return res.status(403).json({ error: 'Admin access required' });
  }
  return next();
}

module.exports = {
  authenticateToken,
  requireAdmin,
  getJwtSecret,
};
