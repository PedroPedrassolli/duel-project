import { test } from "node:test";
import assert from "node:assert/strict";
import { brandName } from "./brand.ts";
import { pageTitle } from "./pageTitle.ts";

test("o título da aba traz a página antes do nome do site", () => {
  assert.equal(pageTitle("GX Project", "Coleção"), "Coleção · GX Project");
});

test("sem página, fica só o nome do site", () => {
  assert.equal(pageTitle("GX Project"), "GX Project");
  assert.equal(pageTitle("GX Project", ""), "GX Project");
});

test("o nome novo só aparece com as novas eras abertas", () => {
  assert.equal(brandName(false), "GX Project");
  assert.equal(brandName(true), "Duel Project");
});
