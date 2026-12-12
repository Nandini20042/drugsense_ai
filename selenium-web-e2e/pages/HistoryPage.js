const BasePage = require('./BasePage');

class HistoryPage extends BasePage {
  async waitForHistory() {
    await this.waitForSemanticsText('SIMULATION HISTORY');
  }

  async openMedicineHistoryTab() {
    await this.waitForHistory();
    await this.clickSemanticsLabel('MEDICINE HISTORY');
  }
}

module.exports = HistoryPage;
