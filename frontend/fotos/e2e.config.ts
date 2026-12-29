import { defineConfig, devices } from "@playwright/test";

const local = process.env.LOCAL === "1";
export default defineConfig({
  testDir: "../e2e",
  outputDir: "/tmp/fotos-resultados",
  fullyParallel: true,
  workers: 4,
  reporter: "line",
  timeout: 60_000,
  use: {
    baseURL: "http://localhost:4173",
    locale: "pt-BR",
    ...(local && {
      launchOptions: { executablePath: "/tmp/chromium", args: ["--no-sandbox"] },
    }),
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
  webServer: {
    command: `${local ? "npx vite build" : "npm run build"} && npm run preview -- --port 4173 --strictPort`,
    url: "http://localhost:4173",
    cwd: "..",
    reuseExistingServer: true,
  },
});
