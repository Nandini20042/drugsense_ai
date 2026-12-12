const path = require('path');
const readline = require('readline');
const bcrypt = require('bcryptjs');

require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });

const { db, dbFilePath } = require('../src/db/database');
const {
  normalizeEmail,
  isValidEmail,
  requireNonEmptyString,
} = require('../src/utils/validators');

function parseArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token.startsWith('--')) {
      const key = token.slice(2);
      const next = argv[i + 1];
      if (next && !next.startsWith('--')) {
        args[key] = next;
        i += 1;
      } else {
        args[key] = 'true';
      }
    }
  }
  return args;
}

function promptQuestion(rl, question) {
  return new Promise((resolve) => {
    rl.question(question, (answer) => resolve(answer));
  });
}

async function run() {
  const args = parseArgs(process.argv.slice(2));
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
  });

  try {
    const rawEmail =
      args.promote ||
      args.email ||
      (await promptQuestion(rl, 'Admin email: '));
    const email = normalizeEmail(rawEmail);

    if (!isValidEmail(email)) {
      console.error('Error: Valid email address is required.');
      process.exitCode = 1;
      return;
    }

    const existingUser = db
      .prepare('SELECT id, name, email, role FROM USERS WHERE email = ?')
      .get(email);

    if (existingUser) {
      if (existingUser.role === 'admin') {
        console.log(`User ${existingUser.email} is already an admin (id=${existingUser.id}).`);
        return;
      }
      db.prepare("UPDATE USERS SET role = 'admin' WHERE id = ?").run(existingUser.id);
      console.log(
        `Promoted existing user ${existingUser.email} (id=${existingUser.id}) to role='admin' in ${dbFilePath}.`
      );
      return;
    }

    if (args.promote) {
      console.error(`Error: No existing user found with email ${email}.`);
      process.exitCode = 1;
      return;
    }

    const rawName =
      args.name || (await promptQuestion(rl, 'Admin full name: '));
    const name = requireNonEmptyString(rawName, 120);
    if (!name) {
      console.error('Error: Admin name is required.');
      process.exitCode = 1;
      return;
    }

    const password =
      args.password ||
      (await promptQuestion(rl, 'Admin password (min 8 characters): '));
    if (typeof password !== 'string' || password.length < 8 || password.length > 128) {
      console.error('Error: Admin password must be between 8 and 128 characters.');
      process.exitCode = 1;
      return;
    }

    const passwordHash = await bcrypt.hash(password, 12);
    const result = db
      .prepare(
        "INSERT INTO USERS (name, email, password_hash, role) VALUES (?, ?, ?, 'admin')"
      )
      .run(name, email, passwordHash);

    console.log(
      `Created first admin account: ${email} (id=${result.lastInsertRowid}) in ${dbFilePath}.`
    );
  } finally {
    rl.close();
    db.close();
  }
}

run().catch((err) => {
  console.error('Failed to create admin account:', err.message);
  process.exit(1);
});
