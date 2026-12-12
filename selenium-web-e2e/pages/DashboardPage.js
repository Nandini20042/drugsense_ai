const BasePage = require('./BasePage');

class DashboardPage extends BasePage {
  async waitForDashboard() {
    await this.waitForSemanticsText('DrugSense AI Suite');
  }

  async openChatbot() {
    await this.clickSemanticsLabel('AI Copilot');
  }

  async openHistoryTab() {
    await this.clickSemanticsLabel('History Log');
  }

  async openDatabaseTab() {
    await this.clickSemanticsLabel('Compound Library');
  }

  async openSettingsTab() {
    await this.clickSemanticsLabel('Settings');
  }

  async logout() {
    await this.clickSemanticsLabel('Logout');
  }
}

module.exports = DashboardPage;
