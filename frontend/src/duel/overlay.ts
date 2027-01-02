import type { CardSummary } from "../catalog/api.ts";
import { displayName, isXyz, type Language } from "../catalog/cards.ts";
import type { FieldCard, Side } from "./api.ts";

export type Names = { cards: Map<number, CardSummary>; language: Language };

export function materialCount(card: Partial<FieldCard>, data: CardSummary | undefined) {
  if (card.overlay) return card.overlay.length;
  return data && isXyz(data) && card.face_down === false ? 0 : undefined;
}

export function materialNames(codes: number[], { cards, language }: Names) {
  const names = codes.map((code) => {
    const card = cards.get(code);
    return card ? displayName(card, language) : `Carta ${code}`;
  });
  return names.length > 1 ? `${names.slice(0, -1).join(", ")} e ${names.at(-1)}` : names[0];
}

export function materialLabel(codes: number[] | undefined, names: Names) {
  if (!codes?.length) return "sem matéria Xyz";
  const count = codes.length === 1 ? "1 matéria Xyz" : `${codes.length} matérias Xyz`;
  return `${count}: ${materialNames(codes, names)}`;
}

export function levelLabel(level: number, data: CardSummary) {
  return `${isXyz(data) ? "Classe" : "Nível"} ${level} agora`;
}

export function fieldCards(code: number | null, sides: Side[]): FieldCard[] {
  return sides
    .flatMap((side) => [...side.monsters, ...side.spells, side.field_spell])
    .flatMap((card) => (card && card.code === code ? [card] : []));
}
