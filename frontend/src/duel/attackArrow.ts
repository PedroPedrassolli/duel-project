type Point = { x: number; y: number };

const HEAD = 14;

export function arrowShape(from: Point, to: Point) {
  const dx = to.x - from.x;
  const dy = to.y - from.y;
  const length = Math.hypot(dx, dy) || 1;
  const bend = { x: (from.x + to.x) / 2 - dy * 0.15, y: (from.y + to.y) / 2 + dx * 0.15 };
  const toward = Math.hypot(to.x - bend.x, to.y - bend.y) || 1;
  const ux = (to.x - bend.x) / toward;
  const uy = (to.y - bend.y) / toward;
  const base = { x: to.x - ux * HEAD, y: to.y - uy * HEAD };
  const side = { x: -uy * (HEAD / 2), y: ux * (HEAD / 2) };
  const round = (value: number) => Math.round(value);
  const point = ({ x, y }: Point) => `${round(x)} ${round(y)}`;
  return {
    line: `M${point(from)} Q${point(bend)} ${point(base)}`,
    head: `M${point(to)} L${point({ x: base.x + side.x, y: base.y + side.y })} L${point({ x: base.x - side.x, y: base.y - side.y })} Z`,
    length: Math.round(length),
  };
}
