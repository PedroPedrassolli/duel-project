import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { CardPanel } from "../catalog/CardPanel.tsx";
import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { engineDetail } from "./engineCards.ts";
import type { FieldCard } from "./api.ts";
import type { ArrowNote } from "./linkArrows.ts";
import { levelLabel, materialNames } from "./overlay.ts";

export function DuelDetail(props: {
  code: number | null;
  cards: Map<number, CardSummary>;
  packs: Map<number, string>;
  field: FieldCard[];
  arrows?: ArrowNote[];
  language: Language;
  lastPlay?: { code: number; who: string; text: string } | null;
  onCard?: (code: number) => void;
  onClose: () => void;
}) {
  const wide = useMediaQuery("(width >= 72rem)");
  const card = props.code === null ? undefined : props.cards.get(props.code);
  if (card) {
    const materials = props.field.flatMap((copy) => copy.overlay ?? []);
    const levels = new Set(props.field.flatMap((copy) => copy.level ?? []));
    const notes = new Set(props.field.flatMap((copy) => copy.notes ?? []));
    const blockers = new Set(props.field.flatMap((copy) => copy.cannot_attack ?? []));
    const arrows = props.arrows ?? [];
    const now = materials.length + levels.size + notes.size + blockers.size + arrows.length > 0 && (
      <div className="detail-now">
        {materials.length > 0 && (
          <p>
            <strong>Matérias:</strong> {materialNames(materials, props)}
          </p>
        )}
        {[...levels].map((level) => (
          <p key={level}>
            <strong>{levelLabel(level, card)}</strong>
          </p>
        ))}
        {blockers.size > 0 && (
          <p>
            <strong>Não pode atacar agora:</strong> efeito de {materialNames([...blockers], props)}
          </p>
        )}
        {arrows.map(({ title, text }, index) => (
          <p key={index}>
            <strong>{title}:</strong> {text}.
          </p>
        ))}
        {[...notes].map((note) => (
          <p key={note}>
            <strong>Em vigor:</strong> {note}
          </p>
        ))}
      </div>
    );
    return (
      <CardPanel
        cardId={card.id}
        card={engineDetail(card)}
        language={props.language}
        packs={props.packs}
        wide={wide}
        onClose={props.onClose}
        className="duel-detail"
        now={now}
      />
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
