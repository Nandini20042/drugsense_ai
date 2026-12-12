const BasePage = require('./BasePage');

class SettingsPage extends BasePage {
  async waitForSettings() {
    await this.waitForSemanticsText('SYSTEM CONFIGURATION');
  }
}

module.exports = SettingsPage;
