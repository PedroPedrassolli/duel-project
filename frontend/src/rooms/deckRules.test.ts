import { test } from "node:test";
import assert from "node:assert/strict";
import type { DeckSummary } from "../decks/api.ts";
import { roomDeckStatus } from "./deckRules.ts";

const DECK: DeckSummary = {
  id: 1,
  name: "Heróis",
  updated_at: "2026-12-23T12:00:00Z",
  counts: { main: 40, extra: 0 },
  valid: false,
  era: "5ds",
};

test("o deck da sala segue a banlist e o limite de época dela", () => {
  const label = (banlist: boolean, max_era: "gx" | "5ds" | null, deck = DECK) =>
    roomDeckStatus(deck, { banlist, max_era }).label;
  assert.equal(label(true, null), "Precisa de ajuste");
  assert.equal(label(false, null), "Válido");
  assert.equal(label(false, "5ds"), "Válido");
  assert.deepEqual(roomDeckStatus(DECK, { banlist: false, max_era: "gx" }), {
    ok: false,
    label: "Passa do limite",
  });
  assert.equal(label(false, null, { ...DECK, counts: { main: 12, extra: 0 } }), "Faltam 28 cartas");
});
