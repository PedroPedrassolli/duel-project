import { test } from "node:test";
import assert from "node:assert/strict";
import { pileKey, pileNotes } from "./pileNotes.ts";

const move = (code: number, location: number, reason: number, controller = 0) => ({
  id: code,
  type: "move",
  code,
  reason,
  from: { controller, location: 4, sequence: 0 },
  to: { controller, location, sequence: 0 },
});

test("cada carta do cemitério e das banidas diz como e em que turno foi parar ali", () => {
  const events = [
    { id: 1, type: "turn", team: 0 },
    move(10, 0x10, 0x1 | 0x20),
    move(11, 0x10, 0x2),
    { id: 2, type: "turn", team: 1 },
    move(12, 0x10, 0x4000, 1),
    move(13, 0x20, 0),
    move(14, 0x10, 0x1),
    move(15, 0x10, 0),
  ];
  const notes = pileNotes(events, 5);
  assert.equal(notes.get(pileKey(0, 0x10, 10)), "destruída em batalha no turno 4");
  assert.equal(notes.get(pileKey(0, 0x10, 11)), "oferecida como Tributo no turno 4");
  assert.equal(notes.get(pileKey(1, 0x10, 12)), "descartada no turno 5");
  assert.equal(notes.get(pileKey(0, 0x20, 13)), "banida no turno 5");
  assert.equal(notes.get(pileKey(0, 0x10, 14)), "destruída por efeito no turno 5");
  assert.equal(notes.get(pileKey(0, 0x10, 15)), "mandada ao cemitério no turno 5");
});

test("cartas sem nome e idas para a mão ou o deck não viram nota", () => {
  const hidden = { ...move(0, 0x20, 0) };
  const toHand = { ...move(16, 0x02, 0) };
  const unknown = { ...move(17, 0x10, 0), code: undefined };
  const summon = { ...move(18, 0x10, 0), type: "summon" };
  assert.equal(pileNotes([hidden, toHand, unknown, summon], 3).size, 0);
});
