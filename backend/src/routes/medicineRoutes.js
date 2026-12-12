const express = require('express');
const { db } = require('../db/database');
const { authenticateToken } = require('../middleware/auth');
const { requireNonEmptyString, parsePositiveInt } = require('../utils/validators');
const { deleteOwnedRecord } = require('../utils/historyRepository');

const router = express.Router();

router.use(authenticateToken);

router.post('/', (req, res, next) => {
  try {
    const medicineName = requireNonEmptyString(req.body?.medicine_name, 300);
    const rawDescription = req.body?.description;
    const description =
      typeof rawDescription === 'string' ? rawDescription.trim().slice(0, 10000) : '';

    if (!medicineName) {
      return res.status(400).json({ error: 'medicine_name is required' });
    }

    const result = db
      .prepare(
        'INSERT INTO MEDICINE_HISTORY (user_id, medicine_name, description) VALUES (?, ?, ?)'
      )
      .run(req.user.id, medicineName, description);

    const record = db
      .prepare(
        'SELECT id, user_id, medicine_name, description, searched_at FROM MEDICINE_HISTORY WHERE id = ?'
      )
      .get(result.lastInsertRowid);

    return res.status(201).json({
      message: 'Medicine search saved',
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
        'SELECT id, user_id, medicine_name, description, searched_at FROM MEDICINE_HISTORY WHERE user_id = ? ORDER BY searched_at DESC, id DESC'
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
      return res.status(400).json({ error: 'Invalid medicine record ID' });
    }

    const status = deleteOwnedRecord('MEDICINE_HISTORY', recordId, req.user.id);
    if (status === 'not_found') {
      return res.status(404).json({ error: 'Medicine record not found' });
    }
    if (status === 'forbidden') {
      return res
        .status(403)
        .json({ error: 'You can only delete your own medicine records' });
    }

    return res.status(200).json({ message: 'Medicine record deleted', id: recordId });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
