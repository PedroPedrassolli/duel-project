import { type ReactNode } from "react";
import type { CardSummary } from "../catalog/api.ts";
import type { Language } from "../catalog/cards.ts";
import type { ChainLink, DuelEvent, HandCard, View } from "./api.ts";

export type Props = {
  view: View;
  names: string[];
  cards: Map<number, CardSummary>;
  language: Language;
  onCard: (code: number) => void;
  finished?: boolean;
  lpChanges?: Map<number, DuelEvent>;
  coinTosses?: Map<number, DuelEvent>;
  actionable?: Set<string>;
  emotes?: Map<number, string>;
  onCardAt?: (place: string, code: number) => void;
  center?: ReactNode;
  chain?: ChainLink[];
  track?: boolean;
};

export type Pile = { title: string; cards: { card: HandCard; place: string }[] };
