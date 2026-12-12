module.exports = {
  baseUrl: process.env.WEB_BASE_URL || 'http://localhost:8080',
  apiBaseUrl: process.env.API_BASE_URL || 'http://localhost:3000',
  headless: process.env.HEADLESS === 'true',
  implicitWaitMs: 3000,
  explicitWaitMs: 35000,
  pageLoadTimeoutMs: 45000,
};
