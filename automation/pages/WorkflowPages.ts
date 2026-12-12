import { BasePage } from './BasePage';

export class DrugInputPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('SELECT AI PREDICTION MODEL');
  }

  async proceedToModelSelection(): Promise<void> {
    await this.clickByDescriptionOrText('SELECT AI PREDICTION MODEL');
  }
}

export class ModelSelectionPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('DeepDTI');
  }
}

export class PredictionResultsPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('Kd (Dissociation)');
  }
}

export class SettingsPage extends BasePage {
  async waitForScreen(): Promise<void> {
    await this.waitForContentDesc('SAVE CONFIGURATION');
  }

  async testBackendConnection(): Promise<void> {
    await this.clickByDescriptionOrText('Test Connection');
  }
}
