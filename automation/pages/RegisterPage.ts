import { BasePage } from './BasePage';

export class RegisterPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('CREATE ACCOUNT');
  }

  async register(name: string, email: string, password: string): Promise<void> {
    await this.waitForScreen();
    await this.enterTextByIndex(0, name, true);
    await this.enterTextByIndex(1, email, true);
    await this.enterTextByIndex(2, password, false);
    await this.clickButtonByDescriptionOrText('CREATE ACCOUNT');
  }
}
