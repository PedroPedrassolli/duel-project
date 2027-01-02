import assert from "node:assert/strict";
import { test } from "node:test";
import type { CardDetail } from "./api.ts";
import { tableRules } from "./tableRule.ts";

const rules = (more: Partial<CardDetail>) =>
  tableRules({ id: 1, name: "Carta", ...more }).join(" ");

test("todo Link diz que não vai para a defesa", () => {
  assert.match(rules({ link: 2 }), /^Monstro Link não tem DEF/);
});

test("carta que cita a zona adicional diz que ela só existe em duelo com Link", () => {
  const text = "If all monsters in the Extra Monster Zones are Link Monsters";
  assert.match(rules({ text }), /só existe em duelo com Link/);
  assert.equal(tableRules({ id: 1, name: "Carta", link: 1, text }).length, 2);
});

test("a Hypnagogia diz que só um Campo fica na mesa", () => {
  const text = "place 1 in your Field Zone and the other in your opponent's Field Zone, face-up.";
  assert.match(rules({ text }), /só um Campo/);
});

test("carta comum e carta sem texto não ganham aviso", () => {
  assert.equal(rules({ text: "Draw 2 cards." }), "");
  assert.equal(rules({}), "");
});
