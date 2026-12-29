import { CardView } from "./CardView.tsx";
import { PhaseSlot } from "./PhaseSlot.tsx";
import type { Props } from "./boardTypes.ts";
import { pointedZones } from "./linkArrows.ts";
import { ZoneButton } from "./ZoneButton.tsx";
import { targetPlaces } from "./actionable.ts";

export function ExtraZones(props: Props) {
  const { view } = props;
  const pointed = pointedZones(view.sides, props.cards);
  const targets = targetPlaces(props.chain);
  const spots = [5, 6].map((sequence) => {
    const mine = `${view.you}-4-${sequence}`;
    const theirs = `${1 - view.you}-4-${11 - sequence}`;
    const own = view.sides.find((side) => side.team === view.you)?.monsters[sequence];
    const other = view.sides.find((side) => side.team !== view.you)?.monsters[11 - sequence];
    return { card: own ?? other, place: other ? theirs : mine, theirs: Boolean(other), sequence };
  });
  return (
    <div className="extra-row">
      <ol className="extra-zones" aria-label="Zonas de Monstro Extra">
        {spots.map(({ card, place, theirs, sequence }) => (
          <li
            key={sequence}
            className={theirs ? "zone extra-zone theirs" : "zone extra-zone"}
            data-place={place}
            data-linked={pointed.has(place) || undefined}
            data-fresh={props.freshPlace === place || undefined}
            data-actionable={props.actionable?.has(place) || undefined}
            data-target={targets.has(place) || undefined}
            data-free={props.zones?.free.has(place) || undefined}
            data-suggested={props.zones?.suggested === place || undefined}
          >
            {card && <CardView {...props} card={card} place={place} />}
            <ZoneButton {...props} place={place} />
          </li>
        ))}
      </ol>
      <PhaseSlot {...props} />
    </div>
  );
}
