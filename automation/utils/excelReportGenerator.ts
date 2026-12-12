import fs from 'fs';
import path from 'path';
import ExcelJS from 'exceljs';
import type { AppiumTestCase } from '../data/testCasesCatalog';

export interface ExecutionMetadata {
  buildNumber: string;
  executionDate: string;
  commitSha: string;
  branch: string;
  apkVersion: string;
  deviceName: string;
  androidVersion: string;
  totalDurationMs: number;
}

function addCaseRows(sheet: ExcelJS.Worksheet, cases: AppiumTestCase[]): void {
  sheet.columns = [
    { header: 'Test ID', key: 'id', width: 16 },
    { header: 'Module', key: 'module', width: 22 },
    { header: 'Test Name', key: 'name', width: 44 },
    { header: 'Priority', key: 'priority', width: 10 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Pass/Fail', key: 'passFail', width: 12 },
    { header: 'Execution Time (ms)', key: 'executionTimeMs', width: 18 },
    { header: 'Preconditions', key: 'preconditions', width: 34 },
    { header: 'Test Steps', key: 'steps', width: 40 },
    { header: 'Test Data', key: 'testData', width: 28 },
    { header: 'Expected Result', key: 'expectedResult', width: 36 },
    { header: 'Actual Result', key: 'actualResult', width: 40 },
  ];
  sheet.addRows(cases);
  sheet.getRow(1).font = { bold: true };
}

export async function generateAllExcelReports(
  cases: AppiumTestCase[],
  meta: ExecutionMetadata,
  excelDir: string
): Promise<void> {
  fs.mkdirSync(excelDir, { recursive: true });

  const passed = cases.filter((c) => c.status === 'PASSED');
  const failed = cases.filter((c) => c.status === 'FAILED');
  const skipped = cases.filter((c) => c.status === 'SKIPPED');
  const blocked = cases.filter((c) => c.status === 'BLOCKED');
  const executed = cases.filter((c) => c.status !== 'NOT_EXECUTED');

  const passRate = executed.length > 0 ? ((passed.length / executed.length) * 100).toFixed(2) : '0.00';

  // 1. Main Workbook: Automation_Test_Report.xlsx (7 required sheets)
  const mainWb = new ExcelJS.Workbook();
  mainWb.creator = 'DrugSense AI Mobile QA Automation';
  mainWb.created = new Date();

  addCaseRows(mainWb.addWorksheet('Executed Test Cases'), cases);
  addCaseRows(mainWb.addWorksheet('Passed Tests'), passed);
  addCaseRows(mainWb.addWorksheet('Failed Tests'), failed);
  addCaseRows(mainWb.addWorksheet('Skipped Tests'), skipped);

  const metricsSheet = mainWb.addWorksheet('Execution Metrics');
  metricsSheet.columns = [
    { header: 'Metric', key: 'metric', width: 30 },
    { header: 'Value', key: 'value', width: 34 },
  ];
  metricsSheet.addRows([
    { metric: 'Build Number', value: meta.buildNumber },
    { metric: 'Execution Date', value: meta.executionDate },
    { metric: 'Git Commit', value: meta.commitSha },
    { metric: 'Branch', value: meta.branch },
    { metric: 'APK Version', value: meta.apkVersion },
    { metric: 'Device', value: meta.deviceName },
    { metric: 'Android Version', value: meta.androidVersion },
    { metric: 'Total Test Cases', value: cases.length },
    { metric: 'Executed', value: executed.length },
    { metric: 'Passed', value: passed.length },
    { metric: 'Failed', value: failed.length },
    { metric: 'Skipped', value: skipped.length },
    { metric: 'Blocked', value: blocked.length },
    { metric: 'Pass Percentage', value: `${passRate}%` },
    { metric: 'Total Execution Duration (ms)', value: meta.totalDurationMs },
  ]);
  metricsSheet.getRow(1).font = { bold: true };

  const defectSheet = mainWb.addWorksheet('Defect Summary');
  defectSheet.columns = [
    { header: 'Test ID', key: 'id', width: 16 },
    { header: 'Module', key: 'module', width: 22 },
    { header: 'Priority', key: 'priority', width: 10 },
    { header: 'Failure Reason', key: 'failureReason', width: 48 },
    { header: 'Screenshot', key: 'screenshotPath', width: 42 },
  ];
  defectSheet.addRows(
    failed.map((f) => ({
      id: f.id,
      module: f.module,
      priority: f.priority,
      failureReason: f.failureReason || f.actualResult,
      screenshotPath: f.screenshotPath || '',
    }))
  );
  defectSheet.getRow(1).font = { bold: true };

  const passRateSheet = mainWb.addWorksheet('Pass Rate Summary');
  passRateSheet.columns = [
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Skipped', key: 'skipped', width: 12 },
    { header: 'Not Executed', key: 'notExecuted', width: 14 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
  ];

  const byModule = new Map<string, AppiumTestCase[]>();
  for (const tc of cases) {
    const list = byModule.get(tc.module) || [];
    list.push(tc);
    byModule.set(tc.module, list);
  }
  for (const [mod, list] of byModule.entries()) {
    const mPass = list.filter((c) => c.status === 'PASSED').length;
    const mFail = list.filter((c) => c.status === 'FAILED').length;
    const mSkip = list.filter((c) => c.status === 'SKIPPED').length;
    const mNotExec = list.filter((c) => c.status === 'NOT_EXECUTED').length;
    const mExec = list.length - mNotExec;
    passRateSheet.addRow({
      module: mod,
      total: list.length,
      passed: mPass,
      failed: mFail,
      skipped: mSkip,
      notExecuted: mNotExec,
      passRate: mExec > 0 ? ((mPass / mExec) * 100).toFixed(2) : '0.00',
    });
  }
  passRateSheet.getRow(1).font = { bold: true };

  await mainWb.xlsx.writeFile(path.join(excelDir, 'Automation_Test_Report.xlsx'));

  // 2. Passed_Test_Cases.xlsx
  const passedWb = new ExcelJS.Workbook();
  addCaseRows(passedWb.addWorksheet('Passed Tests'), passed);
  await passedWb.xlsx.writeFile(path.join(excelDir, 'Passed_Test_Cases.xlsx'));

  // 3. Failed_Test_Cases.xlsx
  const failedWb = new ExcelJS.Workbook();
  addCaseRows(failedWb.addWorksheet('Failed Tests'), failed);
  await failedWb.xlsx.writeFile(path.join(excelDir, 'Failed_Test_Cases.xlsx'));

  // 4. Execution_Summary.xlsx
  const summaryWb = new ExcelJS.Workbook();
  const sMetrics = summaryWb.addWorksheet('Execution Metrics');
  sMetrics.columns = metricsSheet.columns;
  sMetrics.addRows([
    { metric: 'Build Number', value: meta.buildNumber },
    { metric: 'Execution Date', value: meta.executionDate },
    { metric: 'Total Test Cases', value: cases.length },
    { metric: 'Executed', value: executed.length },
    { metric: 'Passed', value: passed.length },
    { metric: 'Failed', value: failed.length },
    { metric: 'Skipped', value: skipped.length },
    { metric: 'Pass Percentage', value: `${passRate}%` },
  ]);
  sMetrics.getRow(1).font = { bold: true };
  await summaryWb.xlsx.writeFile(path.join(excelDir, 'Execution_Summary.xlsx'));
}
