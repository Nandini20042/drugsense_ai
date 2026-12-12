const { Builder } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const config = require('../config/web.config');

async function createChromeDriver() {
  const options = new chrome.Options();
  options.addArguments('--window-size=1440,900');
  options.addArguments('--disable-gpu');
  options.addArguments('--no-sandbox');
  if (config.headless) {
    options.addArguments('--headless=new');
  }

  const driver = await new Builder()
    .forBrowser('chrome')
    .setChromeOptions(options)
    .build();

  await driver.manage().setTimeouts({
    implicit: config.implicitWaitMs,
    pageLoad: config.pageLoadTimeoutMs,
  });

  return driver;
}

module.exports = {
  createChromeDriver,
};
