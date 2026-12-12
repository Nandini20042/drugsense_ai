const assert = require('assert');
const fs = require('fs');
const http = require('http');
const path = require('path');
const Database = require('better-sqlite3');
const bcrypt = require('bcryptjs');

process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'test_jwt_secret_for_drugsense_ai_integration_suite';
process.env.DB_PATH = path.resolve(__dirname, '..', 'data', 'drugsense_ai_test.sqlite');
process.env.ACTIVE_WINDOW_MINUTES = '15';

const testDbFiles = [
  process.env.DB_PATH,
  `${process.env.DB_PATH}-wal`,
  `${process.env.DB_PATH}-shm`,
];
for (const file of testDbFiles) {
  if (fs.existsSync(file)) fs.unlinkSync(file);
}

// Seed a legacy schema BEFORE loading app to verify non-destructive migrations
function seedLegacyDatabase() {
  fs.mkdirSync(path.dirname(process.env.DB_PATH), { recursive: true });
  const legacyDb = new Database(process.env.DB_PATH);
  legacyDb.exec(`
    CREATE TABLE USERS (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE CHAT_HISTORY (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      question TEXT NOT NULL,
      answer TEXT NOT NULL,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE MEDICINE_HISTORY (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      medicine_name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      searched_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
  `);
  const hash = bcrypt.hashSync('LegacyPass123', 10);
  const info = legacyDb
    .prepare('INSERT INTO USERS (name, email, password_hash) VALUES (?, ?, ?)')
    .run('Legacy User', 'legacy@drugsense.ai', hash);
  legacyDb
    .prepare('INSERT INTO CHAT_HISTORY (user_id, question, answer) VALUES (?, ?, ?)')
    .run(info.lastInsertRowid, 'Legacy question?', 'Legacy private answer');
  legacyDb
    .prepare('INSERT INTO MEDICINE_HISTORY (user_id, medicine_name, description) VALUES (?, ?, ?)')
    .run(info.lastInsertRowid, 'Metformin', 'Legacy private search');
  legacyDb.close();
}

seedLegacyDatabase();

const app = require('../src/app');
const { db } = require('../src/db/database');

function requestJson(server, method, urlPath, body = null, token = null) {
  return new Promise((resolve, reject) => {
    const addr = server.address();
    const payload = body ? JSON.stringify(body) : null;
    const headers = {
      'Content-Type': 'application/json',
    };
    if (payload) {
      headers['Content-Length'] = Buffer.byteLength(payload);
    }
    if (token) {
      headers.Authorization = `Bearer ${token}`;
    }

    const req = http.request(
      {
        hostname: '127.0.0.1',
        port: addr.port,
        path: urlPath,
        method,
        headers,
      },
      (res) => {
        let data = '';
        res.on('data', (chunk) => {
          data += chunk;
        });
        res.on('end', () => {
          resolve({
            status: res.statusCode,
            body: data ? JSON.parse(data) : null,
          });
        });
      }
    );
    req.on('error', reject);
    if (payload) req.write(payload);
    req.end();
  });
}

async function runTests() {
  const server = await new Promise((resolve) => {
    const s = app.listen(0, '127.0.0.1', () => resolve(s));
  });

  try {
    // 1. Verify legacy data preserved and columns migrated non-destructively
    const migratedColumns = db
      .prepare('PRAGMA table_info(USERS)')
      .all()
      .map((c) => c.name);
    assert.ok(migratedColumns.includes('role'));
    assert.ok(migratedColumns.includes('last_login'));
    assert.ok(migratedColumns.includes('last_seen'));

    const legacyRow = db
      .prepare('SELECT id, name, email, role, last_login, last_seen FROM USERS WHERE email = ?')
      .get('legacy@drugsense.ai');
    assert.ok(legacyRow);
    assert.strictEqual(legacyRow.role, 'user');
    assert.strictEqual(legacyRow.last_login, null);
    assert.strictEqual(legacyRow.last_seen, null);

    // 2. Health & SQLite connection
    const health = await requestJson(server, 'GET', '/api/health');
    assert.strictEqual(health.status, 200);
    assert.strictEqual(health.body.status, 'ok');
    assert.strictEqual(health.body.database, 'connected');

    // 3. Register User A (attempting privilege escalation role='admin' MUST be ignored)
    const regA = await requestJson(server, 'POST', '/api/auth/register', {
      name: 'Alice Researcher',
      email: 'alice@drugsense.ai',
      password: 'Password123',
      role: 'admin',
    });
    assert.strictEqual(regA.status, 201);
    assert.ok(regA.body.token);
    assert.strictEqual(regA.body.user.email, 'alice@drugsense.ai');
    assert.strictEqual(regA.body.user.role, 'user');
    assert.strictEqual(regA.body.user.password_hash, undefined);

    const dupReg = await requestJson(server, 'POST', '/api/auth/register', {
      name: 'Alice Duplicate',
      email: 'alice@drugsense.ai',
      password: 'Password123',
    });
    assert.strictEqual(dupReg.status, 409);

    const regB = await requestJson(server, 'POST', '/api/auth/register', {
      name: 'Bob Scientist',
      email: 'bob@drugsense.ai',
      password: 'Password456',
    });
    assert.strictEqual(regB.status, 201);

    // 4. Login & Profile & last_login / last_seen tracking
    const badLogin = await requestJson(server, 'POST', '/api/auth/login', {
      email: 'alice@drugsense.ai',
      password: 'WrongPassword',
    });
    assert.strictEqual(badLogin.status, 401);

    const loginA = await requestJson(server, 'POST', '/api/auth/login', {
      email: 'alice@drugsense.ai',
      password: 'Password123',
    });
    assert.strictEqual(loginA.status, 200);
    assert.ok(loginA.body.user.last_login);
    assert.ok(loginA.body.user.last_seen);
    const tokenA = loginA.body.token;
    const tokenB = regB.body.token;

    const unauthProfile = await requestJson(server, 'GET', '/api/auth/profile');
    assert.strictEqual(unauthProfile.status, 401);

    const profileA = await requestJson(server, 'GET', '/api/auth/profile', null, tokenA);
    assert.strictEqual(profileA.status, 200);
    assert.strictEqual(profileA.body.user.name, 'Alice Researcher');
    assert.strictEqual(profileA.body.user.role, 'user');
    assert.strictEqual(profileA.body.user.password_hash, undefined);

    // 5. Chat history CRUD & cross-user isolation
    const chatCreate = await requestJson(
      server,
      'POST',
      '/api/chat',
      { question: 'What is Kd?', answer: 'Dissociation constant measuring affinity.' },
      tokenA
    );
    assert.strictEqual(chatCreate.status, 201);
    const chatId = chatCreate.body.record.id;

    const chatListA = await requestJson(server, 'GET', '/api/chat', null, tokenA);
    assert.strictEqual(chatListA.status, 200);
    assert.strictEqual(chatListA.body.history.length, 1);

    const chatListB = await requestJson(server, 'GET', '/api/chat', null, tokenB);
    assert.strictEqual(chatListB.body.history.length, 0);

    const forbiddenChatDelete = await requestJson(
      server,
      'DELETE',
      `/api/chat/${chatId}`,
      null,
      tokenB
    );
    assert.strictEqual(forbiddenChatDelete.status, 403);

    // 6. Medicine history CRUD & cross-user isolation
    const medCreate = await requestJson(
      server,
      'POST',
      '/api/medicine',
      { medicine_name: 'Aspirin', description: 'COX-2 NSAID inhibitor (C9H8O4)' },
      tokenA
    );
    assert.strictEqual(medCreate.status, 201);
    const medId = medCreate.body.record.id;

    const medListA = await requestJson(server, 'GET', '/api/medicine', null, tokenA);
    assert.strictEqual(medListA.status, 200);
    assert.strictEqual(medListA.body.history.length, 1);

    const medListB = await requestJson(server, 'GET', '/api/medicine', null, tokenB);
    assert.strictEqual(medListB.body.history.length, 0);

    const forbiddenMedDelete = await requestJson(
      server,
      'DELETE',
      `/api/medicine/${medId}`,
      null,
      tokenB
    );
    assert.strictEqual(forbiddenMedDelete.status, 403);

    // 7. Admin RBAC: normal user MUST be blocked from /api/admin/*
    const userStatsAttempt = await requestJson(
      server,
      'GET',
      '/api/admin/stats',
      null,
      tokenA
    );
    assert.strictEqual(userStatsAttempt.status, 403);

    const userListAttempt = await requestJson(
      server,
      'GET',
      '/api/admin/users',
      null,
      tokenA
    );
    assert.strictEqual(userListAttempt.status, 403);

    // 8. Create an admin directly (mirroring server-side createAdmin CLI) and verify Admin APIs
    const adminHash = await bcrypt.hash('AdminStrongPass99', 10);
    db.prepare(
      "INSERT INTO USERS (name, email, password_hash, role) VALUES (?, ?, ?, 'admin')"
    ).run('Chief Admin', 'admin@drugsense.ai', adminHash);

    const adminLogin = await requestJson(server, 'POST', '/api/auth/login', {
      email: 'admin@drugsense.ai',
      password: 'AdminStrongPass99',
    });
    assert.strictEqual(adminLogin.status, 200);
    assert.strictEqual(adminLogin.body.user.role, 'admin');
    const adminToken = adminLogin.body.token;

    // Make Bob inactive (> 15 mins ago) for deterministic active/inactive testing
    db.prepare(
      "UPDATE USERS SET last_seen = datetime('now', '-60 minutes') WHERE email = ?"
    ).run('bob@drugsense.ai');

    const statsRes = await requestJson(server, 'GET', '/api/admin/stats', null, adminToken);
    assert.strictEqual(statsRes.status, 200);
    assert.strictEqual(statsRes.body.stats.total_users, 4); // legacy, alice, bob, admin
    assert.strictEqual(statsRes.body.stats.active_users, 2); // alice, admin
    assert.strictEqual(statsRes.body.stats.inactive_users, 2); // legacy (null), bob (-60m)
    assert.strictEqual(statsRes.body.stats.admin_users, 1);
    assert.strictEqual(statsRes.body.stats.total_chat_queries, 2); // legacy + alice
    assert.strictEqual(statsRes.body.stats.total_medicine_searches, 2); // legacy + alice
    assert.ok(statsRes.body.stats.database_size_bytes > 0);

    // Admin users search, filter & pagination (page=1, limit=2)
    const usersPage1 = await requestJson(
      server,
      'GET',
      '/api/admin/users?page=1&limit=2&sort=name&order=asc',
      null,
      adminToken
    );
    assert.strictEqual(usersPage1.status, 200);
    assert.strictEqual(usersPage1.body.users.length, 2);
    assert.strictEqual(usersPage1.body.pagination.total, 4);
    assert.strictEqual(usersPage1.body.pagination.total_pages, 2);

    // Ensure no password_hash, token, or private chat/medicine text is leaked in admin payload
    const serialized = JSON.stringify(usersPage1.body);
    assert.ok(!serialized.includes('password_hash'));
    assert.ok(!serialized.includes('Legacy private answer'));
    assert.ok(!serialized.includes('Legacy private search'));

    const activeSearch = await requestJson(
      server,
      'GET',
      '/api/admin/users?status=active&search=alice',
      null,
      adminToken
    );
    assert.strictEqual(activeSearch.status, 200);
    assert.strictEqual(activeSearch.body.users.length, 1);
    assert.strictEqual(activeSearch.body.users[0].email, 'alice@drugsense.ai');
    assert.strictEqual(activeSearch.body.users[0].is_active, true);
    assert.strictEqual(activeSearch.body.users[0].total_chat_queries, 1);
    assert.strictEqual(activeSearch.body.users[0].total_medicine_searches, 1);

    const inactiveFilter = await requestJson(
      server,
      'GET',
      '/api/admin/users?status=inactive',
      null,
      adminToken
    );
    assert.strictEqual(inactiveFilter.status, 200);
    assert.strictEqual(inactiveFilter.body.users.length, 2);

    // Cleanup records via API
    const chatDeleteA = await requestJson(
      server,
      'DELETE',
      `/api/chat/${chatId}`,
      null,
      tokenA
    );
    assert.strictEqual(chatDeleteA.status, 200);

    const medDeleteA = await requestJson(
      server,
      'DELETE',
      `/api/medicine/${medId}`,
      null,
      tokenA
    );
    assert.strictEqual(medDeleteA.status, 200);

    console.log('ALL BACKEND TESTS PASSED');
  } finally {
    server.close();
    db.close();
    for (const file of testDbFiles) {
      if (fs.existsSync(file)) fs.unlinkSync(file);
    }
  }
}

runTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
