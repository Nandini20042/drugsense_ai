const fs = require('fs');
const path = require('path');
const { Key, Origin, Button } = require('selenium-webdriver');
const config = require('../config/web.config');

class BasePage {
  constructor(driver) {
    this.driver = driver;
  }

  async open(routePath = '/') {
    const clean = routePath.startsWith('/') ? routePath : `/${routePath}`;
    await this.driver.get(`${config.baseUrl}${clean}`);
    await this.waitForFlutterReady();
  }

  async waitForFlutterReady() {
    await this.driver.wait(
      async () => {
        const ready = await this.driver.executeScript(
          'return document.readyState === "complete" && (document.querySelector("flutter-view, flt-glass-pane, canvas") !== null);'
        );
        return Boolean(ready);
      },
      config.explicitWaitMs,
      'Flutter Web canvas did not render within timeout'
    );
    await this.driver.sleep(1200);
  }

  async waitForSemanticsText(textSnippet, timeoutMs = config.explicitWaitMs) {
    await this.driver.wait(
      async () => {
        const found = await this.driver.executeScript(
          `
          const needle = arguments[0].toLowerCase();
          const nodes = document.querySelectorAll('flt-semantics, button, input, [role], [aria-label]');
          for (const el of nodes) {
            const label = (el.getAttribute('aria-label') || el.textContent || '').toLowerCase();
            if (label.includes(needle)) return true;
          }
          return (document.body.innerText || '').toLowerCase().includes(needle);
          `,
          textSnippet
        );
        return Boolean(found);
      },
      timeoutMs,
      `Expected UI semantics text "${textSnippet}" not found`
    );
  }

  async clickSemanticsLabel(labelSnippet) {
    await this.waitForSemanticsText(labelSnippet);
    const targetInfo = await this.driver.executeScript(
      `
      const needle = arguments[0].toLowerCase();
      const nodes = Array.from(
        document.querySelectorAll('flt-semantics, button, [role], [aria-label]')
      );
      const matches = nodes.filter(el => {
        if (el.tagName === 'FLT-SEMANTICS-HOST' || el.tagName === 'FLT-SEMANTICS-SCROLL-OVERFLOW') return false;
        const label = (el.getAttribute('aria-label') || el.textContent || '').trim().toLowerCase();
        if (!label.includes(needle)) return false;
        const r = el.getBoundingClientRect();
        return r.width > 0 && r.height > 0;
      });
      if (matches.length === 0) return null;

      const isButton = el => {
        const role = (el.getAttribute('role') || '').toLowerCase();
        const tag = el.tagName.toLowerCase();
        return role === 'button' || tag === 'button';
      };
      const isTab = el => (el.getAttribute('role') || '').toLowerCase() === 'tab';

      const exactBtn = matches.find(
        el => isButton(el) && (el.getAttribute('aria-label') || el.textContent || '').trim().toLowerCase() === needle
      );
      const exactTab = matches.find(
        el => isTab(el) && (el.getAttribute('aria-label') || el.textContent || '').trim().toLowerCase() === needle
      );
      const anyBtn = matches.find(isButton);
      const anyTab = matches.find(isTab);
      const preferred = exactBtn || exactTab || anyBtn || anyTab || matches[matches.length - 1];

      preferred.scrollIntoView({ block: 'center', inline: 'center' });
      const r = preferred.getBoundingClientRect();
      const useKeyboard = isButton(preferred) && !isTab(preferred);
      if (useKeyboard) {
        preferred.focus();
      } else {
        const host = document.querySelector('flt-semantics-host');
        if (host) host.style.pointerEvents = 'none';
        preferred.style.pointerEvents = 'none';
      }
      return {
        el: preferred,
        useKeyboard,
        x: Math.round(r.left + r.width / 2),
        y: Math.round(r.top + r.height / 2),
      };
      `,
      labelSnippet
    );

    if (!targetInfo) {
      throw new Error(`Unable to locate semantics element containing: ${labelSnippet}`);
    }

    if (targetInfo.useKeyboard) {
      await this.driver.actions({ async: true }).sendKeys(Key.ENTER).perform();
    } else {
      await this.driver
        .actions({ async: true })
        .move({ x: targetInfo.x, y: targetInfo.y, origin: Origin.VIEWPORT })
        .pause(80)
        .press(Button.LEFT)
        .pause(80)
        .release(Button.LEFT)
        .perform();
      await this.driver.executeScript(`
        const host = document.querySelector('flt-semantics-host');
        if (host) host.style.pointerEvents = '';
        if (arguments[0]) arguments[0].style.pointerEvents = '';
      `, targetInfo.el);
    }
    await this.driver.sleep(600);
  }

  async typeIntoSemanticsInput(index, value) {
    for (let attempt = 1; attempt <= 3; attempt += 1) {
      const inputEl = await this.driver.wait(
        async () => {
          return this.driver.executeScript(
            `
            const idx = arguments[0];
            const list = Array.from(document.querySelectorAll('input, textarea')).filter(el => {
              const r = el.getBoundingClientRect();
              return r.width > 0 && r.height > 0;
            });
            if (list.length <= idx) return null;
            const chosen = list[idx];
            chosen.scrollIntoView({ block: 'center' });
            chosen.click();
            chosen.focus();
            return chosen;
            `,
            index
          );
        },
        config.explicitWaitMs,
        `Input index ${index} not available`
      );

      await this.driver.sleep(200);
      await inputEl.sendKeys(Key.chord(Key.CONTROL, 'a'), Key.BACK_SPACE, value);
      await this.driver.sleep(300);

      const currentVal = await this.driver.executeScript(
        `
        const idx = arguments[0];
        const list = Array.from(document.querySelectorAll('input, textarea')).filter(el => {
          const r = el.getBoundingClientRect();
          return r.width > 0 && r.height > 0;
        });
        return list[idx] ? (list[idx].value || '') : '';
        `,
        index
      );
      if (currentVal && currentVal.includes(value)) {
        return;
      }
      if (attempt < 3) {
        await this.driver.sleep(400);
      }
    }
  }

  async typeIntoInputByLabel(labelSnippet, value) {
    const inputEl = await this.driver.wait(
      async () => {
        return this.driver.executeScript(
          `
          const needle = arguments[0].toLowerCase();
          const list = Array.from(document.querySelectorAll('input, textarea')).filter(el => {
            const lbl = (el.getAttribute('aria-label') || el.getAttribute('placeholder') || '').toLowerCase();
            const r = el.getBoundingClientRect();
            return lbl.includes(needle) && r.width > 0 && r.height > 0;
          });
          if (list.length === 0) return null;
          const chosen = list[0];
          chosen.scrollIntoView({ block: 'center' });
          chosen.focus();
          return chosen;
          `,
          labelSnippet
        );
      },
      config.explicitWaitMs,
      `Input matching "${labelSnippet}" not available`
    );

    await inputEl.sendKeys(Key.chord(Key.CONTROL, 'a'), Key.BACK_SPACE, value);
    await this.driver.sleep(300);
  }

  async clearBrowserSession() {
    await this.driver.executeScript('window.localStorage.clear(); window.sessionStorage.clear();');
  }

  async captureScreenshot(fileName) {
    const dir = path.resolve(__dirname, '..', 'screenshots');
    fs.mkdirSync(dir, { recursive: true });
    const filePath = path.join(dir, `${fileName}.png`);
    const base64 = await this.driver.takeScreenshot();
    fs.writeFileSync(filePath, base64, 'base64');
    return filePath;
  }
}

module.exports = BasePage;
