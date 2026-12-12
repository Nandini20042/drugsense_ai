import { BasePage } from './BasePage';

export class DashboardPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('Compound Library');
  }

  async openChatbot(): Promise<void> {
    await this.clickByDescriptionOrText('AI Copilot');
  }

  async openHistory(): Promise<void> {
    await this.clickByDescriptionOrText('History Log');
  }

  async openCatalog(): Promise<void> {
    await this.clickByDescriptionOrText('Compound Library');
  }

  async openSettings(): Promise<void> {
    await this.clickByDescriptionOrText('Settings');
  }

  async openSingleDocking(): Promise<void> {
    await this.clickByDescriptionOrText('Single Docking');
  }

  async logout(): Promise<void> {
    await this.clickByDescriptionOrText('Logout');
  }
}
