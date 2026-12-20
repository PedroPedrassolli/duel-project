import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { hasArt, missionArt } from "./art.ts";

function seedIds(file: string) {
  const text = readFileSync(new URL(`../../../backend/db/seeds/${file}`, import.meta.url), "utf8");
  return [...text.matchAll(/^- id: (\w+)/gm)].map((match) => match[1] ?? "");
}

test("toda missão do servidor, de hoje ou não, tem a arte de uma carta", () => {
  const ids = [...seedIds("missoes.yml"), ...seedIds("missoes_diarias.yml")];
  assert.ok(ids.length >= 18);
  assert.deepEqual(
    ids.filter((id) => !hasArt(id)),
    [],
  );
});

test("missão que a tela ainda não conhece usa a arte padrão", () => {
  assert.equal(missionArt("vencer_1"), 35809262);
  assert.equal(missionArt("missao_nova"), 57116033);
});
