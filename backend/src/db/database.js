const fs = require('fs');
const path = require('path');
const Database = require('better-sqlite3');

const backendRoot = path.resolve(__dirname, '..', '..');
const configuredDbPath = process.env.DB_PATH || './data/drugsense_ai.sqlite';
const dbFilePath = path.isAbsolute(configuredDbPath)
  ? configuredDbPath
  : path.resolve(backendRoot, configuredDbPath);

const dbDir = path.dirname(dbFilePath);
if (!fs.existsSync(dbDir)) {
  fs.mkdirSync(dbDir, { recursive: true });
}

const db = new Database(dbFilePath);

// Enable foreign key constraints and WAL mode for reliable concurrent reads/writes
db.pragma('foreign_keys = ON');
db.pragma('journal_mode = WAL');

function getTableColumns(tableName) {
  return db
    .prepare(`PRAGMA table_info(${tableName})`)
    .all()
    .map((col) => col.name.toLowerCase());
}

function addColumnIfMissing(tableName, columnName, columnDefinition) {
  const existingColumns = getTableColumns(tableName);
  if (!existingColumns.includes(columnName.toLowerCase())) {
    db.exec(`ALTER TABLE ${tableName} ADD COLUMN ${columnName} ${columnDefinition};`);
  }
}

function initializeSchema() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS USERS (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'user',
      last_login TEXT,
      last_seen TEXT,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS CHAT_HISTORY (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      question TEXT NOT NULL,
      answer TEXT NOT NULL,
      created_at TEXT NOT NULL DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES USERS(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS MEDICINE_HISTORY (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      medicine_name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      searched_at TEXT NOT NULL DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES USERS(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS SCHEMA_MIGRATIONS (
      id TEXT PRIMARY KEY,
      applied_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
  `);

  runNonDestructiveMigrations();

  db.exec(`
    CREATE INDEX IF NOT EXISTS idx_users_email
      ON USERS(email);

    CREATE INDEX IF NOT EXISTS idx_users_role
      ON USERS(role);

    CREATE INDEX IF NOT EXISTS idx_users_last_seen
      ON USERS(last_seen);

    CREATE INDEX IF NOT EXISTS idx_chat_history_user_created
      ON CHAT_HISTORY(user_id, created_at DESC, id DESC);

    CREATE INDEX IF NOT EXISTS idx_medicine_history_user_searched
      ON MEDICINE_HISTORY(user_id, searched_at DESC, id DESC);
  `);
}

function runNonDestructiveMigrations() {
  const migrations = [
    {
      id: '2026_12_11_add_users_role_last_login_last_seen',
      up: () => {
        addColumnIfMissing('USERS', 'role', "TEXT NOT NULL DEFAULT 'user'");
        addColumnIfMissing('USERS', 'last_login', 'TEXT');
        addColumnIfMissing('USERS', 'last_seen', 'TEXT');
      },
    },
  ];

  const checkStmt = db.prepare('SELECT id FROM SCHEMA_MIGRATIONS WHERE id = ?');
  const insertStmt = db.prepare('INSERT INTO SCHEMA_MIGRATIONS (id) VALUES (?)');

  const applyAll = db.transaction(() => {
    for (const migration of migrations) {
      // Ensure columns exist even if DB predated SCHEMA_MIGRATIONS
      migration.up();
      const alreadyRecorded = checkStmt.get(migration.id);
      if (!alreadyRecorded) {
        insertStmt.run(migration.id);
      }
    }
  });

  applyAll();
}

initializeSchema();

module.exports = {
  db,
  dbFilePath,
  initializeSchema,
  runNonDestructiveMigrations,
};
