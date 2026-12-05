import { defineConfig, devices } from '@playwright/test';

// Set E2E_BASE_URL to test a running container (self-signed TLS) instead of the dev server.
const externalBaseURL = process.env.E2E_BASE_URL;

export default defineConfig({
  testDir: './src/tests/e2e',
  fullyParallel: true,
  webServer: externalBaseURL ? undefined : {
    command: 'npm run dev -- --host 127.0.0.1',
    url: 'http://127.0.0.1:5173',
    reuseExistingServer: !process.env.CI
  },
  use: {
    baseURL: externalBaseURL ?? 'http://127.0.0.1:5173',
    ignoreHTTPSErrors: Boolean(externalBaseURL),
    trace: 'on-first-retry'
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] }
    }
  ]
});

