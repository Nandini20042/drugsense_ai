const { Key } = require('selenium-webdriver');
const BasePage = require('./BasePage');

class DatabasePage extends BasePage {
  async waitForDatabase() {
    await this.waitForSemanticsText('COMPOUND CATALOG');
  }

  async selectCompound(name = 'Aspirin') {
    await this.waitForDatabase();
    await this.driver.sleep(400);
    await this.typeIntoInputByLabel('catalog', name);
    await this.driver.actions({ async: true }).sendKeys(Key.ENTER).perform();
    await this.driver.sleep(800);
    await this.clickSemanticsLabel(name);
  }
}

module.exports = DatabasePage;
