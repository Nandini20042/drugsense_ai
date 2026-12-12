const BasePage = require('./BasePage');

class LoginPage extends BasePage {
  async waitForSignInScreen() {
    await this.waitForSemanticsText('SIGN IN');
  }

  async signIn(email, password) {
    await this.waitForSignInScreen();
    await this.typeIntoSemanticsInput(0, email);
    await this.typeIntoSemanticsInput(1, password);
    await this.clickSemanticsLabel('SIGN IN');
  }

  async goToSignUp() {
    await this.waitForSignInScreen();
    await this.clickSemanticsLabel('Sign Up');
  }
}

module.exports = LoginPage;
