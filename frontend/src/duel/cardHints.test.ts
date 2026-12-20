import { test } from "node:test";
import assert from "node:assert/strict";
import { cardHintLabel, cardHintValue } from "./cardHints.ts";

const cards = new Map([
  [43711255, { id: 1, code: 43711255, name: "Prohibition", name_pt: "Proibição" }],
]);
const names = { cards, language: "pt" as const };

test("o selo da carta mostra só o valor; o rótulo diz o que ele é", () => {
  const cases = [
    [{ kind: "number", value: 3000 }, "3000", "Valor declarado: 3000"],
    [{ kind: "turn", value: 2 }, "Turno 2", "Contagem de turnos: 2"],
    [{ kind: "turn", value: 1, limit: 3 }, "1 de 3", "Contagem de turnos: 1 de 3, faltam 2 turnos"],
    [{ kind: "turn", value: 0, limit: 3 }, "0 de 3", "Contagem de turnos: 0 de 3, faltam 3 turnos"],
    [{ kind: "turn", value: 1, limit: 2 }, "1 de 2", "Contagem de turnos: 1 de 2, falta 1 turno"],
    [{ kind: "card", value: 43711255 }, "Proibição", "Carta declarada: Proibição"],
    [{ kind: "card", value: 99 }, "Carta 99", "Carta declarada: Carta 99"],
    [{ kind: "race", value: 0x2000 }, "Dragão", "Tipo declarado: Dragão"],
    [{ kind: "attribute", value: 0x20 }, "TREVAS", "Atributo declarado: TREVAS"],
    [{ kind: "coin", value: 62 }, "Cara", "Resultado da moeda: Cara"],
    [{ kind: "coin", value: 63 }, "Coroa", "Resultado da moeda: Coroa"],
  ] as const;
  for (const [hint, value, label] of cases) {
    assert.equal(cardHintValue(hint, names), value);
    assert.equal(cardHintLabel(hint, names), label);
  }
  assert.equal(
    cardHintLabel({ kind: "number", value: 3000 }, names, "Muro da Luz Reveladora"),
    "Valor declarado em Muro da Luz Reveladora: 3000",
  );
});
