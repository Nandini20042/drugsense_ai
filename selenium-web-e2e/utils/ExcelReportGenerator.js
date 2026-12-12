const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

async function generateWebExcelReport(results, outputPath) {
  fs.mkdirSync(path.dirname(outputPath), { recursive: true });
  const workbook = new ExcelJS.Workbook();
  workbook.creator = 'DrugSense AI Selenium QA Suite';
  workbook.created = new Date();

  const summarySheet = workbook.addWorksheet('Execution Summary');
  summarySheet.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 28 },
  ];

  const total = results.length;
  const passed = results.filter((r) => r.status === 'PASSED').length;
  const failed = results.filter((r) => r.status === 'FAILED').length;
  const skipped = results.filter((r) => r.status === 'SKIPPED').length;
  const totalDurationMs = results.reduce((sum, r) => sum + (r.durationMs || 0), 0);
  const passRate = total > 0 ? ((passed / total) * 100).toFixed(2) : '0.00';

  summarySheet.addRows([
    { metric: 'Project', value: 'DrugSense AI (Flutter Web)' },
    { metric: 'Framework', value: 'Node.js + Selenium WebDriver' },
    { metric: 'Executed At', value: new Date().toISOString() },
    { metric: 'Total Test Cases', value: total },
    { metric: 'Passed', value: passed },
    { metric: 'Failed', value: failed },
    { metric: 'Skipped', value: skipped },
    { metric: 'Pass Percentage', value: `${passRate}%` },
    { metric: 'Total Duration (ms)', value: totalDurationMs },
  ]);
  summarySheet.getRow(1).font = { bold: true };

  const detailSheet = workbook.addWorksheet('Executed Test Cases');
  detailSheet.columns = [
    { header: 'Test ID', key: 'id', width: 16 },
    { header: 'Module', key: 'module', width: 20 },
    { header: 'Test Name', key: 'name', width: 38 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Duration (ms)', key: 'durationMs', width: 15 },
    { header: 'Expected Result', key: 'expected', width: 36 },
    { header: 'Actual Result', key: 'actual', width: 42 },
    { header: 'Screenshot', key: 'screenshot', width: 45 },
  ];
  detailSheet.addRows(results);
  detailSheet.getRow(1).font = { bold: true };

  const moduleMap = new Map();
  for (const r of results) {
    if (!moduleMap.has(r.module)) {
      moduleMap.set(r.module, { module: r.module, total: 0, passed: 0, failed: 0, skipped: 0 });
    }
    const entry = moduleMap.get(r.module);
    entry.total += 1;
    if (r.status === 'PASSED') entry.passed += 1;
    else if (r.status === 'FAILED') entry.failed += 1;
    else entry.skipped += 1;
  }

  const moduleSheet = workbook.addWorksheet('Module Analysis');
  moduleSheet.columns = [
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Skipped', key: 'skipped', width: 12 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
  ];
  for (const m of moduleMap.values()) {
    moduleSheet.addRow({
      ...m,
      passRate: m.total > 0 ? ((m.passed / m.total) * 100).toFixed(2) : '0.00',
    });
  }
  moduleSheet.getRow(1).font = { bold: true };

  const failedSheet = workbook.addWorksheet('Failed Test Cases');
  failedSheet.columns = detailSheet.columns;
  failedSheet.addRows(results.filter((r) => r.status === 'FAILED'));
  failedSheet.getRow(1).font = { bold: true };

  await workbook.xlsx.writeFile(outputPath);
  return outputPath;
}

module.exports = {
  generateWebExcelReport,
};
