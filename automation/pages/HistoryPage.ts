import { BasePage } from './BasePage';

export class HistoryPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('MEDICINE HISTORY');
  }

  async switchToMedicineTab(): Promise<void> {
    await this.clickByDescriptionOrText('MEDICINE HISTORY');
  }
}
