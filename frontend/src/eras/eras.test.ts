import { test } from "node:test";
import assert from "node:assert/strict";
import {
  cardRange,
  deckEra,
  eraBonus,
  eraLimitProblem,
  eraLimitText,
  erasBehind,
  fitsEraLimit,
  fullRows,
  groupByEra,
  ifShown,
  isEra,
  lastEra,
  newestEra,
  shownEras,
  showsVrains,
  type EraId,
} from "./eras.ts";

test("conta quantas épocas o deck está atrás do rival; deck mais novo não perde nada", () => {
  assert.equal(erasBehind("gx", "arcv"), 3);
  assert.equal(erasBehind("zexal", "arcv"), 1);
  assert.equal(erasBehind("arcv", "5ds"), 0);
  assert.equal(erasBehind("dm", "arcv"), 4);
  assert.equal(erasBehind("dm", "gx"), 1);
});

test("cada época atrás soma ao prêmio a parte que o admin escolheu", () => {
  assert.equal(eraBonus(2250, 3, 50), 3375);
  assert.equal(eraBonus(850, 1, 20), 170);
  assert.equal(eraBonus(850, 0, 50), 0);
});

test("o limite de época aceita o deck da época escolhida e os mais velhos; sem limite, todos", () => {
  const decks = ["dm", "gx", "5ds", "zexal", "arcv"] as const;
  const fits = (limit: "dm" | "gx" | "zexal" | null) =>
    decks.map((deck) => fitsEraLimit(deck, limit));
  assert.deepEqual(fits("dm"), [true, false, false, false, false]);
  assert.deepEqual(fits("gx"), [true, true, false, false, false]);
  assert.deepEqual(fits("zexal"), [true, true, true, true, false]);
  assert.deepEqual(fits(null), [true, true, true, true, true]);
});

test("a sala diz o limite, e o deck que passa dele diz por quê", () => {
  assert.equal(eraLimitText("gx"), "Decks só de DM e GX");
  assert.equal(eraLimitText("dm"), "Decks só de DM");
  assert.equal(eraLimitText("5ds"), "Decks até o 5D's");
  assert.equal(eraLimitProblem("gx", "dm"), "Este deck tem carta do GX, e a sala só aceita DM.");
  assert.equal(
    eraLimitProblem("zexal", "5ds"),
    "Este deck tem carta do ZEXAL, e a sala só aceita até o 5D's.",
  );
  assert.equal(
    eraLimitProblem("5ds", "gx"),
    "Este deck tem carta do 5D's, e a sala só aceita DM e GX.",
  );
  assert.equal(eraLimitProblem("5ds", "5ds"), undefined);
  assert.equal(eraLimitProblem("arcv", null), undefined);
});

test("só reconhece as épocas que existem", () => {
  assert.deepEqual(["dm", "vrains", "sevens", null].map(isEra), [true, true, false, false]);
});

const ids = (eras: readonly { id: string }[]) => eras.map(({ id }) => id);
const TODAY: EraId[] = ["dm", "gx", "5ds", "zexal", "arcv"];

test("sem a lista da sessão, ou com a época fechada, valem as cinco de sempre", () => {
  assert.deepEqual(ids(shownEras(undefined)), TODAY);
  assert.deepEqual(ids(shownEras(TODAY)), TODAY);
  assert.equal(showsVrains(shownEras(undefined)), false);
  assert.equal(cardRange(shownEras(undefined)), "do primeiro anime até o Arc-V");
  assert.equal(ifShown("vrains", shownEras(undefined)), "");
  assert.equal(ifShown("dm", shownEras(undefined)), "dm");
});

test("com a época aberta, ela é a última, e a frase das cartas vai até ela", () => {
  const eras = shownEras(["vrains", ...TODAY]);
  assert.deepEqual(ids(eras), [...TODAY, "vrains"]);
  assert.equal(showsVrains(eras), true);
  assert.equal(lastEra(eras).id, "vrains");
  assert.equal(cardRange(eras), "do primeiro anime até o VRAINS");
  assert.equal(ifShown("vrains", eras), "vrains");
});

test("as abas em duas linhas nunca deixam buraco, nem com mais uma época", () => {
  assert.deepEqual(fullRows(5), { columns: 3, first: 2 });
  assert.deepEqual(fullRows(6), { columns: 3, first: 1 });
  assert.deepEqual(fullRows(7), { columns: 4, first: 2 });
  assert.deepEqual(fullRows(8), { columns: 4, first: 1 });
  for (let count = 5; count <= 12; count += 1) {
    const { columns, first } = fullRows(count);
    assert.equal((count - 1 + first) % columns, 0, `${count} abas`);
  }
});

test("o deck ainda sem cartas conta como da primeira época", () => {
  assert.deepEqual([deckEra({ era: "dm" }), deckEra({}), deckEra(undefined)], ["dm", "dm", "dm"]);
  assert.equal(eraLimitProblem(deckEra({}), "dm"), undefined);
});

test("a época mais nova é a da carta mais recente, em qualquer posição da lista", () => {
  const card = (era?: EraId) => ({ id: 1, name: "Carta", era });
  assert.equal(newestEra([card("gx"), card("zexal"), card("dm")]), "zexal");
  assert.equal(newestEra([card("dm"), undefined, card()]), "dm");
  assert.equal(newestEra([]), undefined);
});

test("separa os pacotes por época, na ordem das épocas, só as que têm algum", () => {
  const pack = (id: number, era: EraId) => ({ id, era });
  const names = (items: { id: number; era: EraId }[]) =>
    groupByEra(items).map((group) => [group.name, group.items.map((item) => item.id)]);

  assert.deepEqual(names([pack(1, "arcv"), pack(2, "gx"), pack(3, "arcv"), pack(4, "dm")]), [
    ["DM", [4]],
    ["GX", [2]],
    ["Arc-V", [1, 3]],
  ]);
  assert.deepEqual(names([]), []);
});
