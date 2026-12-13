import { remote } from 'webdriverio';
import { appiumConfig } from '../config/appium.config';

export type AppiumBrowser = Awaited<ReturnType<typeof remote>>;
type RemoteOptions = Parameters<typeof remote>[0];

export async function verifyAppiumHealth(): Promise<boolean> {
  const url = `${appiumConfig.protocol}://${appiumConfig.hostname}:${appiumConfig.port}${appiumConfig.path}status`;
  try {
    const res = await fetch(url);
    return res.ok;
  } catch {
    return false;
  }
}

export async function createAndroidDriver(workerIndex = 0): Promise<AppiumBrowser> {
  const systemPort = 8200 + workerIndex;
  const capabilities: Record<string, unknown> = {
    platformName: 'Android',
    'appium:automationName': appiumConfig.automationName,
    'appium:deviceName': appiumConfig.deviceName,
    'appium:platformVersion': appiumConfig.platformVersion,
    'appium:appPackage': appiumConfig.appPackage,
    'appium:appActivity': appiumConfig.appActivity,
    'appium:systemPort': systemPort,
    'appium:noReset': appiumConfig.noReset,
    'appium:skipServerInstallation': appiumConfig.skipServerInstallation,
    'appium:skipDeviceInitialization': appiumConfig.skipServerInstallation,
    'appium:ignoreHiddenApiPolicyError': true,
    'appium:newCommandTimeout': 180,
    'appium:autoGrantPermissions': true,
  };

  if (appiumConfig.udid) {
    capabilities['appium:udid'] = appiumConfig.udid;
  }
  if (!appiumConfig.noReset) {
    capabilities['appium:app'] = appiumConfig.apkPath;
  }

  const options: RemoteOptions = {
    protocol: appiumConfig.protocol,
    hostname: appiumConfig.hostname,
    port: appiumConfig.port,
    path: appiumConfig.path,
    logLevel: 'warn',
    capabilities,
  };

  const driver = await remote(options);
  await driver.setTimeout({ implicit: appiumConfig.implicitWaitMs });
  return driver;
}
