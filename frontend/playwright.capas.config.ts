import { defineConfig } from "@playwright/test";
import base from "./playwright.config.ts";

export default defineConfig({
  ...base,
  testDir: "fotos/capas",
  retries: 1,
  reporter: "list",
  use: {
    ...base.use,
    launchOptions: process.env["NAVEGADOR"]
      ? { executablePath: process.env["NAVEGADOR"], args: ["--no-sandbox"] }
      : {},
  },
});
