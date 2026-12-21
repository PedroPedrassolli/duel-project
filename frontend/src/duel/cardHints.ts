import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import { declaredLabels } from "./announce.ts";
import type { CardHint } from "./api.ts";

type Names = { cards: Map<number, CardSummary>; language: Language };

const TITLES: Record<CardHint["kind"], string> = {
  turn: "Contagem de turnos",
  card: "Carta declarada",
  race: "Tipo declarado",
  attribute: "Atributo declarado",
  number: "Valor declarado",
  coin: "Resultado da moeda",
};

const HEADS_EFFECT = 62;

export function cardHintValue(hint: CardHint, names: Names) {
  if (hint.kind === "turn")
    return hint.limit ? `${hint.value} de ${hint.limit}` : `Turno ${hint.value}`;
  if (hint.kind === "number") return String(hint.value);
  if (hint.kind === "coin") return hint.value === HEADS_EFFECT ? "Cara" : "Coroa";
  if (hint.kind === "card") {
    const card = names.cards.get(hint.value);
    return card ? displayName(card, names.language) : `Carta ${hint.value}`;
  }
  return declaredLabels(hint.kind, hint.value).join(", ");
}

export function cardHintLabel(hint: CardHint, names: Names, holder?: string | null) {
  const value = hint.kind === "turn" ? turnCount(hint) : cardHintValue(hint, names);
  return `${TITLES[hint.kind]}${holder ? ` em ${holder}` : ""}: ${value}`;
}

function turnCount(hint: CardHint) {
  if (!hint.limit) return String(hint.value);
  const left = Math.max(hint.limit - hint.value, 0);
  return `${hint.value} de ${hint.limit}, ${left === 1 ? "falta 1 turno" : `faltam ${left} turnos`}`;
}
