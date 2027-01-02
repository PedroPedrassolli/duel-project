import type { FieldCard } from "./api.ts";
import type { Props } from "./boardTypes.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { chainLinksByPlace, targetPlaces } from "./actionable.ts";
import { CardView } from "./CardView.tsx";
import { ChainBadge } from "./ChainBadge.tsx";
import { LockedMark } from "./LockedMark.tsx";
import { ZoneButton } from "./ZoneButton.tsx";

export function SpellZone(
  props: Props & { place: string; card: FieldCard | null | undefined; scale: boolean },
) {
  const { place, card, zones, ghost } = props;
  const preview = ghost?.place === place;
  return (
    <li
      className="zone"
      data-place={place}
      data-scale={(props.view.pendulum && props.scale) || undefined}
      data-fresh={props.freshPlace === place || undefined}
      data-actionable={props.actionable?.has(place) || undefined}
      data-target={targetPlaces(props.chain).has(place) || undefined}
      data-free={zones?.free.has(place) || undefined}
      data-suggested={zones?.suggested === place || undefined}
      data-ghost={preview || undefined}
    >
      <LockedMark on={!card && props.locked?.has(place)} />
      {card && <CardView key={card.code} {...props} card={card} place={place} />}
      {preview && (
        <span className="card ghost" aria-hidden="true">
          <CardImage card={props.cards.get(ghost.code)} size="p" width={56} height={82} />
        </span>
      )}
      <ZoneButton {...props} place={place} pressed={ghost ? preview : undefined} />
      <ChainBadge links={chainLinksByPlace(props.chain).get(place)} />
    </li>
  );
}
