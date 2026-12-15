import assert from "node:assert/strict";
import { test } from "node:test";
import { signedDp } from "./format.ts";

test("signedDp mostra o sinal e o milhar do DP que entrou ou saiu", () => {
  assert.equal(signedDp(1500), "+1.500 DP");
  assert.equal(signedDp(-50), "−50 DP");
  assert.equal(signedDp(0), "+0 DP");
});
