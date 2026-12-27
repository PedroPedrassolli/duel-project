import type { FieldCard } from "./api.ts";

export function combatPreview(
  attacker: FieldCard | null | undefined,
  target: FieldCard | null | undefined,
) {
  if (attacker?.atk === undefined || !target) return null;
  if (target.face_down || target.atk === undefined) {
    return "Está virado para baixo: o resultado depende da DEF dele.";
  }
  const atk = attacker.atk;
  if (target.defense) {
    const def = target.def ?? 0;
    if (atk > def) return `Seu ${atk} passa a DEF ${def}: ele é destruído, sem dano.`;
    if (atk === def) return `Seu ${atk} empata com a DEF ${def}: nada é destruído.`;
    return `Seu ${atk} não passa a DEF ${def}: você perde ${def - atk} PV.`;
  }
  const other = target.atk;
  if (atk > other)
    return `Seu ${atk} contra ATK ${other}: ele é destruído e o oponente perde ${atk - other} PV.`;
  if (atk === other) {
    const result = atk === 0 ? "nada é destruído" : "os dois são destruídos";
    return `Seu ${atk} empata com o ATK ${other}: ${result}.`;
  }
  return `Seu ${atk} contra ATK ${other}: o seu é destruído e você perde ${other - atk} PV.`;
}

export type Spot = { controller: number; sequence: number };

const ATTACKER = "gx-atacante";

export function savedAttacker(match: string): Spot | null {
  try {
    const spot = JSON.parse(sessionStorage.getItem(`${ATTACKER}-${match}`) ?? "null");
    const valid = Number.isInteger(spot?.controller) && Number.isInteger(spot?.sequence);
    return valid ? { controller: spot.controller, sequence: spot.sequence } : null;
  } catch {
    return null;
  }
}

export function saveAttacker(match: string, spot: Spot | null) {
  try {
    sessionStorage.setItem(`${ATTACKER}-${match}`, JSON.stringify(spot));
  } catch {
    return;
  }
}
