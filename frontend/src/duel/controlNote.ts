import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import type { ControlNote } from "./api.ts";

type Names = { cards: Map<number, CardSummary>; language: Language };

const WHEN: Record<Exclude<ControlNote["until"], "while_source">, string> = {
  end_phase: "na Fase Final",
  battle_end: "no fim da Batalha",
  next_end_phase: "na próxima Fase Final",
};

export function controlWhen(note: ControlNote, names: Names) {
  if (note.until !== "while_source") return WHEN[note.until];
  const card = names.cards.get(note.source);
  const source = card ? displayName(card, names.language) : `Carta ${note.source}`;
  return `quando ${source} sair do campo`;
}

export function controlLabel(note: ControlNote, owner: string, names: Names) {
  return `volta para ${owner} ${controlWhen(note, names)}`;
}
