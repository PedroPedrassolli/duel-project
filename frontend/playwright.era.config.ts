import base from "./playwright.full.config.ts";
import { defineConfig } from "@playwright/test";
const local = process.env["CHROMIUM"];
export default defineConfig({
  ...base,
  testDir: "fotos/era",
  workers: 4,
  fullyParallel: true,
  reporter: "list",
  outputDir: "/tmp/pw/era",
  use: {
    ...base.use,
    bypassCSP: true,
    actionTimeout: 8_000,
    ...(local ? { baseURL: "http://localhost:4173", launchOptions: { executablePath: local, args: ["--no-sandbox", "--host-resolver-rules=MAP *.pages.dev ~NOTFOUND"] } } : {}),
  },
  ...(local ? { webServer: undefined } : {}),
});
