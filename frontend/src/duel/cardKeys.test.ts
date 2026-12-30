import { test } from "node:test";
import assert from "node:assert/strict";
import { cardKeys } from "./cardKeys.ts";

test("a carta que fica na mão mantém a chave, e só a que chegou ganha uma nova", () => {
  const before = cardKeys([{ code: 10 }, { code: 20 }, { code: 10 }]);
  const after = cardKeys([{ code: 10 }, { code: 10 }, { code: 30 }]);
  assert.deepEqual(before, ["10-1", "20-1", "10-2"]);
  assert.deepEqual(after, ["10-1", "10-2", "30-1"]);
  assert.deepEqual(
    after.filter((key) => !before.includes(key)),
    ["30-1"],
  );
});

test("a mão escondida do outro lado tem uma chave por carta", () => {
  assert.deepEqual(cardKeys([{ hidden: true }, { hidden: true }]), ["0-1", "0-2"]);
});
