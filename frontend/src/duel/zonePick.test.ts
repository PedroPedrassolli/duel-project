import { test } from "node:test";
import assert from "node:assert/strict";
import { suggestedZone, zonePick } from "./zonePick.ts";
import { freeZones } from "./announce.ts";

const ALL_TAKEN = 0xffffffff;
const free = (...bits: number[]) => bits.reduce((flag, bit) => flag & ~(1 << bit), ALL_TAKEN);

test("a zona sugerida é a sua livre mais perto do meio", () => {
  const prompt = { type: "select_place", player: 0, count: 1, flag: free(0, 1, 4) };
  assert.deepEqual(suggestedZone(prompt, freeZones(prompt)), {
    player: 0,
    location: 4,
    sequence: 1,
    label: "Sua zona de monstro, 2ª da esquerda",
  });
});

test("com o meio livre, o meio é a sugerida", () => {
  const prompt = { type: "select_place", player: 1, count: 1, flag: free(0, 2, 4) };
  assert.equal(suggestedZone(prompt, freeZones(prompt))?.sequence, 2);
});

test("escolher zona do oponente para travar não tem sugerida", () => {
  const prompt = { type: "select_disfield", player: 0, count: 1, flag: free(16 + 1, 16 + 3) };
  const pick = zonePick(prompt);
  assert.equal(pick?.suggested, undefined);
  assert.deepEqual([...(pick?.free.keys() ?? [])], ["1-4-1", "1-4-3"]);
});

test("as zonas do campo usam o mesmo lugar da mesa: jogador, local e posição", () => {
  const prompt = { type: "select_place", player: 0, count: 1, flag: free(8 + 2, 8 + 5) };
  const pick = zonePick(prompt);
  assert.deepEqual([...(pick?.free.keys() ?? [])], ["0-8-2", "0-8-5"]);
  assert.equal(pick?.suggested, "0-8-2");
});

test("só vale para escolher uma zona; duas ou mais continuam na lista", () => {
  assert.equal(
    zonePick({ type: "select_place", player: 0, count: 2, flag: free(0, 1) }),
    undefined,
  );
  assert.equal(zonePick({ type: "select_card", player: 0, count: 1 }), undefined);
  assert.equal(zonePick(undefined), undefined);
});

test("a zona que o servidor sugere vence o meio, seja de monstro, extra ou de magia", () => {
  const prompt = { type: "select_place", player: 1, count: 1, flag: free(2, 4, 5, 8 + 2, 8 + 4) };
  assert.equal(zonePick(prompt)?.suggested, "1-4-2");
  assert.equal(zonePick({ ...prompt, suggested: [1, 4, 5] })?.suggested, "1-4-5");
  assert.equal(zonePick({ ...prompt, suggested: [1, 8, 4] })?.suggested, "1-8-4");
});

test("sugestão que não está livre volta para o meio", () => {
  const prompt = { type: "select_place", player: 0, count: 1, flag: free(1, 4) };
  assert.equal(zonePick({ ...prompt, suggested: [0, 4, 2] })?.suggested, "0-4-1");
});
