import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import type { BuiltDeck } from "./api.ts";
import { SECTIONS, sectionCount } from "./deck.ts";

const FEW = 10;

const list = new Intl.ListFormat("pt-BR", { type: "conjunction" });

export function buildNotes(
  built: BuiltDeck,
  cards: Map<number, CardSummary>,
  language: Language,
  chosen: string,
) {
  const names = (ids: number[]) =>
    list.format(
      ids.flatMap((id) => cards.get(id) ?? []).map((card) => displayName(card, language)),
    );
  const main = sectionCount(built.cards, "main");
  const notes: string[] = [];
  if (built.missing.length > 0) {
    notes.push(
      `${built.missing.length === 1 ? "Falta" : "Faltam"} na sua coleção: ${names(built.missing)}. ${names(built.stuck)} depende disso para funcionar.`,
    );
  } else if (built.stuck.length > 0) {
    notes.push(`Suas cartas ainda não têm o que ${names(built.stuck)} pede para funcionar.`);
  }
  if (main < SECTIONS.main.min) {
    notes.push(`Suas cartas só dão para ${main} das ${SECTIONS.main.min} do Main Deck.`);
  }
  if (built.weak) {
    notes.push("Este deck ainda sai fraco. Abra mais pacotes e monte de novo.");
  }
  if (built.matching === 0) {
    notes.push(
      `Nenhuma outra carta do deck combina com ${chosen}. As outras são as melhores que você tem para completar.`,
    );
  } else if (built.matching < FEW) {
    notes.push(
      `${built.matching === 1 ? "Só 1 carta do deck combina" : `Só ${built.matching} cartas do deck combinam`} com ${chosen}. As outras são as melhores que você tem para completar.`,
    );
  }
  return notes;
}
