import type { typeCounts } from "./deck.ts";

const TYPES = [
  { type: "Monster", one: "monstro", many: "monstros", frame: "effect" },
  { type: "Spell", one: "magia", many: "magias", frame: "spell" },
  { type: "Trap", one: "armadilha", many: "armadilhas", frame: "trap" },
] as const;

type Props = { counts: ReturnType<typeof typeCounts>; extra: number };

export function TypeCounts({ counts, extra }: Props) {
  return (
    <ul className="type-counts" aria-label="Monstros, magias e armadilhas">
      {TYPES.map(({ type, one, many, frame }) => (
        <li key={type} className={`frame-${frame}`}>
          {counts[type]} {counts[type] === 1 ? one : many}
        </li>
      ))}
      <li className="frame-fusion">{extra} no Extra</li>
    </ul>
  );
}
