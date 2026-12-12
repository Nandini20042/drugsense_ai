import { BasePage } from './BasePage';

export class DatabasePage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('CHEMICAL DRUGS');
  }

  async searchCompound(query: string): Promise<void> {
    await this.enterTextByIndex(0, query);
  }

  async selectCompound(name: string): Promise<void> {
    await this.clickByDescriptionOrText(name);
  }
}
