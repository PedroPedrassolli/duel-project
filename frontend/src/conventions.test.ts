import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { test } from "node:test";

const files = readdirSync(new URL(".", import.meta.url), { recursive: true, encoding: "utf8" })
  .filter((file) => /\.tsx?$/.test(file) && !file.endsWith(".test.ts"))
  .map((file) => ({
    file,
    text: readFileSync(new URL(file, import.meta.url), "utf8"),
  }));

const components = (text: string) => text.match(/^export (function|const) [A-Z][a-z]\w*/gm) ?? [];

test("cada arquivo exporta no máximo um componente", () => {
  const crowded = files
    .filter(({ file, text }) => file.endsWith(".tsx") && components(text).length > 1)
    .map(({ file }) => file);
  assert.deepEqual(crowded, []);
});

test("hook que não desenha fica num arquivo .ts", () => {
  const hooks = files
    .filter(
      ({ file, text }) => file.endsWith(".tsx") && /^export (function|const) use[A-Z]/m.test(text),
    )
    .map(({ file }) => file);
  assert.deepEqual(hooks, []);
});

test("as chamadas à API ficam no api.ts de cada área", () => {
  const outside = files
    .filter(({ file, text }) => !/(^|\/)api\.ts$/.test(file) && /\brequest\s*[<(]/.test(text))
    .map(({ file }) => file);
  assert.deepEqual(outside, []);
});

test("botão que espera um pedido usa o BusyButton, que trava e mostra o giro", () => {
  const waiting =
    /<button\b(?:(?!<\/?button\b)[\s\S])*?\bdisabled=\{[^}]*\b(isPending|isFetchingNextPage)\b/;
  const raw = files
    .filter(({ file, text }) => file.endsWith(".tsx") && waiting.test(text))
    .map(({ file }) => file);
  assert.deepEqual(raw, []);
});
