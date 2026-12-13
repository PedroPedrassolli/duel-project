import type { PromptProps, PromptCard } from "./promptParts.ts";

export function showCard(props: PromptProps, card: PromptCard | undefined) {
  if (card && card.code !== 0 && props.cards.has(card.code)) props.onCard?.(card.code);
}
