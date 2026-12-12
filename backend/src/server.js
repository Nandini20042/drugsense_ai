const os = require('os');
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });

const app = require('./app');
const { dbFilePath } = require('./db/database');

const PORT = Number(process.env.PORT) || 3000;
const HOST = process.env.HOST || '0.0.0.0';

function getLanAddresses() {
  const interfaces = os.networkInterfaces();
  const addresses = [];
  for (const entries of Object.values(interfaces)) {
    if (!entries) continue;
    for (const info of entries) {
      if (info.family === 'IPv4' && !info.internal) {
        addresses.push(info.address);
      }
    }
  }
  return addresses;
}

app.listen(PORT, HOST, () => {
  console.log(`DrugSense AI backend running on http://${HOST}:${PORT}`);
  console.log(`SQLite database: ${dbFilePath}`);
  console.log(`Web URL:              http://localhost:${PORT}`);
  console.log(`Android Emulator URL: http://10.0.2.2:${PORT}`);
  const lanIps = getLanAddresses();
  for (const ip of lanIps) {
    console.log(`Physical Device URL:  http://${ip}:${PORT}`);
  }
});
