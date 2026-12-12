const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const chatRoutes = require('./routes/chatRoutes');
const medicineRoutes = require('./routes/medicineRoutes');
const healthRoutes = require('./routes/healthRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();

function buildCorsOptions() {
  const rawOrigins = (process.env.CORS_ORIGIN || '*').trim();
  if (rawOrigins === '*') {
    return {
      origin: true,
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
      allowedHeaders: ['Content-Type', 'Authorization'],
    };
  }

  const allowedList = rawOrigins
    .split(',')
    .map((item) => item.trim())
    .filter(Boolean);

  return {
    origin(origin, callback) {
      // Allow requests with no Origin header (e.g., Android native apps, curl)
      if (!origin || allowedList.includes(origin)) {
        return callback(null, true);
      }
      return callback(new Error('Origin not allowed by CORS'));
    },
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  };
}

app.use(cors(buildCorsOptions()));
app.use(express.json({ limit: '1mb' }));

app.use('/api/health', healthRoutes);
app.use('/api/auth', authRoutes);
app.use('/api/chat', chatRoutes);
app.use('/api/medicine', medicineRoutes);
app.use('/api/admin', adminRoutes);

function resolveStaticWebDir() {
  const candidates = [
    process.env.STATIC_WEB_DIR,
    path.resolve(__dirname, '..', 'public'),
    path.resolve(__dirname, '..', '..', 'build', 'web'),
  ].filter(Boolean);
  return candidates.find((dir) => fs.existsSync(path.join(dir, 'index.html'))) || null;
}

const staticWebDir = resolveStaticWebDir();
if (staticWebDir) {
  app.use(express.static(staticWebDir));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api/') || req.path === '/api') {
      return next();
    }
    return res.sendFile(path.join(staticWebDir, 'index.html'));
  });
}

app.use((req, res) => {
  res.status(404).json({ error: 'Endpoint not found' });
});

app.use((err, req, res, _next) => {
  if (err && err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'Invalid JSON request body' });
  }
  console.error('Unhandled backend error:', err.message);
  return res.status(500).json({ error: 'Internal server error' });
});

module.exports = app;
