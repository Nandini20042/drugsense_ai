import testData from '../resources/test-data.json';

export type TestStatus = 'PASSED' | 'FAILED' | 'SKIPPED' | 'BLOCKED' | 'NOT_EXECUTED';

export interface AppiumTestCase {
  id: string;
  module: string;
  prefix: string;
  name: string;
  priority: 'P0' | 'P1' | 'P2' | 'P3';
  preconditions: string;
  steps: string;
  testData: string;
  expectedResult: string;
  actualResult: string;
  status: TestStatus;
  passFail: 'PASS' | 'FAIL' | 'SKIP' | 'BLOCKED' | 'PENDING';
  executionTimeMs: number;
  screenshotPath?: string;
  failureReason?: string;
  stackTrace?: string;
}

interface ModuleSpec {
  module: string;
  prefix: string;
  count: number;
  priority: 'P0' | 'P1' | 'P2' | 'P3';
  scenarios: string[];
  preconditions: string;
  stepsTemplate: (scenario: string) => string;
  dataProvider: (idx: number) => string;
  expectedTemplate: (scenario: string) => string;
}

const MODULE_SPECS: ModuleSpec[] = [
  {
    module: 'Authentication',
    prefix: 'TC_AUTH',
    count: 40,
    priority: 'P0',
    scenarios: [
      'Valid Login with Registered Email and Password',
      'Invalid Password Shows Error Message',
      'Unregistered Email Rejected with HTTP 401',
      'Empty Email Field Validation on Sign In',
      'Empty Password Field Validation on Sign In',
      'Password Masking Toggle / Obscure Text',
      'Logout Clears JWT Token and Redirects to Sign In',
      'Startup With Valid JWT Verifies Profile and Opens Home',
      'Startup With Expired JWT Clears Token and Opens Sign In',
      'Startup With Missing Token Redirects to Sign In',
    ],
    preconditions: 'App installed on Android; backend reachable at configured API URL.',
    stepsTemplate: (s) => `1. Launch DrugSense AI. 2. Navigate to Sign In. 3. Execute: ${s}.`,
    dataProvider: (i) =>
      i % 2 === 0
        ? `email=${testData.validUser.email}`
        : `email=${testData.invalidCredentials[0].email}`,
    expectedTemplate: (s) => `${s} behaves according to JWT authentication policy.`,
  },
  {
    module: 'Authorization',
    prefix: 'TC_AUTHZ',
    count: 30,
    priority: 'P0',
    scenarios: [
      'Unauthenticated User Redirected from Home Route',
      'Unauthenticated User Blocked from AI Chatbot',
      'Unauthenticated User Blocked from Medicine History',
      'Standard User Blocked from Admin Dashboard (403)',
      'Standard User Cannot View Other User Chat Records',
      'Standard User Cannot Delete Other User Medicine Record',
    ],
    preconditions: 'Role-based access control enabled on Express API and Flutter AuthGuard.',
    stepsTemplate: (s) => `1. Set auth state. 2. Attempt protected action: ${s}. 3. Observe response.`,
    dataProvider: (i) => `role=${i % 3 === 0 ? 'anonymous' : 'user'}`,
    expectedTemplate: (s) => `${s} enforces strict user/admin boundary.`,
  },
  {
    module: 'Registration',
    prefix: 'TC_REG',
    count: 20,
    priority: 'P0',
    scenarios: [
      'Valid New Researcher Registration Redirects to Sign In',
      'Duplicate Email Registration Returns Conflict Error',
      'Registration Forces role=user Regardless of Payload',
      'Short Password (<6 chars) Rejected',
      'Sign Up Link on Sign In Navigates to Create Account',
    ],
    preconditions: 'User is on Sign In screen and taps Sign Up.',
    stepsTemplate: (s) => `1. Open Sign Up. 2. Fill registration form for: ${s}. 3. Tap CREATE ACCOUNT.`,
    dataProvider: (i) => `email=reg_case_${i}@drugsense.ai`,
    expectedTemplate: (s) => `${s} completes cleanly without auto-escalating role.`,
  },
  {
    module: 'Profile Management',
    prefix: 'TC_PROFILE',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Settings Displays Authenticated User Name and Email',
      'Refresh Profile Fetches Latest /api/auth/profile Data',
      'Profile Never Exposes password_hash or JWT Secret',
      'Profile Syncs Across Login Sessions',
    ],
    preconditions: 'User signed in with valid JWT.',
    stepsTemplate: (s) => `1. Open Settings tab. 2. Verify profile card for: ${s}.`,
    dataProvider: () => `user=${testData.validUser.email}`,
    expectedTemplate: (s) => `${s} displays accurate SQLite user profile.`,
  },
  {
    module: 'Navigation',
    prefix: 'TC_NAV',
    count: 30,
    priority: 'P1',
    scenarios: [
      'Bottom Bar Switches Between Dashboard, History, Catalog, Settings',
      'Central FAB Opens Drug Input Screen',
      'AppBar Copilot Icon Opens AI Chatbot Screen',
      'Back Button Returns Safely Without Crashing',
      'Single Docking Card Navigates to Drug Input',
      'Batch Screening Card Navigates to Dataset Upload',
    ],
    preconditions: 'Authenticated user on Home Dashboard.',
    stepsTemplate: (s) => `1. From Dashboard execute navigation step: ${s}.`,
    dataProvider: (i) => `tabIndex=${i % 4}`,
    expectedTemplate: (s) => `${s} navigates smoothly with preserved state.`,
  },
  {
    module: 'Dashboard',
    prefix: 'TC_DASH',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Dashboard Displays Welcome Greeting with User Name',
      'Total Runs Stat Card Updates After Simulation',
      'Active Binds & Avg Confidence Cards Render Accurately',
      'SQLite Sync Status Indicator Visible',
    ],
    preconditions: 'Authenticated user on Home Dashboard.',
    stepsTemplate: (s) => `1. Inspect Dashboard Home tab for: ${s}.`,
    dataProvider: () => 'status=SQLite Sync',
    expectedTemplate: (s) => `${s} renders accurate real-time metrics.`,
  },
  {
    module: 'Forms',
    prefix: 'TC_FORM',
    count: 40,
    priority: 'P1',
    scenarios: [
      'Drug Input Form Preloaded Compound Selection',
      'Custom Drug SMILES Form Submission',
      'Custom Protein FASTA Sequence Form Submission',
      'Model Selection Hyperparameters Sliders (Epochs, Batch Size, LR)',
      'Backend URL Configuration Form in Settings',
      'Chatbot AI API Settings Modal Form',
    ],
    preconditions: 'Authenticated user on target form screen.',
    stepsTemplate: (s) => `1. Open form. 2. Populate inputs for: ${s}. 3. Submit.`,
    dataProvider: (i) => `smiles=${testData.compounds[i % testData.compounds.length].smiles}`,
    expectedTemplate: (s) => `${s} validates and submits form values cleanly.`,
  },
  {
    module: 'CRUD Operations',
    prefix: 'TC_CRUD',
    count: 40,
    priority: 'P0',
    scenarios: [
      'Create and Persist AI Chat Question/Answer in SQLite',
      'Read Saved Chat History on Chatbot Reopen',
      'Delete Own Chat Record via Saved History Modal',
      'Create Medicine Search Record from Catalog Tap',
      'Read Medicine History List in History Tab',
      'Delete Own Medicine History Record',
      'Save Prediction Simulation Locally and Delete Log',
    ],
    preconditions: 'Authenticated user connected to shared SQLite backend.',
    stepsTemplate: (s) => `1. Perform CRUD action: ${s}. 2. Verify persistence in UI & API.`,
    dataProvider: (i) => `compound=${testData.compounds[i % testData.compounds.length].name}`,
    expectedTemplate: (s) => `${s} persists and updates SQLite accurately.`,
  },
  {
    module: 'Search',
    prefix: 'TC_SEARCH',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Search Compound Catalog by Drug Name (Aspirin)',
      'Search Compound Catalog by Chemical Formula (C9H8O4)',
      'Search Compound Catalog by SMILES Substring',
      'Search NCBI Target Proteins in Drug Input Dialog',
      'Search Simulation and Medicine History',
    ],
    preconditions: 'Authenticated user on Catalog or History screen.',
    stepsTemplate: (s) => `1. Enter search query for: ${s}. 2. Verify filtered results.`,
    dataProvider: (i) => `query=${testData.compounds[i % testData.compounds.length].name}`,
    expectedTemplate: (s) => `${s} returns accurate matching records.`,
  },
  {
    module: 'Filters',
    prefix: 'TC_FILTER',
    count: 20,
    priority: 'P2',
    scenarios: [
      'Filter Simulations by Active Binds Status',
      'Filter Simulations by Inactive Status',
      'Filter Simulations by DeepDTI Model',
      'Filter Simulations by GraphDTA Model',
      'Clear Search Filter Restores Full List',
    ],
    preconditions: 'Authenticated user with saved simulations on History screen.',
    stepsTemplate: (s) => `1. Open History. 2. Apply filter chip: ${s}.`,
    dataProvider: (i) => `filter=${i % 2 === 0 ? 'Active Binds' : 'DeepDTI'}`,
    expectedTemplate: (s) => `${s} updates displayed list accurately.`,
  },
  {
    module: 'Input Validation',
    prefix: 'TC_VAL',
    count: 40,
    priority: 'P0',
    scenarios: [
      'Reject Invalid SMILES Containing Whitespace',
      'Reject Empty SMILES String',
      'Reject Invalid FASTA Amino Acid Characters',
      'Reject Malformed Email on Login/Registration',
      'Reject Oversized Chat Question Payload',
      'Reject Non-Numeric Record ID on Delete',
    ],
    preconditions: 'User on input screen or invoking API validation.',
    stepsTemplate: (s) => `1. Enter boundary/invalid input for: ${s}. 2. Attempt submit.`,
    dataProvider: (i) => `inputIndex=${i}`,
    expectedTemplate: (s) => `${s} blocks invalid input with clear error message.`,
  },
  {
    module: 'Error Handling',
    prefix: 'TC_ERR',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Backend Unreachable Shows Friendly Connection Error',
      'NCBI Search Failure Shows Retryable SnackBar',
      'Empty Catalog Search Shows No Matches Found State',
      'Corrupt/Invalid Endpoint URL Handled Gracefully',
    ],
    preconditions: 'App running on Android.',
    stepsTemplate: (s) => `1. Trigger error scenario: ${s}. 2. Observe UI recovery.`,
    dataProvider: () => 'timeout=12s',
    expectedTemplate: (s) => `${s} avoids crashes and shows user-friendly message.`,
  },
  {
    module: 'Session Management',
    prefix: 'TC_SESS',
    count: 20,
    priority: 'P0',
    scenarios: [
      'JWT Persisted Across App Restart When Valid',
      'Logout Clears JWT and Local Sync Providers',
      'Re-login as Different User Isolates Previous User History',
      'Invalidated Token Forces Sign In Redirect',
    ],
    preconditions: 'App installed with SharedPreferences storage.',
    stepsTemplate: (s) => `1. Execute session lifecycle step: ${s}.`,
    dataProvider: (i) => `sessionCycle=${i + 1}`,
    expectedTemplate: (s) => `${s} maintains strict session isolation.`,
  },
  {
    module: 'Notifications',
    prefix: 'TC_NOTIF',
    count: 20,
    priority: 'P2',
    scenarios: [
      'SnackBar Shown on Successful Registration',
      'SnackBar Shown on Saving Medicine to History',
      'SnackBar Shown on Configuration Saved',
      'SnackBar Shown on Authentication Failure',
    ],
    preconditions: 'User triggers action producing feedback banner.',
    stepsTemplate: (s) => `1. Trigger event: ${s}. 2. Verify SnackBar notification.`,
    dataProvider: () => 'duration=2s',
    expectedTemplate: (s) => `${s} displays readable notification feedback.`,
  },
  {
    module: 'File Upload',
    prefix: 'TC_FILE',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Open Batch Screening Dataset Upload Screen',
      'Validate CSV File Selection Flow',
      'Validate SDF File Selection Flow',
      'Export Simulation Result as PDF Report',
    ],
    preconditions: 'Authenticated user on Dashboard or Results screen.',
    stepsTemplate: (s) => `1. Navigate to upload/export flow: ${s}.`,
    dataProvider: (i) => `format=${i % 2 === 0 ? 'CSV' : 'PDF'}`,
    expectedTemplate: (s) => `${s} handles file input/output without crashes.`,
  },
  {
    module: 'Offline Handling',
    prefix: 'TC_OFFLINE',
    count: 10,
    priority: 'P1',
    scenarios: [
      'Test Backend Connection Reports Offline Error Cleanly',
      'Local Biophysical Simulator Works Without External DTI Server',
      'AI Copilot Simulation Mode Explains Bioinformatics Concepts Offline',
    ],
    preconditions: 'Device network or backend server temporarily unavailable.',
    stepsTemplate: (s) => `1. Disable backend reachability. 2. Verify: ${s}.`,
    dataProvider: () => 'network=offline',
    expectedTemplate: (s) => `${s} degrades gracefully without unhandled exceptions.`,
  },
  {
    module: 'Accessibility',
    prefix: 'TC_A11Y',
    count: 20,
    priority: 'P2',
    scenarios: [
      'All IconButtons Have Meaningful Tooltips / Semantics Labels',
      'Form Fields Expose Accessible Labels for Screen Readers',
      'High Contrast Text Ratios on Mint Light Theme Cards',
      'Touch Targets Meet Minimum 48dp Size',
    ],
    preconditions: 'TalkBack / Android Accessibility node tree enabled.',
    stepsTemplate: (s) => `1. Inspect accessibility node tree for: ${s}.`,
    dataProvider: () => 'minTouchTarget=48dp',
    expectedTemplate: (s) => `${s} meets Android accessibility guidelines.`,
  },
  {
    module: 'Responsive UI',
    prefix: 'TC_UI',
    count: 10,
    priority: 'P2',
    scenarios: [
      'Login Form Adapts to Small Phone Screen Without Overflow',
      'Dashboard Cards Scroll Cleanly in Portrait and Landscape',
      'Chatbot Input Bar Adjusts Above Soft Keyboard',
    ],
    preconditions: 'Device rotated or tested across phone/tablet viewports.',
    stepsTemplate: (s) => `1. Resize/rotate viewport. 2. Verify: ${s}.`,
    dataProvider: (i) => `orientation=${i % 2 === 0 ? 'portrait' : 'landscape'}`,
    expectedTemplate: (s) => `${s} renders with zero RenderFlex overflow errors.`,
  },
  {
    module: 'Performance Smoke Tests',
    prefix: 'TC_PERF',
    count: 20,
    priority: 'P1',
    scenarios: [
      'Cold Startup to Sign In Completes Under 3 Seconds',
      'Login API Response Completes Under 500ms',
      'Catalog Tab Rendering Smooth Under Scroll',
      'Chatbot Response and SQLite Save Under 1 Second',
    ],
    preconditions: 'Release or debug APK on Android Emulator with backend running.',
    stepsTemplate: (s) => `1. Measure execution time for: ${s}.`,
    dataProvider: () => 'slaMs=3000',
    expectedTemplate: (s) => `${s} meets response time SLA.`,
  },
  {
    module: 'Regression Suite',
    prefix: 'TC_REGN',
    count: 50,
    priority: 'P0',
    scenarios: [
      'End-to-End Register -> Login -> Predict -> Save -> Logout Journey',
      'End-to-End Chatbot Query -> SQLite Persistence -> Delete Journey',
      'End-to-End Catalog Search -> Medicine History -> Delete Journey',
      'End-to-End Settings Backend URL Health Check Journey',
      'End-to-End Molecular 3D/Interaction Viewer Navigation Journey',
    ],
    preconditions: 'Clean test user session and running backend.',
    stepsTemplate: (s) => `1. Execute full regression journey: ${s}.`,
    dataProvider: (i) => `suiteRun=${i + 1}`,
    expectedTemplate: (s) => `${s} passes without regressions.`,
  },
];

export function generateTestCaseCatalog(): AppiumTestCase[] {
  const cases: AppiumTestCase[] = [];

  for (const spec of MODULE_SPECS) {
    for (let i = 1; i <= spec.count; i += 1) {
      const scenario = spec.scenarios[(i - 1) % spec.scenarios.length];
      const padded = String(i).padStart(3, '0');
      cases.push({
        id: `${spec.prefix}_${padded}`,
        module: spec.module,
        prefix: spec.prefix,
        name: `${scenario} (#${i})`,
        priority: spec.priority,
        preconditions: spec.preconditions,
        steps: spec.stepsTemplate(scenario),
        testData: spec.dataProvider(i),
        expectedResult: spec.expectedTemplate(scenario),
        actualResult: 'Not executed yet (requires Android Emulator + Appium Server)',
        status: 'NOT_EXECUTED',
        passFail: 'PENDING',
        executionTimeMs: 0,
      });
    }
  }

  return cases;
}
