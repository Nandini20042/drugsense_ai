import type { AppiumTestCase } from '../data/testCasesCatalog';
import { Logger } from '../utils/logger';

export class TestListener {
  constructor(private readonly logger: Logger) {}

  onTestStart(tc: AppiumTestCase, workerId: number): void {
    this.logger.info(`[Worker-${workerId}] START ${tc.id} (${tc.module}): ${tc.name}`);
  }

  onTestSuccess(tc: AppiumTestCase, workerId: number): void {
    this.logger.info(
      `[Worker-${workerId}] PASS  ${tc.id} in ${tc.executionTimeMs}ms`
    );
  }

  onTestFailure(tc: AppiumTestCase, workerId: number): void {
    this.logger.error(
      `[Worker-${workerId}] FAIL  ${tc.id}: ${tc.failureReason || tc.actualResult}`
    );
  }
}
