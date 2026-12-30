import type { FieldCard } from "./api.ts";

export type Shields = { target_survives?: boolean; attacker_survives?: boolean };

export function combatPreview(
  attacker: FieldCard | null | undefined,
  target: FieldCard | null | undefined,
  shields: Shields = {},
) {
  if (attacker?.atk === undefined || !target) return null;
  if (target.face_down || target.atk === undefined) {
    return "Está virado para baixo: o resultado depende da DEF dele.";
  }
  const atk = attacker.atk;
  if (target.defense) {
    const def = target.def ?? 0;
    if (atk > def && shields.target_survives)
      return `Seu ${atk} passa a DEF ${def}, mas um efeito protege o monstro: nada é destruído.`;
    if (atk > def) return `Seu ${atk} passa a DEF ${def}: ele é destruído, sem dano.`;
    if (atk === def) return `Seu ${atk} empata com a DEF ${def}: nada é destruído.`;
    return `Seu ${atk} não passa a DEF ${def}: você perde ${def - atk} PV.`;
  }
  const other = target.atk;
  if (atk > other) {
    const result = shields.target_survives
      ? "um efeito protege o monstro, que não é destruído,"
      : "ele é destruído";
    return `Seu ${atk} contra ATK ${other}: ${result} e o oponente perde ${atk - other} PV.`;
  }
  if (atk === other)
    return `Seu ${atk} empata com o ATK ${other}: ${atk === 0 ? "nada é destruído" : tieResult(shields)}.`;
  const result = shields.attacker_survives
    ? "um efeito protege o seu, que não é destruído,"
    : "o seu é destruído";
  return `Seu ${atk} contra ATK ${other}: ${result} e você perde ${other - atk} PV.`;
}

function tieResult({ target_survives, attacker_survives }: Shields) {
  if (target_survives && attacker_survives) return "um efeito protege os dois e nada é destruído";
  if (target_survives) return "só o seu é destruído, porque um efeito protege o dele";
  if (attacker_survives) return "só o dele é destruído, porque um efeito protege o seu";
  return "os dois são destruídos";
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
