const BasePage = require('./BasePage');

class ChatbotPage extends BasePage {
  async waitForChatbot() {
    await this.waitForSemanticsText('DrugSense Copilot');
  }

  async sendSuggestionChip(label = 'Explain Kd Affinity Scale') {
    await this.waitForChatbot();
    await this.clickSemanticsLabel(label);
  }

  async openSavedHistory() {
    await this.clickSemanticsLabel('Saved Chat History');
  }
}

module.exports = ChatbotPage;
