import assert from "node:assert/strict";
import { test } from "node:test";
import { characterSleeve, sleeveLook } from "./sleeve.ts";

test("o verso de cor vira uma classe, e sem verso fica o original", () => {
  assert.deepEqual(sleeveLook({ sleeve: "vermelho" }), { className: "sleeve-vermelho" });
  assert.deepEqual(sleeveLook(undefined), { className: "sleeve-original" });
  assert.deepEqual(sleeveLook({}), { className: "sleeve-original" });
});

test("o verso de personagem leva a carta-símbolo dele como arte", () => {
  const look = sleeveLook({ sleeve: characterSleeve("chumley"), sleeve_image: 12345 });
  assert.equal(look.className, "sleeve-art");
  assert.match(String(look.style?.["--sleeve-art" as "color"]), /cards\/m\/12345\.webp/);
  assert.deepEqual(sleeveLook({ sleeve: "personagem:chumley" }), {
    className: "sleeve-art",
    style: undefined,
  });
});
