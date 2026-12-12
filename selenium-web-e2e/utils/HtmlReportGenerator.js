const fs = require('fs');
const path = require('path');

function escapeHtml(text) {
  return String(text || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function generateWebHtmlReport(results, outputPath) {
  fs.mkdirSync(path.dirname(outputPath), { recursive: true });
  const total = results.length;
  const passed = results.filter((r) => r.status === 'PASSED').length;
  const failed = results.filter((r) => r.status === 'FAILED').length;
  const passRate = total > 0 ? ((passed / total) * 100).toFixed(2) : '0.00';

  const rows = results
    .map(
      (r) => `
      <tr>
        <td>${escapeHtml(r.id)}</td>
        <td>${escapeHtml(r.module)}</td>
        <td>${escapeHtml(r.name)}</td>
        <td>${escapeHtml(r.priority)}</td>
        <td class="${r.status.toLowerCase()}">${escapeHtml(r.status)}</td>
        <td>${r.durationMs} ms</td>
        <td>${escapeHtml(r.actual)}</td>
      </tr>`
    )
    .join('\n');

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>DrugSense AI - Selenium Web E2E Report</title>
  <style>
    body { font-family: Arial, sans-serif; margin: 24px; background: #edf3f1; color: #1a433d; }
    .cards { display: flex; gap: 16px; margin-bottom: 20px; flex-wrap: wrap; }
    .card { background: #fff; padding: 16px 22px; border-radius: 12px; border: 1px solid #d5e5e1; min-width: 160px; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #e7efed; text-align: left; font-size: 13px; }
    th { background: #e6f4f1; }
    .passed { color: #1b7f4b; font-weight: bold; }
    .failed { color: #c62828; font-weight: bold; }
    .skipped { color: #757575; font-weight: bold; }
  </style>
</head>
<body>
  <h1>DrugSense AI — Selenium Web E2E Report</h1>
  <p>Generated at: ${new Date().toISOString()}</p>
  <div class="cards">
    <div class="card"><div>Total Tests</div><h2>${total}</h2></div>
    <div class="card"><div>Passed</div><h2 class="passed">${passed}</h2></div>
    <div class="card"><div>Failed</div><h2 class="failed">${failed}</h2></div>
    <div class="card"><div>Pass Rate</div><h2>${passRate}%</h2></div>
  </div>
  <table>
    <thead>
      <tr><th>Test ID</th><th>Module</th><th>Test Name</th><th>Priority</th><th>Status</th><th>Duration</th><th>Actual Result</th></tr>
    </thead>
    <tbody>${rows}</tbody>
  </table>
</body>
</html>`;

  fs.writeFileSync(outputPath, html);
  return outputPath;
}

module.exports = {
  generateWebHtmlReport,
};
