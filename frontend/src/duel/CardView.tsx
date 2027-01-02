import { arrowsText } from "../catalog/arrows.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { FieldCard, HandCard } from "./api.ts";
import type { Props } from "./boardTypes.ts";
import { cardHintLabel, cardHintValue } from "./cardHints.ts";
import { useLongPress } from "./useLongPress.ts";
import { controlLabel, controlWhen } from "./controlNote.ts";
import { LinkArrows } from "./LinkArrows.tsx";
import { levelLabel, materialCount, materialLabel, materialNames } from "./overlay.ts";

export function CardView(props: Props & { card: FieldCard | HandCard; place: string }) {
  const { card } = props;
  const press = useLongPress(() => {
    if (card.code) props.onCard(card.code);
  });
  const defense = "defense" in card && card.defense;
  const chosen = props.chosen?.has(props.place);
  if (!card.code) {
    const back = ["card back", defense && "defense", chosen && "chosen"].filter(Boolean).join(" ");
    const pickable = props.onCardAt && props.actionable?.has(props.place);
    return (
      <span
        className={back}
        role={pickable ? undefined : "img"}
        aria-label={pickable ? undefined : "Carta virada para baixo"}
      >
        {pickable && (
          <button
            type="button"
            className="zone-pick"
            aria-label={chosen ? "Carta virada para baixo, escolhida" : "Carta virada para baixo"}
            onClick={() => props.onCardAt?.(props.place, 0)}
          />
        )}
      </span>
    );
  }

  const code = card.code;
  const data = props.cards.get(code);
  const name = data ? displayName(data, props.language) : `Carta ${code}`;
  const faceDown = "face_down" in card && card.face_down;
  const revealed = "public" in card && card.public;
  const token = data?.monster_types?.includes("Token") ?? false;
  const hint = "hint" in card ? card.hint : undefined;
  const field: Partial<FieldCard> = card;
  const monster =
    field.atk !== undefined && field.scale === undefined && data?.card_type === "Monster"
      ? field
      : null;
  const materials = monster ? materialCount(field, data) : undefined;
  const shown = defense ? monster?.def : monster?.atk;
  const base = defense ? field.base_def : field.base_atk;
  const change = shown === undefined || base === undefined ? "" : shown > base ? " up" : " down";
  const owner = field.owner === undefined ? undefined : props.names[field.owner];
  const label = [
    name,
    token && !name.startsWith("Ficha") && "ficha",
    faceDown && "virada para baixo",
    defense && "em defesa",
    revealed && "revelada",
    monster && `ATK ${monster.atk}`,
    data?.link !== undefined && `Link ${data.link}, aponta para ${arrowsText(data.arrows)}`,
    data?.link === undefined && typeof monster?.def === "number" && `DEF ${monster.def}`,
    field.base_atk !== undefined && `ATK original ${field.base_atk}`,
    field.base_def !== undefined && `DEF original ${field.base_def}`,
    field.level !== undefined && data && levelLabel(field.level, data),
    field.counters && (field.counters === 1 ? "1 marcador" : `${field.counters} marcadores`),
    materials !== undefined && materialLabel(field.overlay, props),
    field.scale !== undefined && `escala de Pêndulo ${field.scale}`,
    owner && `carta de ${owner}`,
    owner && field.control && controlLabel(field.control, owner, props),
    field.disabled && "efeito negado",
    field.cannot_attack &&
      `não pode atacar: efeito de ${materialNames([field.cannot_attack], props)}`,
    hint && cardHintLabel(hint, props),
    chosen && "escolhida",
  ];
  return (
    <>
      <button
        type="button"
        className={[
          "card",
          defense && "defense",
          faceDown && "face-down",
          revealed && "revealed",
          owner && "borrowed",
          chosen && "chosen",
        ]
          .filter(Boolean)
          .join(" ")}
        aria-label={label.filter(Boolean).join(", ")}
        {...(props.onCardAt ? press.handlers : {})}
        onClick={() => {
          if (press.wasLongPress()) return;
          if (props.onCardAt) props.onCardAt(props.place, code);
          else props.onCard(code);
        }}
      >
        <CardImage
          card={data}
          size="p"
          width={56}
          height={82}
          nameIfMissing={data ? name : undefined}
        />
      </button>
      {monster && !faceDown && data?.arrows !== undefined && (
        <LinkArrows arrows={data.arrows} place={props.place} />
      )}
      {hint && (
        <span className="card-hint" aria-hidden="true">
          {cardHintValue(hint, props)}
        </span>
      )}
      {!hint && owner && field.control && (
        <span className="card-hint control" aria-hidden="true">
          Volta {controlWhen(field.control, props)}
        </span>
      )}
      {monster && (
        <span className={(defense ? "card-stats def" : "card-stats") + change} aria-hidden="true">
          {shown}
        </span>
      )}
      {field.counters ? (
        <span className="card-counters" aria-hidden="true">
          {field.counters}
        </span>
      ) : null}
      {materials !== undefined && (
        <span className="card-materials" aria-hidden="true">
          {materials}
        </span>
      )}
      {monster && data?.link !== undefined && (
        <span className="card-link" aria-hidden="true">
          L{data.link}
        </span>
      )}
      {field.level !== undefined && (
        <span className="card-level" aria-hidden="true">
          ★{field.level}
        </span>
      )}
      {field.scale !== undefined && (
        <span className="card-scale" aria-hidden="true">
          {field.scale}
        </span>
      )}
      {field.disabled && (
        <span className="card-negated" aria-hidden="true">
          Negada
        </span>
      )}
    </>
  );
}
