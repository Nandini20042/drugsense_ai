const { db } = require('../db/database');

/**
 * Deletes a record belonging to the authenticated user from a whitelisted table.
 * Returns 'deleted', 'forbidden', or 'not_found'.
 */
function deleteOwnedRecord(tableName, recordId, userId) {
  const allowedTables = new Set(['CHAT_HISTORY', 'MEDICINE_HISTORY']);
  if (!allowedTables.has(tableName)) {
    throw new Error(`Unsupported table: ${tableName}`);
  }

  const existing = db
    .prepare(`SELECT id, user_id FROM ${tableName} WHERE id = ?`)
    .get(recordId);

  if (!existing) {
    return 'not_found';
  }
  if (existing.user_id !== userId) {
    return 'forbidden';
  }

  db.prepare(`DELETE FROM ${tableName} WHERE id = ? AND user_id = ?`).run(
    recordId,
    userId
  );
  return 'deleted';
}

module.exports = {
  deleteOwnedRecord,
};
