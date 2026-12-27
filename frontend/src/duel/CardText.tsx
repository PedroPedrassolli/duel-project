import { useEffect, useRef } from "react";
import { type CardSummary, useCardDetail } from "../catalog/api.ts";
import { type Language, displayName } from "../catalog/cards.ts";
import { CardEffects } from "../catalog/CardEffects.tsx";
import { Stats } from "../catalog/Stats.tsx";
import { engineDetail } from "./engineCards.ts";

export function CardText(props: {
  code: number | null;
  cards: Map<number, CardSummary>;
  language: Language;
}) {
  const summary = props.code ? props.cards.get(props.code) : undefined;
  const detail = useCardDetail(summary?.id ?? 0);
  const box = useRef<HTMLElement>(null);
  useEffect(() => {
    if (box.current) box.current.scrollTop = 0;
  }, [props.code]);
  if (!summary) return null;
  const card = engineDetail(summary) ?? detail.data;
  return (
    <section
      ref={box}
      className="card-text"
      aria-labelledby="card-text-title"
      aria-live="polite"
      tabIndex={0}
    >
      <h3 id="card-text-title">{displayName(summary, props.language)}</h3>
      <Stats card={summary} />
      {card ? (
        <CardEffects card={card} language={props.language} heading="h4" />
      ) : (
        <p>{detail.isError ? "Não deu para carregar o texto." : "Carregando o texto…"}</p>
      )}
    </section>
  );
}
