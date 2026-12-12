import { execSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { appiumConfig } from '../config/appium.config';
import { generateTestCaseCatalog, AppiumTestCase } from '../data/testCasesCatalog';
import { createAndroidDriver, verifyAppiumHealth, AppiumBrowser } from '../drivers/driverFactory';
import { TestListener } from '../listeners/testListener';
import { executeAppiumTestCase } from '../tests/androidE2ESpecs';
import { generateAllExcelReports, ExecutionMetadata } from '../utils/excelReportGenerator';
import { generateHtmlReports } from '../utils/htmlReportGenerator';
import { Logger } from '../utils/logger';
import { withRetry } from '../utils/retryHelper';
import { captureFailureScreenshot } from '../utils/screenshotHelper';
import { generateJsonAndSummary } from '../utils/summaryGenerator';

async function main(): Promise<void> {
  const validateOnly = process.argv.includes('--validate-catalog');
  const rootDir = path.resolve(__dirname, '..', '..');
  const testResultsRoot = path.join(rootDir, 'Test Results');
  const excelDir = path.join(testResultsRoot, 'Excel');
  const htmlDir = path.join(testResultsRoot, 'HTML');
  const jsonDir = path.join(testResultsRoot, 'JSON');
  const screenshotsDir = path.join(testResultsRoot, 'Screenshots');
  const logsDir = path.join(testResultsRoot, 'Logs');
  const summaryDir = path.join(testResultsRoot, 'Summary');

  const runId = process.env.GITHUB_RUN_NUMBER || `local-${Date.now()}`;
  const logger = new Logger(logsDir, runId);
  const listener = new TestListener(logger);
  const filterArgIdx = process.argv.indexOf('--filter');
  const filterId =
    process.env.TEST_FILTER ||
    (filterArgIdx >= 0 ? process.argv[filterArgIdx + 1] : '') ||
    '';
  const allCatalogCases: AppiumTestCase[] = generateTestCaseCatalog();
  const filterTokens = filterId
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const cases: AppiumTestCase[] = filterTokens.length > 0
    ? allCatalogCases.filter((c) => filterTokens.some((tok) => c.id === tok || c.id.startsWith(tok)))
    : allCatalogCases;

  logger.info(
    filterId
      ? `Filtered ${cases.length} test case(s) matching "${filterId}" from ${allCatalogCases.length} total.`
      : `Loaded ${cases.length} Appium test cases across 20 modules.`
  );

  const startMs = Date.now();

  if (validateOnly) {
    logger.info('Running in --validate-catalog mode (no Android emulator/Appium server attached).');
    for (const tc of cases) {
      tc.status = 'NOT_EXECUTED';
      tc.passFail = 'PENDING';
      tc.actualResult = 'Catalog validated; awaiting Android Emulator + Appium execution.';
    }
  } else {
    const healthy = await verifyAppiumHealth();
    if (!healthy) {
      logger.error(
        `Appium server is not reachable at ${appiumConfig.protocol}://${appiumConfig.hostname}:${appiumConfig.port}${appiumConfig.path}`
      );
      process.exitCode = 1;
      return;
    }

    const workersCount = appiumConfig.workers;
    let cursor = 0;

    async function runWorker(workerId: number): Promise<void> {
      let driver: AppiumBrowser | null = null;
      try {
        driver = await createAndroidDriver(workerId);
        while (cursor < cases.length) {
          const index = cursor;
          cursor += 1;
          const tc = cases[index];
          listener.onTestStart(tc, workerId);
          const caseStart = Date.now();

          try {
            const { result } = await withRetry(
              () => executeAppiumTestCase(driver as AppiumBrowser, tc, screenshotsDir),
              appiumConfig.maxRetries,
              (attempt, err) => {
                logger.warn(
                  `[Worker-${workerId}] Retrying ${tc.id} (attempt ${attempt}): ${
                    err instanceof Error ? err.message : String(err)
                  }`
                );
              }
            );
            tc.status = 'PASSED';
            tc.passFail = 'PASS';
            tc.actualResult = result.actual;
            if (result.screenshotPath) {
              tc.screenshotPath = result.screenshotPath;
            }
            tc.executionTimeMs = Date.now() - caseStart;
            listener.onTestSuccess(tc, workerId);
          } catch (err) {
            tc.status = 'FAILED';
            tc.passFail = 'FAIL';
            tc.failureReason = err instanceof Error ? err.message : String(err);
            tc.stackTrace = err instanceof Error ? err.stack : undefined;
            tc.actualResult = tc.failureReason;
            tc.executionTimeMs = Date.now() - caseStart;
            tc.screenshotPath = await captureFailureScreenshot(driver, screenshotsDir, tc.id);
            listener.onTestFailure(tc, workerId);
          }
        }
      } finally {
        if (driver) {
          await driver.deleteSession().catch(() => {});
        }
      }
    }

    await Promise.all(
      Array.from({ length: workersCount }, (_, idx) => runWorker(idx + 1))
    );

    try {
      const adbBin = process.env.ANDROID_HOME
        ? path.join(process.env.ANDROID_HOME, 'platform-tools', 'adb')
        : 'adb';
      const udidFlag = appiumConfig.udid ? `-s ${appiumConfig.udid}` : '';
      const logcatOut = execSync(`${adbBin} ${udidFlag} logcat -d -t 500`, {
        encoding: 'utf8',
        maxBuffer: 10 * 1024 * 1024,
      });
      fs.writeFileSync(path.join(logsDir, `adb-logcat-${runId}.log`), logcatOut);
      logger.info('Captured device logcat output.');
    } catch {
      logger.warn('Could not capture adb logcat.');
    }
  }

  const totalDurationMs = Date.now() - startMs;
  const meta: ExecutionMetadata = {
    buildNumber: process.env.GITHUB_RUN_NUMBER || 'local',
    executionDate: new Date().toISOString(),
    commitSha: process.env.GITHUB_SHA || 'local-workspace',
    branch: process.env.GITHUB_REF_NAME || 'main',
    apkVersion: process.env.APK_VERSION || '1.0.0+1',
    deviceName: appiumConfig.deviceName,
    androidVersion: appiumConfig.platformVersion,
    totalDurationMs,
  };

  if (filterId) {
    const failedCount = cases.filter((c) => c.status !== 'PASSED').length;
    logger.info(
      `Standalone filtered run complete (${cases.length - failedCount}/${cases.length} passed). Preserved existing 510-case reports.`
    );
    if (failedCount > 0) {
      process.exitCode = 1;
    }
    return;
  }

  await generateAllExcelReports(cases, meta, excelDir);
  generateHtmlReports(cases, meta, htmlDir);
  generateJsonAndSummary(cases, meta, jsonDir, summaryDir);

  logger.info(`Reports generated under ${testResultsRoot}`);

  if (!validateOnly) {
    const criticalCases = cases.filter((c) => c.priority === 'P0');
    const criticalFailed = criticalCases.filter((c) => c.status === 'FAILED').length;
    const criticalFailPct =
      criticalCases.length > 0 ? (criticalFailed / criticalCases.length) * 100 : 0;
    const executed = cases.filter((c) => c.status !== 'NOT_EXECUTED');
    const passed = cases.filter((c) => c.status === 'PASSED');
    const passPct = executed.length > 0 ? (passed.length / executed.length) * 100 : 0;

    if (criticalFailPct > appiumConfig.criticalFailureThresholdPercent || passPct < 95) {
      logger.error(
        `Quality gate failed: Pass=${passPct.toFixed(2)}%, CriticalFail=${criticalFailPct.toFixed(2)}%`
      );
      process.exitCode = 1;
    }
  }
}

main().catch((err) => {
  console.error('Runner crashed:', err);
  process.exit(1);
});
