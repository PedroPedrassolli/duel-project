import { LinkRating } from "../catalog/LinkRating.tsx";
import { type PromptProps, type PromptCard, cardLabel, cardName } from "./promptParts.ts";
import { CardThumb } from "./CardThumb.tsx";

const EXTRA = 0x40;

export function PickList(
  props: PromptProps & {
    items: PromptCard[];
    chosen: number[];
    type: "radio" | "checkbox";
    offset?: number;
    detail?: (card: PromptCard) => string | undefined;
    unavailable?: number[];
    onPick: (index: number) => void;
  },
) {
  const offset = props.offset ?? 0;
  return (
    <ul className="picks card-grid">
      {props.items.map((card, position) => {
        const index = offset + position;
        return (
          <li key={index}>
            <label>
              <input
                type={props.type}
                name="pick"
                checked={props.chosen.includes(index)}
                onChange={() => props.onPick(index)}
              />
              <CardThumb card={card} cards={props.cards} />
              <span className="pick-name">{cardLabel(card, props)}</span>
              <PickRating code={card.code} cards={props.cards} />
              {props.detail?.(card) && <span className="pick-detail">{props.detail(card)}</span>}
            </label>
          </li>
        );
      })}
      {props.unavailable?.map((code, position) => {
        const card = { code, controller: 0, location: EXTRA, sequence: position };
        return (
          <li key={`fora-${position}`} className="unavailable">
            <label>
              <input type={props.type} name="pick" disabled />
              <CardThumb card={card} cards={props.cards} />
              <span className="pick-name">{cardName(card, props)}</span>
              <PickRating code={code} cards={props.cards} />
              <span className="pick-detail">não dá agora</span>
            </label>
          </li>
        );
      })}
    </ul>
  );
}

function PickRating({ code, cards }: Pick<PromptProps, "cards"> & { code: number }) {
  const card = cards.get(code);
  return card?.link === undefined ? null : (
    <span className="pick-detail">
      <LinkRating card={card} />
    </span>
  );
}
