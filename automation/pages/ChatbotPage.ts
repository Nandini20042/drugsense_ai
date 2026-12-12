import { BasePage } from './BasePage';

export class ChatbotPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('Explain Kd Affinity Scale');
  }

  async askQuestion(prompt: string): Promise<void> {
    await this.waitForScreen();
    await this.enterTextByIndex(0, prompt);
    await this.clickByDescriptionOrText('Send');
  }

  async tapQuickChip(label: string): Promise<void> {
    await this.clickByDescriptionOrText(label);
  }

  async openSavedHistory(): Promise<void> {
    await this.clickByDescriptionOrText('Saved Chat History');
  }
}
