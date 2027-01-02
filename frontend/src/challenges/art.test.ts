import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { hasArt, missionArt } from "./art.ts";

const NEW_IMAGES = 1_000_000_000;

function seedValues(file: string, field: RegExp) {
  const text = readFileSync(new URL(`../../../backend/db/seeds/${file}`, import.meta.url), "utf8");
  return [...text.matchAll(field)].map((match) => match[1] ?? "");
}

const seedIds = (file: string) => seedValues(file, /^- id: (\w+)/gm);
const ids = [...seedIds("missoes.yml"), ...seedIds("missoes_diarias.yml")];

test("toda missão do servidor, de hoje ou não, tem a arte de uma carta", () => {
  assert.ok(ids.length >= 18);
  assert.deepEqual(
    ids.filter((id) => !hasArt(id)),
    [],
  );
});

test("arte de carta do VRAINS vem do primeiro site de imagens, que é onde ela está", () => {
  const vrains = new Set(seedValues("jogo/vrains.yml", /^ +passcode: (\d+)/gm).map(Number));
  assert.ok(vrains.size > 2000);
  assert.deepEqual(
    ids.filter((id) => vrains.has(missionArt(id) - NEW_IMAGES)),
    [],
  );
});

test("missão que a tela ainda não conhece usa a arte padrão", () => {
  assert.equal(missionArt("vencer_1"), 35809262);
  assert.equal(missionArt("missao_nova"), 57116033);
});
