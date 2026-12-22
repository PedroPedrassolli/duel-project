import { test } from "node:test";
import assert from "node:assert/strict";
import { tokenName } from "./tokenName.ts";

test("na carta, que já diz Ficha, o nome vai sem repetir a palavra", () => {
  const names = ["Ficha de Ovelha", "Ficha do Juízo", "Ficha Sincron", "Dragão Lendário Critias"];
  assert.deepEqual(names.map(tokenName), ["Ovelha", "Juízo", "Sincron", "Dragão Lendário Critias"]);
  assert.equal(tokenName("Sheep Token"), "Sheep Token");
});
