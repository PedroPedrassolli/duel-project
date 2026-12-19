import { test } from "node:test";
import assert from "node:assert/strict";
import { arrowShape } from "./attackArrow.ts";

test("a seta de ataque sai do atacante, faz uma curva e a ponta toca o alvo", () => {
  const { line, head, length } = arrowShape({ x: 100, y: 400 }, { x: 100, y: 100 });

  assert.equal(length, 300);
  assert.match(line, /^M100 400 Q/);
  assert.match(head, /^M100 100 L/);
  const [, bendX] = line.match(/Q(-?\d+) (-?\d+)/) ?? [];
  assert.notEqual(Number(bendX), 100);
});

test("a ponta da seta é um triângulo que aponta para o alvo, para qualquer lado", () => {
  for (const to of [
    { x: 300, y: 50 },
    { x: -200, y: 120 },
    { x: 40, y: 600 },
  ]) {
    const { head } = arrowShape({ x: 0, y: 0 }, to);
    const points = [...head.matchAll(/(-?\d+) (-?\d+)/g)].map(([, x, y]) => ({
      x: Number(x),
      y: Number(y),
    }));
    assert.equal(points.length, 3);
    assert.deepEqual(points[0], to);
    const far = (point: { x: number; y: number }) => Math.hypot(point.x, point.y);
    assert.ok(points.slice(1).every((point) => far(point) < far(to)));
  }
});

test("atacante e alvo no mesmo ponto não quebram a conta", () => {
  const { line, head } = arrowShape({ x: 10, y: 10 }, { x: 10, y: 10 });
  assert.doesNotMatch(line + head, /NaN/);
});
