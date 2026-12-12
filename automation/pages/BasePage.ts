import { appiumConfig } from '../config/appium.config';
import type { AppiumBrowser } from '../drivers/driverFactory';

export class BasePage {
  constructor(protected readonly driver: AppiumBrowser) {}

  async waitForContentDesc(partialText: string, timeoutMs = appiumConfig.explicitWaitMs): Promise<void> {
    const selector = `android=new UiSelector().descriptionContains("${partialText}")`;
    const element = await this.driver.$(selector);
    await element.waitForExist({ timeout: timeoutMs });
  }

  async clickByDescriptionOrText(label: string): Promise<void> {
    try {
      await this.driver.hideKeyboard();
    } catch {
      // Keyboard already hidden
    }
    const byDesc = await this.driver.$(`android=new UiSelector().descriptionContains("${label}")`);
    if (await byDesc.isExisting()) {
      await byDesc.click();
      return;
    }
    const byText = await this.driver.$(`android=new UiSelector().textContains("${label}")`);
    await byText.waitForExist({ timeout: appiumConfig.explicitWaitMs });
    await byText.click();
  }

  async clickButtonByDescriptionOrText(label: string): Promise<void> {
    try {
      await this.driver.hideKeyboard();
    } catch {
      // Keyboard already hidden
    }
    const btnDesc = await this.driver.$(
      `android=new UiSelector().className("android.widget.Button").descriptionContains("${label}")`
    );
    if (await btnDesc.isExisting()) {
      await btnDesc.click();
      return;
    }
    const btnText = await this.driver.$(
      `android=new UiSelector().className("android.widget.Button").textContains("${label}")`
    );
    if (await btnText.isExisting()) {
      await btnText.click();
      return;
    }
    const clickableDesc = await this.driver.$(
      `android=new UiSelector().clickable(true).descriptionContains("${label}")`
    );
    if (await clickableDesc.isExisting()) {
      await clickableDesc.click();
      return;
    }
    await this.clickByDescriptionOrText(label);
  }

  async enterTextByIndex(index: number, value: string, verifyPlainText = false): Promise<void> {
    const maxAttempts = verifyPlainText ? 3 : 1;
    for (let attempt = 1; attempt <= maxAttempts; attempt += 1) {
      const initialFields = await this.driver.$$('android.widget.EditText');
      const initialCount = await initialFields.length;
      if (initialCount <= index) {
        throw new Error(`Expected EditText at index ${index}, found ${initialCount}`);
      }
      await initialFields[index].click();
      await this.driver.pause(250);

      const focusedFields = await this.driver.$$('android.widget.EditText');
      if ((await focusedFields.length) <= index) {
        throw new Error(`Lost EditText at index ${index} after focus`);
      }
      try {
        await focusedFields[index].clearValue();
      } catch {
        // Ignore clearValue error when field is empty
      }
      await this.driver.pause(100);

      const readyFields = await this.driver.$$('android.widget.EditText');
      if ((await readyFields.length) <= index) {
        throw new Error(`Lost EditText at index ${index} before setValue`);
      }
      await readyFields[index].setValue(value);
      await this.driver.pause(200);

      if (verifyPlainText) {
        const verifyFields = await this.driver.$$('android.widget.EditText');
        if ((await verifyFields.length) > index) {
          const currentText = (await verifyFields[index].getText()) || '';
          if (currentText.includes(value)) {
            break;
          }
          if (attempt < maxAttempts) {
            await this.driver.pause(250);
            continue;
          }
          throw new Error(
            `Text verification failed at EditText[${index}]: expected "${value}", got "${currentText}"`
          );
        }
      }
    }

    try {
      await this.driver.hideKeyboard();
    } catch {
      // Soft keyboard may already be hidden
    }
    await this.driver.pause(150);
  }

  async hasAnyInPageSource(labels: string[]): Promise<string | null> {
    const xml = await this.driver.getPageSource();
    for (const label of labels) {
      if (xml.includes(label)) {
        return label;
      }
    }
    return null;
  }

  async isTextVisible(label: string): Promise<boolean> {
    const byDesc = await this.driver.$(`android=new UiSelector().descriptionContains("${label}")`);
    if (await byDesc.isExisting()) return true;
    const byText = await this.driver.$(`android=new UiSelector().textContains("${label}")`);
    return byText.isExisting();
  }
}
