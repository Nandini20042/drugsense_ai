import { BasePage } from './BasePage';

export class LoginPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('SIGN IN');
  }

  async login(email: string, password: string): Promise<void> {
    await this.waitForScreen();
    await this.enterTextByIndex(0, email, true);
    await this.enterTextByIndex(1, password, false);
    await this.clickButtonByDescriptionOrText('SIGN IN');
  }

  async openSignUp(): Promise<void> {
    await this.clickByDescriptionOrText('Sign Up');
  }
}
