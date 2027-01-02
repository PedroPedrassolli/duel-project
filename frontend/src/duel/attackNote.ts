import type { View } from "./api.ts";
import { noAttackers } from "./commands.ts";
import { materialNames, type Names } from "./overlay.ts";

export function attackNote(view: View, names: Names): string | undefined {
  const monsters = view.sides[view.you]?.monsters ?? [];
  const blocked = monsters.flatMap((monster) => monster?.cannot_attack ?? []);
  const nobody = noAttackers(view.prompt);
  if (blocked.length === 0) return nobody ? "Nenhum monstro seu pode atacar agora." : undefined;
  const some = blocked.length > 1 ? `${blocked.length} monstros seus` : "1 monstro seu";
  const attack = nobody ? "Ataque" : `Ataque de ${some}`;
  return `${attack} impedido por ${materialNames([...new Set(blocked)], names)}.`;
}
