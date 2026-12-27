import { type CardSummary, useCardDetail } from "../catalog/api.ts";
import { type Language, cardText, displayName } from "../catalog/cards.ts";
import { Stats } from "../catalog/Stats.tsx";
import { engineDetail } from "./engineCards.ts";

export function CardText(props: {
  code: number | null;
  cards: Map<number, CardSummary>;
  language: Language;
}) {
  const summary = props.code ? props.cards.get(props.code) : undefined;
  const detail = useCardDetail(summary?.id ?? 0);
  if (!summary) return null;
  const card = engineDetail(summary) ?? detail.data;
  const shown = card && cardText(card, props.language);
  return (
    <section
      className="card-text"
      aria-labelledby="card-text-title"
      aria-live="polite"
      tabIndex={0}
    >
      <h3 id="card-text-title">{displayName(summary, props.language)}</h3>
      <Stats card={summary} />
      <p>
        {shown?.text ?? (detail.isError ? "Não deu para carregar o texto." : "Carregando o texto…")}
      </p>
      {shown?.note && <p className="muted">{shown.note}</p>}
    </section>
  );
}
