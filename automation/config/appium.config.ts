import path from 'path';

export interface AppiumConfig {
  protocol: 'http' | 'https';
  hostname: string;
  port: number;
  path: string;
  workers: number;
  maxRetries: number;
  implicitWaitMs: number;
  explicitWaitMs: number;
  apkPath: string;
  appPackage: string;
  appActivity: string;
  udid: string;
  deviceName: string;
  platformVersion: string;
  automationName: string;
  noReset: boolean;
  skipServerInstallation: boolean;
  criticalFailureThresholdPercent: number;
}

export const appiumConfig: AppiumConfig = {
  protocol: 'http',
  hostname: process.env.APPIUM_HOST || '127.0.0.1',
  port: Number(process.env.APPIUM_PORT) || 4723,
  path: process.env.APPIUM_PATH || '/',
  workers: Math.max(1, Number(process.env.WORKERS) || 1),
  maxRetries: Math.max(0, Number(process.env.MAX_RETRIES) || 1),
  implicitWaitMs: 2500,
  explicitWaitMs: 12000,
  apkPath:
    process.env.APK_PATH ||
    path.resolve(__dirname, '..', '..', 'build', 'app', 'outputs', 'flutter-apk', 'app-debug.apk'),
  appPackage: process.env.APP_PACKAGE || 'com.example.drugsense_ai',
  appActivity: process.env.APP_ACTIVITY || '.MainActivity',
  udid: process.env.APPIUM_UDID || '',
  deviceName: process.env.ANDROID_DEVICE_NAME || 'Android Emulator',
  platformVersion: process.env.ANDROID_PLATFORM_VERSION || '14.0',
  automationName: 'UiAutomator2',
  noReset: process.env.APPIUM_NO_RESET === 'true',
  skipServerInstallation: process.env.SKIP_SERVER_INSTALL === 'true',
  criticalFailureThresholdPercent: 5,
};
