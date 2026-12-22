import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { CardPanel } from "../catalog/CardPanel.tsx";
import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { engineDetail } from "./engineCards.ts";
import { materialNames } from "./overlay.ts";

export function DuelDetail(props: {
  code: number | null;
  cards: Map<number, CardSummary>;
  packs: Map<number, string>;
  materials: number[];
  language: Language;
  lastPlay?: { code: number; who: string; text: string } | null;
  onCard?: (code: number) => void;
  onClose: () => void;
}) {
  const wide = useMediaQuery("(width >= 72rem)");
  const card = props.code === null ? undefined : props.cards.get(props.code);
  if (card) {
    return (
      <CardPanel
        cardId={card.id}
        card={engineDetail(card)}
        language={props.language}
        packs={props.packs}
        wide={wide}
        onClose={props.onClose}
        className="duel-detail"
      >
        {props.materials.length > 0 && (
          <p className="detail-materials">
            <strong>Matérias:</strong> {materialNames(props.materials, props)}
          </p>
        )}
      </CardPanel>
    );
  }
  const play = props.lastPlay;
  const played = play ? props.cards.get(play.code) : undefined;
  if (play) {
    return (
      <section
        className="duel-detail duel-detail-empty last-play"
        aria-labelledby="detail-empty-title"
      >
        <h2 id="detail-empty-title">Último lance de {play.who}</h2>
        <button
          type="button"
          className="last-play-card"
          aria-label={`Ver ${played ? displayName(played, props.language) : "a carta"}`}
          onClick={() => props.onCard?.(play.code)}
        >
          <CardImage card={played} size="m" width={192} height={280} />
        </button>
        <p>{play.text}</p>
      </section>
    );
  }
  return (
    <section className="duel-detail duel-detail-empty" aria-labelledby="detail-empty-title">
      <h2 id="detail-empty-title">Carta</h2>
      <p>Toque numa carta para ver o detalhe dela.</p>
    </section>
  );
}
