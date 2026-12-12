# DrugSense AI — Android Appium E2E Automation Framework

TypeScript + WebdriverIO + Appium (`UiAutomator2`) framework implementing Page Object Model, data-driven testing, parallel workers, retry logic, screenshots, logs, and multi-format reporting (`Test Results/`).

## Folder Structure
- `config/` — Appium capabilities, ports, worker counts, quality thresholds
- `drivers/` — WebdriverIO Android driver factory & Appium `/status` health check
- `pages/` — Page Object Model classes for every DrugSense AI screen
- `data/` — 510 structured test cases across 20 modules (`testCasesCatalog.ts`)
- `resources/` — External test data (`test-data.json`)
- `tests/` — Appium test specifications mapped to Page Objects
- `runners/` — Parallel execution & retry runner (`parallelRunner.ts`)
- `listeners/` — Structured execution listener & file logger
- `utils/` — Excel (7-sheet workbook + split reports), HTML, JSON, Markdown, and screenshot generators

## Local Execution Guide
1. Build debug APK:
   ```powershell
   flutter build apk --debug
   ```
2. Start Android Emulator (`adb devices` shows `device`) and Appium Server:
   ```powershell
   appium --port 4723
   ```
3. Run tests and generate `Test Results/`:
   ```powershell
   cd automation
   npm install
   npm test
   # Or parallel workers:
   npm run test:parallel
   ```
4. Validate 510-case catalog & generate blank/pending Excel/HTML/JSON report templates without an emulator:
   ```powershell
   npm run report:validate
   ```

## CI/CD Execution Guide
- `.github/workflows/android-e2e.yml` builds the APK, boots Android Emulator API 34, starts Appium, executes the E2E suite, uploads `Test Results/` artifacts (30-day retention), posts `$GITHUB_STEP_SUMMARY`, and triggers GitHub Pages deployment.
- `.github/workflows/deploy-reports.yml` publishes `reports/latest/` and archives `reports/history/build-<run_number>/` to GitHub Pages.

## Repository Configuration Guide
1. Enable **Settings -> Pages -> Source: GitHub Actions** (or `gh-pages` branch).
2. Ensure Actions permissions allow `pages: write` and `id-token: write`.

## Troubleshooting
- **Emulator timeout in CI**: Verify KVM acceleration (`ubuntu-latest` supports KVM) or increase `emulator-options`.
- **Appium port busy**: Override with `APPIUM_PORT=4725`.
- **APK missing**: Set `APK_PATH` or run `flutter build apk --debug` first.
