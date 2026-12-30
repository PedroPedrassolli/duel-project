import type { DuelEvent, Place } from "./api.ts";

const DESTROY = 0x1;
const BATTLE = 0x20;
const ENDS_COMBAT = ["attack", "phase", "turn"];

export type CombatSummary = {
  attacker: number;
  target: number | null;
  destroyed: number[];
  damage: { team: number; amount: number }[];
  survived?: DuelEvent;
};

export function combatResult(
  combat: CombatSummary,
  name: (code: number) => string,
  who: (team: number) => string,
  protection?: string | null,
) {
  const parts = [
    ...(combat.destroyed.length > 0
      ? [`Destruída: ${combat.destroyed.map(name).join(" e ")}.`]
      : []),
    ...(protection ? [protection] : []),
    ...combat.damage.map(
      (hit) => `${who(hit.team)} perdeu ${hit.amount.toLocaleString("pt-BR")} PV.`,
    ),
  ];
  if (parts.length > 0) return parts.join(" ");
  return `${name(combat.attacker)} atacou ${combat.target === null ? "diretamente" : name(combat.target)}.`;
}

export function lastCombat(events: DuelEvent[] = []): CombatSummary | undefined {
  const start = events.findLastIndex((event) => event.type === "attack");
  if (start < 0) return undefined;
  const after = events.slice(start + 1);
  if (after.some((event) => ENDS_COMBAT.includes(event.type))) return undefined;
  const attack = events[start] as DuelEvent;
  const attacker = attack.attacker as Place;
  const target = attack.target as Place | null;
  const destroyed = after
    .filter((event) => event.type === "move")
    .filter((event) => {
      const reason = Number(event.reason);
      return (reason & DESTROY) !== 0 && (reason & BATTLE) !== 0;
    })
    .map((event) => Number(event.code));
  const damage = after
    .filter((event) => event.type === "lp" && event.kind === "damage")
    .map((event) => ({ team: Number(event.team), amount: Number(event.amount) }));
  const survived = after.find((event) => event.type === "battle");
  const targetCode = target ? Number(target.code) : null;
  return { attacker: Number(attacker.code), target: targetCode, destroyed, damage, survived };
}
