import { test } from "node:test";
import assert from "node:assert/strict";
import type { EraId } from "../eras/eras.ts";
import type { DeckSummary } from "./api.ts";
import { chooseDeck, deckArt, decksByEra, suggestedDeck } from "./deckChoice.ts";

const deck = (id: number, era?: EraId, more: Partial<DeckSummary> = {}): DeckSummary => ({
  id,
  name: `Deck ${id}`,
  updated_at: "2026-12-23T12:00:00Z",
  counts: { main: 40, extra: 0 },
  era,
  ...more,
});
const DECKS = [deck(1, "gx"), deck(2, "arcv"), deck(3, "gx"), deck(4)];
const ids = (decks: DeckSummary[]) => decks.map((each) => each.id);

test("o seletor abre na época do deck guardado, com ele marcado", () => {
  const choice = chooseDeck(DECKS, "3");
  assert.equal(choice.era, "gx");
  assert.deepEqual(ids(choice.listed), [1, 3]);
  assert.equal(choice.deck?.id, 3);
  assert.equal(chooseDeck(DECKS, "2").era, "arcv");
  assert.equal(chooseDeck(DECKS, "apagado").deck?.id, 1);
});

test("trocar de época marca o primeiro deck dela, e a época vazia não marca nenhum", () => {
  assert.equal(chooseDeck(DECKS, "3", "arcv").deck?.id, 2);
  assert.equal(chooseDeck(DECKS, "3", "gx").deck?.id, 3);
  assert.deepEqual(chooseDeck(DECKS, "3", "zexal"), { era: "zexal", listed: [], deck: undefined });
});

test("sem deck guardado, o seletor abre num deck que pode duelar, e não no que ainda está vazio", () => {
  const empty = (id: number) => deck(id, "gx", { counts: { main: 0, extra: 0 } });
  const decks = [empty(1), deck(2, "dm"), empty(3), deck(4, "gx")];
  assert.equal(chooseDeck(decks, "").deck?.id, 2);
  assert.equal(chooseDeck(decks, "", "gx").deck?.id, 4);
  assert.equal(chooseDeck([empty(1), empty(3)], "").deck?.id, 1);
});

test("o deck ainda sem cartas fica com os da primeira época, e sem nenhum deck nada fica marcado", () => {
  const choice = chooseDeck([deck(1), deck(2)], "2");
  assert.equal(choice.era, "dm");
  assert.equal(choice.deck?.id, 2);
  assert.equal(chooseDeck([], "").deck, undefined);
});

test("as abas contam os decks de cada época, e o deck ainda sem cartas conta na primeira", () => {
  assert.deepEqual(decksByEra(DECKS), {
    dm: "1 deck",
    gx: "2 decks",
    "5ds": "0 decks",
    zexal: "0 decks",
    arcv: "1 deck",
    vrains: "0 decks",
  });
});

test("a sala sugere o último deck usado que vale nela", () => {
  const used = (id: number, era: EraId, day: number, main = 40) =>
    deck(id, era, { last_used_at: `2026-12-${day}T12:00:00Z`, counts: { main, extra: 0 } });
  const decks = [deck(1, "gx"), used(2, "gx", 20), used(3, "arcv", 22), used(4, "gx", 23, 12)];
  assert.equal(suggestedDeck(decks, null)?.id, 3);
  assert.equal(suggestedDeck(decks, "5ds")?.id, 2);
  assert.equal(suggestedDeck([deck(1, "arcv"), deck(5, "gx")], "gx")?.id, 5);
  assert.equal(suggestedDeck([deck(1, "arcv")], "gx")?.id, 1);
  assert.equal(suggestedDeck([], null), undefined);
});

test("a arte do seletor é a primeira carta da capa do deck", () => {
  assert.deepEqual(deckArt(deck(1, "gx", { cover: [46986414, 1] })), { image: 46986414 });
  assert.equal(deckArt(deck(1)), undefined);
  assert.equal(deckArt(undefined), undefined);
});
