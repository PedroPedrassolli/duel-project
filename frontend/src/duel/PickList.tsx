import { type PromptProps, type PromptCard, cardLabel } from "./promptParts.ts";
import { CardThumb } from "./CardThumb.tsx";

export function PickList(
  props: PromptProps & {
    items: PromptCard[];
    chosen: number[];
    type: "radio" | "checkbox";
    offset?: number;
    detail?: (card: PromptCard) => string | undefined;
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
              {props.detail?.(card) && <span className="pick-detail">{props.detail(card)}</span>}
            </label>
          </li>
        );
      })}
    </ul>
  );
}
