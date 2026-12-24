import type { CardSummary } from "../catalog/api.ts";
import type { Language } from "../catalog/cards.ts";
import type { Answer } from "./promptParts.ts";

export type DialogBase = {
  you: number;
  cards: Map<number, CardSummary>;
  language: Language;
  pending: boolean;
  error?: string;
  tip?: string;
  onAnswer: Answer;
  onCard: (code: number) => void;
};
