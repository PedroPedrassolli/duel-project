import type { CardSummary } from "../catalog/api.ts";
import type { Language } from "../catalog/cards.ts";

export type SideProps = {
  you: number;
  names: string[];
  cards: Map<number, CardSummary>;
  language: Language;
};
