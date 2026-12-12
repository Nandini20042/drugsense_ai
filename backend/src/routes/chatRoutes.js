const express = require('express');
const { db } = require('../db/database');
const { authenticateToken } = require('../middleware/auth');
const { requireNonEmptyString, parsePositiveInt } = require('../utils/validators');
const { deleteOwnedRecord } = require('../utils/historyRepository');

const router = express.Router();

router.use(authenticateToken);

router.post('/', (req, res, next) => {
  try {
    const question = requireNonEmptyString(req.body?.question, 10000);
    const answer = requireNonEmptyString(req.body?.answer, 50000);

    if (!question || !answer) {
      return res
        .status(400)
        .json({ error: 'Both question and answer must be non-empty strings' });
    }

    const result = db
      .prepare('INSERT INTO CHAT_HISTORY (user_id, question, answer) VALUES (?, ?, ?)')
      .run(req.user.id, question, answer);

    const record = db
      .prepare(
        'SELECT id, user_id, question, answer, created_at FROM CHAT_HISTORY WHERE id = ?'
      )
      .get(result.lastInsertRowid);

    return res.status(201).json({
      message: 'Chat history saved',
      record,
    });
  } catch (err) {
    return next(err);
  }
});

router.get('/', (req, res, next) => {
  try {
    const history = db
      .prepare(
        'SELECT id, user_id, question, answer, created_at FROM CHAT_HISTORY WHERE user_id = ? ORDER BY created_at DESC, id DESC'
      )
      .all(req.user.id);

    return res.status(200).json({ history });
  } catch (err) {
    return next(err);
  }
});

router.delete('/:id', (req, res, next) => {
  try {
    const recordId = parsePositiveInt(req.params.id);
    if (!recordId) {
      return res.status(400).json({ error: 'Invalid chat record ID' });
    }

    const status = deleteOwnedRecord('CHAT_HISTORY', recordId, req.user.id);
    if (status === 'not_found') {
      return res.status(404).json({ error: 'Chat record not found' });
    }
    if (status === 'forbidden') {
      return res.status(403).json({ error: 'You can only delete your own chat records' });
    }

    return res.status(200).json({ message: 'Chat record deleted', id: recordId });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
