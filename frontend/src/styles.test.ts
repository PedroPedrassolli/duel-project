import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

function topSelectors(css: string) {
  const selectors: string[] = [];
  let depth = 0;
  let current = "";
  for (const char of css.replace(/\/\*[\s\S]*?\*\//g, "")) {
    if (char === "{") {
      if (depth === 0) selectors.push(current.trim().replace(/\s+/g, " "));
      depth += 1;
      current = "";
    } else if (char === "}") {
      depth -= 1;
      current = "";
    } else if (depth === 0) {
      current = char === ";" ? "" : current + char;
    }
  }
  return selectors.filter((selector) => !selector.startsWith("@"));
}

const SHEETS = [
  "./styles.css",
  "./duel/duel.css",
  "./decks/decks.css",
  "./decks/deck-fan.css",
  "./characters/starter-deck.css",
  "./shop/shop.css",
  "./shop/packs.css",
  "./collection/collection.css",
  "./account/auth.css",
];

test("as folhas de estilo não repetem o mesmo seletor em duas regras, nem de uma para a outra", () => {
  const selectors = SHEETS.flatMap((sheet) =>
    topSelectors(readFileSync(new URL(sheet, import.meta.url), "utf8")),
  );
  const repeated = selectors.filter((selector, index) => selectors.indexOf(selector) !== index);
  assert.deepEqual(repeated, []);
});

test("a folha da mesa só é importada pelas telas do duelo e do replay", () => {
  const importers = [
    "./duel/DuelPage.tsx",
    "./duel/ReplayPage.tsx",
    "./main.tsx",
    "./App.tsx",
  ].filter((file) =>
    readFileSync(new URL(file, import.meta.url), "utf8").includes('import "./duel.css";'),
  );
  assert.deepEqual(importers, ["./duel/DuelPage.tsx", "./duel/ReplayPage.tsx"]);
});

test("a folha dos decks só é importada pela lista de decks e pelo Deck Edit", () => {
  const importers = [
    "./decks/DecksPage.tsx",
    "./decks/DeckEditPage.tsx",
    "./main.tsx",
    "./App.tsx",
  ].filter((file) =>
    readFileSync(new URL(file, import.meta.url), "utf8").includes('import "./decks.css";'),
  );
  assert.deepEqual(importers, ["./decks/DecksPage.tsx", "./decks/DeckEditPage.tsx"]);
});

test("a folha da loja só é importada pela loja e pelo conversor", () => {
  const importers = [
    "./shop/ShopPage.tsx",
    "./shop/ConverterPage.tsx",
    "./main.tsx",
    "./App.tsx",
  ].filter((file) =>
    readFileSync(new URL(file, import.meta.url), "utf8").includes('import "./shop.css";'),
  );
  assert.deepEqual(importers, ["./shop/ShopPage.tsx", "./shop/ConverterPage.tsx"]);
});

test("a leitura dos seletores ignora comentários, @media e o que vem dentro das regras", () => {
  const css = `/* .a {} */ .a { color: red; .b { color: blue; } } @media (width > 1px) { .a { x: y; } } .c,\n.d { x: y; }`;
  assert.deepEqual(topSelectors(css), [".a", ".c, .d"]);
});

test("a folha de entrar só é importada pelo Entrar e pelo Criar conta", () => {
  const importers = [
    "./account/LogInPage.tsx",
    "./account/SignUpPage.tsx",
    "./main.tsx",
    "./App.tsx",
  ].filter((file) =>
    readFileSync(new URL(file, import.meta.url), "utf8").includes('import "./auth.css";'),
  );
  assert.deepEqual(importers, ["./account/LogInPage.tsx", "./account/SignUpPage.tsx"]);
});
