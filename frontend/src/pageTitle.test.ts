import { test } from "node:test";
import assert from "node:assert/strict";
import { pageTitle } from "./pageTitle.ts";

test("o título da aba traz a página antes do nome do site", () => {
  assert.equal(pageTitle("Duel Project", "Coleção"), "Coleção · Duel Project");
});

test("sem página, fica só o nome do site", () => {
  assert.equal(pageTitle("Duel Project"), "Duel Project");
  assert.equal(pageTitle("Duel Project", ""), "Duel Project");
});
