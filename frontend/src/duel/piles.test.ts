import { test } from "node:test";
import assert from "node:assert/strict";
import type { View } from "./api.ts";
import { pilesOf, usableIn } from "./piles.ts";

const SIDE = {
  lp: 8000,
  deck: 30,
  extra: 0,
  mzone: [],
  szone: [],
  hand: [],
  grave: [],
  banished: [],
};
const NAMES = ["Jaden", "Syrus"];
const viewOf = (mine: object, theirs: object) =>
  ({
    you: 0,
    turn: 1,
    phase: 1,
    sides: [
      { ...SIDE, team: 0, ...mine },
      { ...SIDE, team: 1, ...theirs },
    ],
  }) as unknown as View;

test("cada pilha diz de quem é, quantas cartas tem e o que escrever quando está vazia", () => {
  const piles = pilesOf(viewOf({ extra: 1, extra_cards: [{ code: 5 }] }, { extra: 3 }), NAMES);
  assert.deepEqual(
    piles.map((pile) => [pile.key, pile.label, pile.title, pile.empty, pile.cards.length]),
    [
      ["0-16", "Cemitério", "Seu cemitério", "Seu cemitério está vazio.", 0],
      ["0-32", "Banidas", "Suas cartas banidas", "Você não tem cartas banidas.", 0],
      ["0-64", "Extra", "Seu Extra", "Seu Extra está vazio.", 1],
      ["1-16", "Cemitério", "Cemitério de Syrus", "O cemitério de Syrus está vazio.", 0],
      ["1-32", "Banidas", "Cartas banidas de Syrus", "Syrus não tem cartas banidas.", 0],
      [
        "1-64",
        "Extra à vista",
        "Extra à vista de Syrus",
        "Syrus não tem carta à vista no Extra.",
        0,
      ],
    ],
  );
});

test("a última carta que entrou vem primeiro, com o lugar que ela tem no duelo", () => {
  const [grave] = pilesOf(viewOf({ grave: [{ code: 1 }, { code: 2 }] }, {}), NAMES);
  assert.deepEqual(grave?.cards, [
    { card: { code: 2 }, place: "0-16-1" },
    { card: { code: 1 }, place: "0-16-0" },
  ]);
});

test("as cartas à vista do Extra do oponente ficam no fim da pilha dele", () => {
  const theirs = { extra: 11, extra_up: [{ code: 7 }, { code: 8 }] };
  const extra = pilesOf(viewOf({}, theirs), NAMES).find((pile) => pile.key === "1-64");
  assert.deepEqual(
    extra?.cards.map((item) => item.place),
    ["1-64-10", "1-64-9"],
  );
});

test("as cartas para usar são as que o servidor mandou naquela pilha, menos as viradas para baixo", () => {
  const grave = [{ code: 1 }, { hidden: true }, { code: 3 }];
  const [pile] = pilesOf(viewOf({ grave }, {}), NAMES);
  assert.ok(pile);
  const usable = usableIn(pile, new Set(["0-16", "0-16-0", "0-16-1", "0-32-2", "1-16-2"]));
  assert.deepEqual(
    usable.map((item) => item.place),
    ["0-16-0"],
  );
  assert.deepEqual(usableIn(pile), []);
});
