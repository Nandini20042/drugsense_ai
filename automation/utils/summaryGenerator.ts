import fs from 'fs';
import path from 'path';
import type { AppiumTestCase } from '../data/testCasesCatalog';
import type { ExecutionMetadata } from './excelReportGenerator';

export function generateJsonAndSummary(
  cases: AppiumTestCase[],
  meta: ExecutionMetadata,
  jsonDir: string,
  summaryDir: string
): void {
  fs.mkdirSync(jsonDir, { recursive: true });
  fs.mkdirSync(summaryDir, { recursive: true });

  const passed = cases.filter((c) => c.status === 'PASSED');
  const failed = cases.filter((c) => c.status === 'FAILED');
  const skipped = cases.filter((c) => c.status === 'SKIPPED');
  const blocked = cases.filter((c) => c.status === 'BLOCKED');
  const executed = cases.filter((c) => c.status !== 'NOT_EXECUTED');
  const passPct = executed.length > 0 ? ((passed.length / executed.length) * 100).toFixed(2) : '0.00';
  const failPct = executed.length > 0 ? ((failed.length / executed.length) * 100).toFixed(2) : '0.00';

  fs.writeFileSync(
    path.join(jsonDir, 'execution-results.json'),
    JSON.stringify(
      {
        metadata: meta,
        metrics: {
          totalTestCases: cases.length,
          executed: executed.length,
          passed: passed.length,
          failed: failed.length,
          skipped: skipped.length,
          blocked: blocked.length,
          passPercentage: Number(passPct),
          failPercentage: Number(failPct),
        },
        cases,
      },
      null,
      2
    )
  );

  const passedLines = passed.slice(0, 25).map((c) => `✓ ${c.id} - ${c.name}`).join('\n');
  const failedLines = failed
    .map((c) => `✗ ${c.id} - ${c.name}\nReason: ${c.failureReason || c.actualResult}`)
    .join('\n\n');
  const skippedLines = skipped
    .slice(0, 25)
    .map((c) => `- ${c.id} - ${c.name}\nReason: ${c.actualResult}`)
    .join('\n');

  const md = `# Android Appium E2E Execution Summary

Build Number: ${meta.buildNumber}
Execution Date: ${meta.executionDate}
Git Commit: ${meta.commitSha}
Branch: ${meta.branch}

APK Version: ${meta.apkVersion}

Device: ${meta.deviceName}
Android Version: ${meta.androidVersion}

## Execution Metrics

- Total Test Cases: ${cases.length}
- Executed: ${executed.length}
- Passed: ${passed.length}
- Failed: ${failed.length}
- Skipped: ${skipped.length}
- Blocked: ${blocked.length}
- Pass Percentage: ${passPct}%
- Fail Percentage: ${failPct}%
- Execution Duration: ${(meta.totalDurationMs / 1000).toFixed(2)}s

## PASSED TESTS

${passedLines || 'None executed yet.'}

## FAILED TESTS

${failedLines || 'None.'}

## SKIPPED TESTS

${skippedLines || 'None.'}
`;

  fs.writeFileSync(path.join(summaryDir, 'summary.md'), md);
}
