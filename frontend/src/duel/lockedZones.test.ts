import assert from "node:assert/strict";
import { test } from "node:test";
import type { Side } from "./api.ts";
import { lockedZones } from "./lockedZones.ts";

const side = (team: number, locked?: [number, number][]) => ({ team, locked }) as Side;

test("a zona travada tem o lugar da mesa, e a zona adicional trava com os dois nomes", () => {
  const zones = lockedZones([
    side(0),
    side(1, [
      [4, 0],
      [4, 5],
      [8, 3],
    ]),
  ]);
  assert.deepEqual([...zones], ["1-4-0", "1-4-5", "0-4-6", "1-8-3"]);
});
