import fs from 'fs';
import path from 'path';
import type { AppiumBrowser } from '../drivers/driverFactory';

export async function captureFailureScreenshot(
  driver: AppiumBrowser | null,
  screenshotsDir: string,
  testId: string
): Promise<string> {
  if (!driver) return '';
  fs.mkdirSync(screenshotsDir, { recursive: true });
  const filePath = path.join(screenshotsDir, `${testId}-${Date.now()}.png`);
  try {
    const base64 = await driver.takeScreenshot();
    fs.writeFileSync(filePath, base64, 'base64');
    return filePath;
  } catch {
    return '';
  }
}
