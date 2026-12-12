const express = require('express');
const { db } = require('../db/database');

const router = express.Router();

router.get('/', (req, res, next) => {
  try {
    const row = db.prepare('SELECT 1 AS ok').get();
    return res.status(200).json({
      status: 'ok',
      database: row && row.ok === 1 ? 'connected' : 'error',
      timestamp: new Date().toISOString(),
    });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
