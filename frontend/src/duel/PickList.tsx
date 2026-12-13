import { type PromptProps, type PromptCard, cardLabel } from "./promptParts.ts";
import { CardThumb } from "./CardThumb.tsx";

export function PickList(
  props: PromptProps & {
    items: PromptCard[];
    chosen: number[];
    type: "radio" | "checkbox";
    offset?: number;
    onPick: (index: number) => void;
  },
) {
  const offset = props.offset ?? 0;
  return (
    <ul className="picks">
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
              {cardLabel(card, props)}
            </label>
          </li>
        );
      })}
    </ul>
  );
}
