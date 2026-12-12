const BasePage = require('./BasePage');

class RegisterPage extends BasePage {
  async waitForRegisterScreen() {
    await this.waitForSemanticsText('CREATE ACCOUNT');
  }

  async register(name, email, password) {
    await this.waitForRegisterScreen();
    await this.typeIntoSemanticsInput(0, name);
    await this.typeIntoSemanticsInput(1, email);
    await this.typeIntoSemanticsInput(2, password);
    await this.clickSemanticsLabel('CREATE ACCOUNT');
  }
}

module.exports = RegisterPage;
