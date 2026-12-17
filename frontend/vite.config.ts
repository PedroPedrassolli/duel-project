import { readFileSync } from "node:fs";
import { defineConfig } from "vite";
import babel from "@rolldown/plugin-babel";
import react, { reactCompilerPreset } from "@vitejs/plugin-react";

const pageHeaders = JSON.parse(
  readFileSync(new URL("./cabecalhos.json", import.meta.url), "utf8"),
) as Record<string, string>;

export default defineConfig({
  plugins: [react(), babel({ presets: [reactCompilerPreset({ panicThreshold: "all_errors" })] })],
  define: {
    "import.meta.env.VITE_APP_VERSION": JSON.stringify(
      process.env.GIT_COMMIT_SHA?.slice(0, 7) ?? "local",
    ),
  },
  build: {
    assetsInlineLimit: (file) => (file.endsWith(".woff2") ? false : undefined),
    rolldownOptions: { checks: { bundlerTimings: false } },
  },
  preview: { headers: pageHeaders },
  server: {
    proxy: {
      "/api": "http://localhost:3000",
      "/up": "http://localhost:3000",
    },
  },
});
