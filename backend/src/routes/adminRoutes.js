const fs = require('fs');
const express = require('express');
const { db, dbFilePath } = require('../db/database');
const { authenticateToken, requireAdmin } = require('../middleware/auth');

const router = express.Router();

const DEFAULT_ACTIVE_WINDOW_MINUTES = 15;

function getActiveWindowMinutes() {
  const configured = Number(process.env.ACTIVE_WINDOW_MINUTES);
  if (Number.isInteger(configured) && configured >= 1 && configured <= 1440) {
    return configured;
  }
  return DEFAULT_ACTIVE_WINDOW_MINUTES;
}

function escapeLikePattern(term) {
  return term.replace(/[\\%_]/g, '\\$&');
}

router.use(authenticateToken);
router.use(requireAdmin);

router.get('/stats', (req, res, next) => {
  try {
    const activeMinutes = getActiveWindowMinutes();
    const activeModifier = `-${activeMinutes} minutes`;

    const userSummary = db
      .prepare(
        `
        SELECT
          COUNT(*) AS total_users,
          SUM(CASE WHEN last_seen IS NOT NULL AND datetime(last_seen) >= datetime('now', ?) THEN 1 ELSE 0 END) AS active_users,
          SUM(CASE WHEN last_seen IS NULL OR datetime(last_seen) < datetime('now', ?) THEN 1 ELSE 0 END) AS inactive_users,
          SUM(CASE WHEN role = 'admin' THEN 1 ELSE 0 END) AS admin_users
        FROM USERS
        `
      )
      .get(activeModifier, activeModifier);

    const chatSummary = db
      .prepare('SELECT COUNT(*) AS total_chat_queries FROM CHAT_HISTORY')
      .get();

    const medicineSummary = db
      .prepare('SELECT COUNT(*) AS total_medicine_searches FROM MEDICINE_HISTORY')
      .get();

    let databaseSizeBytes = 0;
    try {
      if (fs.existsSync(dbFilePath)) {
        databaseSizeBytes = fs.statSync(dbFilePath).size;
      }
    } catch (_err) {
      databaseSizeBytes = 0;
    }

    const totalUsers = Number(userSummary?.total_users || 0);
    const activeUsers = Number(userSummary?.active_users || 0);
    const inactiveUsers = Number(userSummary?.inactive_users || 0);
    const adminUsers = Number(userSummary?.admin_users || 0);
    const totalChatQueries = Number(chatSummary?.total_chat_queries || 0);
    const totalMedicineSearches = Number(medicineSummary?.total_medicine_searches || 0);

    return res.status(200).json({
      stats: {
        total_users: totalUsers,
        active_users: activeUsers,
        inactive_users: inactiveUsers,
        admin_users: adminUsers,
        total_chat_queries: totalChatQueries,
        total_medicine_searches: totalMedicineSearches,
        active_window_minutes: activeMinutes,
        database_size_bytes: databaseSizeBytes,
        table_counts: {
          users: totalUsers,
          chat_history: totalChatQueries,
          medicine_history: totalMedicineSearches,
        },
      },
    });
  } catch (err) {
    return next(err);
  }
});

router.get('/users', (req, res, next) => {
  try {
    const activeMinutes = getActiveWindowMinutes();
    const activeModifier = `-${activeMinutes} minutes`;

    const rawSearch = typeof req.query.search === 'string' ? req.query.search.trim() : '';
    const statusFilter = typeof req.query.status === 'string'
      ? req.query.status.trim().toLowerCase()
      : 'all';
    const roleFilter = typeof req.query.role === 'string'
      ? req.query.role.trim().toLowerCase()
      : 'all';

    if (!['all', 'active', 'inactive'].includes(statusFilter)) {
      return res.status(400).json({ error: 'Invalid status filter' });
    }
    if (!['all', 'user', 'admin'].includes(roleFilter)) {
      return res.status(400).json({ error: 'Invalid role filter' });
    }

    const parsedPage = Number(req.query.page || 1);
    const parsedLimit = Number(req.query.limit || 10);
    const page = Number.isInteger(parsedPage) && parsedPage >= 1 ? parsedPage : 1;
    const limit = Number.isInteger(parsedLimit)
      ? Math.min(Math.max(parsedLimit, 1), 100)
      : 10;
    const offset = (page - 1) * limit;

    const sortColumns = {
      created_at: 'u.created_at',
      last_login: 'u.last_login',
      last_seen: 'u.last_seen',
      name: 'u.name',
      chat_count: 'total_chat_queries',
      medicine_count: 'total_medicine_searches',
    };
    const requestedSort = typeof req.query.sort === 'string'
      ? req.query.sort.trim().toLowerCase()
      : 'created_at';
    const sortColumn = sortColumns[requestedSort] || 'u.created_at';
    const orderDirection =
      typeof req.query.order === 'string' && req.query.order.trim().toLowerCase() === 'asc'
        ? 'ASC'
        : 'DESC';

    const whereClauses = [];
    const whereParams = [];

    if (rawSearch.length > 0) {
      const escaped = `%${escapeLikePattern(rawSearch)}%`;
      whereClauses.push("(u.name LIKE ? ESCAPE '\\' OR u.email LIKE ? ESCAPE '\\')");
      whereParams.push(escaped, escaped);
    }

    if (statusFilter === 'active') {
      whereClauses.push("u.last_seen IS NOT NULL AND datetime(u.last_seen) >= datetime('now', ?)");
      whereParams.push(activeModifier);
    } else if (statusFilter === 'inactive') {
      whereClauses.push("(u.last_seen IS NULL OR datetime(u.last_seen) < datetime('now', ?))");
      whereParams.push(activeModifier);
    }

    if (roleFilter === 'user' || roleFilter === 'admin') {
      whereClauses.push('u.role = ?');
      whereParams.push(roleFilter);
    }

    const whereSql = whereClauses.length > 0 ? `WHERE ${whereClauses.join(' AND ')}` : '';

    const countRow = db
      .prepare(`SELECT COUNT(*) AS total FROM USERS u ${whereSql}`)
      .get(...whereParams);
    const total = Number(countRow?.total || 0);
    const totalPages = Math.max(1, Math.ceil(total / limit));

    const rows = db
      .prepare(
        `
        SELECT
          u.id,
          u.name,
          u.email,
          u.role,
          u.created_at,
          u.last_login,
          u.last_seen,
          CASE
            WHEN u.last_seen IS NOT NULL AND datetime(u.last_seen) >= datetime('now', ?) THEN 1
            ELSE 0
          END AS is_active,
          COALESCE(c.chat_count, 0) AS total_chat_queries,
          COALESCE(m.medicine_count, 0) AS total_medicine_searches
        FROM USERS u
        LEFT JOIN (
          SELECT user_id, COUNT(*) AS chat_count
          FROM CHAT_HISTORY
          GROUP BY user_id
        ) c ON c.user_id = u.id
        LEFT JOIN (
          SELECT user_id, COUNT(*) AS medicine_count
          FROM MEDICINE_HISTORY
          GROUP BY user_id
        ) m ON m.user_id = u.id
        ${whereSql}
        ORDER BY ${sortColumn} ${orderDirection}, u.id DESC
        LIMIT ? OFFSET ?
        `
      )
      .all(activeModifier, ...whereParams, limit, offset);

    const users = rows.map((row) => ({
      id: row.id,
      name: row.name,
      email: row.email,
      role: row.role,
      created_at: row.created_at,
      last_login: row.last_login,
      last_seen: row.last_seen,
      is_active: row.is_active === 1,
      total_chat_queries: Number(row.total_chat_queries || 0),
      total_medicine_searches: Number(row.total_medicine_searches || 0),
    }));

    return res.status(200).json({
      users,
      pagination: {
        page,
        limit,
        total,
        total_pages: totalPages,
      },
      active_window_minutes: activeMinutes,
    });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
