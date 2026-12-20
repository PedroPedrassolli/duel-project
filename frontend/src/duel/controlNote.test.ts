import { test } from "node:test";
import assert from "node:assert/strict";
import { controlLabel, controlWhen } from "./controlNote.ts";

const cards = new Map([
  [45986603, { id: 1, code: 45986603, name: "Snatch Steal", name_pt: "Roubo Rápido" }],
]);
const names = { cards, language: "pt" as const };

test("o aviso diz quando a carta tomada volta para o dono", () => {
  assert.equal(
    controlLabel({ source: 4031928, until: "end_phase" }, "Syrus", names),
    "volta para Syrus na Fase Final",
  );
  assert.equal(controlWhen({ source: 11508758, until: "battle_end" }, names), "no fim da Batalha");
  assert.equal(
    controlWhen({ source: 7914843, until: "next_end_phase" }, names),
    "na próxima Fase Final",
  );
  assert.equal(
    controlWhen({ source: 45986603, until: "while_source" }, names),
    "quando Roubo Rápido sair do campo",
  );
  assert.equal(
    controlWhen({ source: 99, until: "while_source" }, names),
    "quando Carta 99 sair do campo",
  );
});
