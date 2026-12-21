import { test } from "node:test";
import assert from "node:assert/strict";
import { isExtraChoice, unavailableExtra } from "./extraChoice.ts";

const extra = (code: number, sequence = 0) => ({ code, controller: 0, location: 0x40, sequence });

test("a escolha é do Extra quando todas as cartas vêm de lá", () => {
  assert.equal(isExtraChoice([extra(1), extra(2, 1)]), true);
  assert.equal(isExtraChoice([extra(1), { ...extra(2), location: 0x02 }]), false);
  assert.equal(isExtraChoice([]), false);
});

test("as cartas do Extra que o duelo não oferece ficam de fora, contando as cópias", () => {
  assert.deepEqual(unavailableExtra([10, 20, 20, 30], [extra(20)]), [10, 20, 30]);
  assert.deepEqual(unavailableExtra([10, 20], [extra(10), extra(20, 1)]), []);
});
