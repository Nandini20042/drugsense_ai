import fs from 'fs';
import path from 'path';
import type { AppiumTestCase } from '../data/testCasesCatalog';
import type { ExecutionMetadata } from './excelReportGenerator';

function esc(val: string | undefined): string {
  return String(val || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

export function generateHtmlReports(
  cases: AppiumTestCase[],
  meta: ExecutionMetadata,
  htmlDir: string
): void {
  fs.mkdirSync(htmlDir, { recursive: true });

  const passed = cases.filter((c) => c.status === 'PASSED');
  const failed = cases.filter((c) => c.status === 'FAILED');
  const skipped = cases.filter((c) => c.status === 'SKIPPED');
  const executed = cases.filter((c) => c.status !== 'NOT_EXECUTED');
  const passPct = executed.length > 0 ? ((passed.length / executed.length) * 100).toFixed(2) : '0.00';

  const rowsHtml = cases
    .map(
      (c) => `
      <tr>
        <td>${esc(c.id)}</td>
        <td>${esc(c.module)}</td>
        <td>${esc(c.name)}</td>
        <td>${esc(c.priority)}</td>
        <td class="st-${c.status.toLowerCase()}">${esc(c.status)}</td>
        <td>${c.executionTimeMs} ms</td>
        <td>${esc(c.failureReason || c.actualResult)}</td>
      </tr>`
    )
    .join('\n');

  const executionReportHtml = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>DrugSense AI — Android Appium E2E Execution Report</title>
  <style>
    body { font-family: Arial, sans-serif; margin: 24px; background: #edf3f1; color: #1a433d; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 12px; margin: 18px 0; }
    .card { background: #fff; padding: 14px 18px; border-radius: 12px; border: 1px solid #d5e5e1; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 8px 10px; border-bottom: 1px solid #e7efed; text-align: left; font-size: 12px; }
    th { background: #e6f4f1; }
    .st-passed { color: #1b7f4b; font-weight: bold; }
    .st-failed { color: #c62828; font-weight: bold; }
    .st-skipped, .st-not_executed { color: #616161; font-weight: bold; }
  </style>
</head>
<body>
  <h1>DrugSense AI — Android Appium E2E Execution Report</h1>
  <p>Build: ${esc(meta.buildNumber)} | Date: ${esc(meta.executionDate)} | Device: ${esc(meta.deviceName)} (Android ${esc(meta.androidVersion)}) | APK: ${esc(meta.apkVersion)}</p>
  <div class="grid">
    <div class="card"><div>Total Tests</div><h2>${cases.length}</h2></div>
    <div class="card"><div>Executed</div><h2>${executed.length}</h2></div>
    <div class="card"><div>Passed</div><h2 class="st-passed">${passed.length}</h2></div>
    <div class="card"><div>Failed</div><h2 class="st-failed">${failed.length}</h2></div>
    <div class="card"><div>Skipped</div><h2>${skipped.length}</h2></div>
    <div class="card"><div>Pass Percentage</div><h2>${passPct}%</h2></div>
    <div class="card"><div>Duration</div><h2>${(meta.totalDurationMs / 1000).toFixed(2)}s</h2></div>
  </div>
  <h2>Test Case Details</h2>
  <table>
    <thead><tr><th>ID</th><th>Module</th><th>Test Name</th><th>Priority</th><th>Status</th><th>Time</th><th>Details</th></tr></thead>
    <tbody>${rowsHtml}</tbody>
  </table>
</body>
</html>`;

  fs.writeFileSync(path.join(htmlDir, 'execution-report.html'), executionReportHtml);

  const dashboardHtml = `<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8" /><title>DrugSense AI QA Dashboard</title></head>
<body style="font-family: Arial, sans-serif; margin: 24px; background: #edf3f1; color: #1a433d;">
  <h1>DrugSense AI Mobile QA Dashboard</h1>
  <p><a href="execution-report.html">View Full Execution Report</a> | <a href="trends.html">View Historical Trends</a></p>
  <p>Total Catalog: <strong>${cases.length}</strong> | Executed: <strong>${executed.length}</strong> | Passed: <strong>${passed.length}</strong> | Failed: <strong>${failed.length}</strong> | Pass Rate: <strong>${passPct}%</strong></p>
</body>
</html>`;
  fs.writeFileSync(path.join(htmlDir, 'dashboard.html'), dashboardHtml);

  const trendsHtml = `<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8" /><title>DrugSense AI Historical Trends</title></head>
<body style="font-family: Arial, sans-serif; margin: 24px; background: #edf3f1; color: #1a433d;">
  <h1>DrugSense AI Historical Build Trends</h1>
  <table border="1" cellpadding="8" cellspacing="0" style="background:#fff; border-collapse: collapse;">
    <tr><th>Build</th><th>Date</th><th>Total</th><th>Executed</th><th>Passed</th><th>Failed</th><th>Pass %</th></tr>
    <tr><td>${esc(meta.buildNumber)}</td><td>${esc(meta.executionDate)}</td><td>${cases.length}</td><td>${executed.length}</td><td>${passed.length}</td><td>${failed.length}</td><td>${passPct}%</td></tr>
  </table>
</body>
</html>`;
  fs.writeFileSync(path.join(htmlDir, 'trends.html'), trendsHtml);
}
