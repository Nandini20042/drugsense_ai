const BasePage = require('./BasePage');

class AdminDashboardPage extends BasePage {
  async waitForAccessDenied() {
    await this.waitForSemanticsText('Admin Access Required');
  }

  async waitForAdminDashboard() {
    await this.waitForSemanticsText('ADMIN DATABASE MONITOR');
  }
}

module.exports = AdminDashboardPage;
