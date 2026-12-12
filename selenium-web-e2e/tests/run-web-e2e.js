const fs = require('fs');
const path = require('path');
const config = require('../config/web.config');
const { createChromeDriver } = require('../utils/DriverFactory');
const { generateWebExcelReport } = require('../utils/ExcelReportGenerator');
const { generateWebHtmlReport } = require('../utils/HtmlReportGenerator');
const LoginPage = require('../pages/LoginPage');
const RegisterPage = require('../pages/RegisterPage');
const DashboardPage = require('../pages/DashboardPage');
const ChatbotPage = require('../pages/ChatbotPage');
const HistoryPage = require('../pages/HistoryPage');
const DatabasePage = require('../pages/DatabasePage');
const SettingsPage = require('../pages/SettingsPage');
const AdminDashboardPage = require('../pages/AdminDashboardPage');

async function runCase(driver, basePage, meta, fn, results) {
  const start = Date.now();
  let status = 'PASSED';
  let actual = meta.expected;
  let screenshot = '';

  try {
    await fn();
  } catch (err) {
    status = 'FAILED';
    actual = err && err.message ? err.message : String(err);
    try {
      screenshot = await basePage.captureScreenshot(`${meta.id}_fail`);
    } catch (_sErr) {
      screenshot = '';
    }
  }

  results.push({
    ...meta,
    status,
    durationMs: Date.now() - start,
    actual,
    screenshot,
  });
}

async function runWebE2E() {
  const driver = await createChromeDriver();
  const loginPage = new LoginPage(driver);
  const registerPage = new RegisterPage(driver);
  const dashboardPage = new DashboardPage(driver);
  const chatbotPage = new ChatbotPage(driver);
  const historyPage = new HistoryPage(driver);
  const databasePage = new DatabasePage(driver);
  const settingsPage = new SettingsPage(driver);
  const adminPage = new AdminDashboardPage(driver);

  const results = [];
  const uniqueEmail = `selenium_${Date.now()}@drugsense.ai`;
  const testPassword = 'TestPassword123';

  try {
    await runCase(
      driver,
      loginPage,
      {
        id: 'WEB_AUTH_001',
        module: 'Authentication',
        name: 'Fresh session opens Sign In screen by default',
        priority: 'P0',
        expected: 'Sign In screen rendered for unauthenticated session',
      },
      async () => {
        await loginPage.open('/');
        await loginPage.waitForSemanticsText('SIGN IN', 45000);
      },
      results
    );

    await runCase(
      driver,
      loginPage,
      {
        id: 'WEB_AUTHZ_001',
        module: 'Authorization',
        name: 'Protected /#/dashboard route blocks unauthenticated access',
        priority: 'P0',
        expected: 'Redirects unauthenticated request to Sign In',
      },
      async () => {
        await loginPage.open('/#/dashboard');
        await loginPage.waitForSignInScreen();
      },
      results
    );

    await runCase(
      driver,
      loginPage,
      {
        id: 'WEB_AUTHZ_002',
        module: 'Authorization',
        name: 'Protected /#/chatbot, /#/history, /#/admin block unauthenticated access',
        priority: 'P0',
        expected: 'Sign In rendered for all protected routes',
      },
      async () => {
        for (const route of ['/#/chatbot', '/#/history', '/#/admin']) {
          await loginPage.open(route);
          await loginPage.waitForSignInScreen();
        }
      },
      results
    );

    await runCase(
      driver,
      registerPage,
      {
        id: 'WEB_REG_001',
        module: 'Registration',
        name: 'Sign Up link navigates to Registration and redirects to Sign In',
        priority: 'P0',
        expected: 'New user created and redirected back to Sign In',
      },
      async () => {
        await loginPage.open('/#/login');
        await loginPage.goToSignUp();
        await registerPage.register('Selenium QA User', uniqueEmail, testPassword);
        await loginPage.waitForSignInScreen();
      },
      results
    );

    await runCase(
      driver,
      dashboardPage,
      {
        id: 'WEB_AUTH_002',
        module: 'Authentication',
        name: 'Valid login redirects to Home Dashboard',
        priority: 'P0',
        expected: 'Authenticated user lands on DrugSense AI Suite dashboard',
      },
      async () => {
        await loginPage.signIn(uniqueEmail, testPassword);
        await dashboardPage.waitForDashboard();
      },
      results
    );

    await runCase(
      driver,
      chatbotPage,
      {
        id: 'WEB_CHAT_001',
        module: 'AI Chatbot',
        name: 'Send AI query and persist chat history',
        priority: 'P1',
        expected: 'AI response shown and saved in chat history',
      },
      async () => {
        await dashboardPage.openChatbot();
        await chatbotPage.sendSuggestionChip('Explain Kd Affinity Scale');
        await chatbotPage.waitForSemanticsText('Dissociation Constant');
        await chatbotPage.openSavedHistory();
        await chatbotPage.waitForSemanticsText('Saved Chat History');
      },
      results
    );

    await runCase(
      driver,
      databasePage,
      {
        id: 'WEB_MED_001',
        module: 'Medicine History',
        name: 'Select compound in Catalog and verify Medicine History tab',
        priority: 'P1',
        expected: 'Aspirin appears in Medicine History',
      },
      async () => {
        await dashboardPage.open('/#/dashboard');
        await dashboardPage.waitForDashboard();
        await dashboardPage.openDatabaseTab();
        await databasePage.selectCompound('Aspirin');
        await dashboardPage.openHistoryTab();
        await historyPage.openMedicineHistoryTab();
        await historyPage.waitForSemanticsText('Aspirin');
      },
      results
    );

    await runCase(
      driver,
      settingsPage,
      {
        id: 'WEB_SET_001',
        module: 'Settings',
        name: 'Settings screen shows authenticated user profile',
        priority: 'P2',
        expected: 'Authenticated user email visible in Settings',
      },
      async () => {
        await dashboardPage.openSettingsTab();
        await settingsPage.waitForSettings();
        await settingsPage.waitForSemanticsText(uniqueEmail);
      },
      results
    );

    await runCase(
      driver,
      adminPage,
      {
        id: 'WEB_RBAC_001',
        module: 'RBAC',
        name: 'Standard user cannot access Admin Dashboard',
        priority: 'P0',
        expected: 'Access Denied screen displayed for non-admin user',
      },
      async () => {
        await adminPage.open('/#/admin');
        await adminPage.waitForAccessDenied();
      },
      results
    );

    await runCase(
      driver,
      loginPage,
      {
        id: 'WEB_AUTH_003',
        module: 'Authentication',
        name: 'Logout clears JWT session and returns to Sign In',
        priority: 'P0',
        expected: 'User signed out and returned to Sign In',
      },
      async () => {
        await dashboardPage.open('/#/dashboard');
        await dashboardPage.waitForDashboard();
        await dashboardPage.logout();
        await loginPage.waitForSignInScreen();
      },
      results
    );
  } finally {
    await driver.quit();
  }

  const reportsDir = path.resolve(__dirname, '..', 'reports');
  fs.mkdirSync(reportsDir, { recursive: true });
  const excelPath = path.join(reportsDir, 'Selenium_Web_E2E_Report.xlsx');
  const htmlPath = path.join(reportsDir, 'web-e2e-report.html');
  const jsonPath = path.join(reportsDir, 'web-e2e-results.json');

  await generateWebExcelReport(results, excelPath);
  generateWebHtmlReport(results, htmlPath);
  fs.writeFileSync(jsonPath, JSON.stringify({ baseUrl: config.baseUrl, results }, null, 2));

  const passed = results.filter((r) => r.status === 'PASSED').length;
  const failed = results.filter((r) => r.status === 'FAILED').length;
  console.log(`Selenium Web E2E complete: ${passed}/${results.length} passed, ${failed} failed`);
  console.log(`Excel report: ${excelPath}`);
  console.log(`HTML report:  ${htmlPath}`);

  if (failed > 0) {
    process.exitCode = 1;
  }
}

runWebE2E().catch((err) => {
  console.error('Selenium Web E2E execution error:', err);
  process.exit(1);
});
